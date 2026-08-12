-- ============================================================================
-- Grimório do Aventureiro — Schema Supabase (Fase A)
-- Rode este script inteiro no SQL Editor do seu projeto Supabase
-- (Dashboard → SQL Editor → New query → colar tudo → Run)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. profiles — perfil de cada usuário autenticado (role: jogador | adm)
-- ----------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  role text not null default 'jogador' check (role in ('jogador', 'adm')),
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

-- Cada usuário só pode ler o próprio perfil (necessário para o client saber
-- se é adm e mostrar/esconder o link do painel).
drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own"
  on public.profiles for select
  using (auth.uid() = id);

-- Sem UPDATE/INSERT/DELETE pelo client: a criação é feita pelo trigger abaixo,
-- e a promoção a 'adm' é manual via Table Editor.

-- Trigger: toda vez que um novo usuário é criado em auth.users, cria a linha
-- correspondente em profiles com role='jogador'.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into public.profiles (id, email, role)
  values (new.id, new.email, 'jogador')
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ----------------------------------------------------------------------------
-- 2. livros — catálogo (substitui livros/manifesto.json)
-- ----------------------------------------------------------------------------
create table if not exists public.livros (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  titulo text not null,
  subtitulo text,
  descricao text,
  status text not null default 'em_breve' check (status in ('disponivel', 'em_breve')),
  capa_path text,           -- caminho dentro do bucket 'capas'
  json_path text,           -- caminho dentro do bucket 'livros-json'
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.livros enable row level security;

-- Helper: é adm?
create or replace function public.is_admin()
returns boolean
language sql
security definer set search_path = public
stable
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'adm'
  );
$$;

-- Leitura pública (mesmo sem login) de livros disponíveis — necessário para o
-- catálogo funcionar em modo convidado.
drop policy if exists "livros_select_disponivel_publico" on public.livros;
create policy "livros_select_disponivel_publico"
  on public.livros for select
  using (status = 'disponivel');

-- Adm enxerga tudo (inclusive 'em_breve') e pode escrever.
drop policy if exists "livros_select_admin_tudo" on public.livros;
create policy "livros_select_admin_tudo"
  on public.livros for select
  using (public.is_admin());

drop policy if exists "livros_insert_admin" on public.livros;
create policy "livros_insert_admin"
  on public.livros for insert
  with check (public.is_admin());

drop policy if exists "livros_update_admin" on public.livros;
create policy "livros_update_admin"
  on public.livros for update
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists "livros_delete_admin" on public.livros;
create policy "livros_delete_admin"
  on public.livros for delete
  using (public.is_admin());

-- ----------------------------------------------------------------------------
-- 3. aventuras — saves (até 3 mais recentes por usuário+livro)
-- ----------------------------------------------------------------------------
create table if not exists public.aventuras (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  livro_slug text not null,
  estado jsonb not null,       -- personagem + trechoAtualNum + heroSpriteIdx
  historico jsonb not null default '[]'::jsonb,  -- [{num, texto, escolha}]
  finalizada boolean not null default false,
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create index if not exists aventuras_user_livro_idx
  on public.aventuras (user_id, livro_slug, updated_at desc);

alter table public.aventuras enable row level security;

drop policy if exists "aventuras_select_own" on public.aventuras;
create policy "aventuras_select_own"
  on public.aventuras for select
  using (auth.uid() = user_id);

drop policy if exists "aventuras_insert_own" on public.aventuras;
create policy "aventuras_insert_own"
  on public.aventuras for insert
  with check (auth.uid() = user_id);

drop policy if exists "aventuras_update_own" on public.aventuras;
create policy "aventuras_update_own"
  on public.aventuras for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "aventuras_delete_own" on public.aventuras;
create policy "aventuras_delete_own"
  on public.aventuras for delete
  using (auth.uid() = user_id);

-- RPC: salva/atualiza uma aventura e mantém só as 3 mais recentes por
-- (user_id, livro_slug). Chamada pelo client via supabase.rpc('salvar_aventura', {...}).
create or replace function public.salvar_aventura(
  p_id uuid,                 -- null = criar nova aventura; preenchido = atualizar
  p_livro_slug text,
  p_estado jsonb,
  p_historico jsonb,
  p_finalizada boolean default false
)
returns uuid
language plpgsql
security definer set search_path = public
as $$
declare
  v_id uuid;
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'not authenticated';
  end if;

  if p_id is not null then
    update public.aventuras
      set estado = p_estado,
          historico = p_historico,
          finalizada = p_finalizada,
          updated_at = now()
      where id = p_id and user_id = v_uid
      returning id into v_id;
  end if;

  if v_id is null then
    insert into public.aventuras (user_id, livro_slug, estado, historico, finalizada)
    values (v_uid, p_livro_slug, p_estado, p_historico, p_finalizada)
    returning id into v_id;
  end if;

  -- mantém só as 3 aventuras mais recentes deste usuário+livro
  delete from public.aventuras
  where user_id = v_uid
    and livro_slug = p_livro_slug
    and id not in (
      select id from public.aventuras
      where user_id = v_uid and livro_slug = p_livro_slug
      order by updated_at desc
      limit 3
    );

  return v_id;
end;
$$;

grant execute on function public.salvar_aventura(uuid, text, jsonb, jsonb, boolean) to authenticated;

-- ============================================================================
-- Fim do schema. Próximos passos manuais no Dashboard:
--
-- 1. Authentication → Providers → habilitar "Google" (Client ID/Secret do
--    Google Cloud Console) e "Email" (deixar "Confirm email" conforme sua
--    preferência de UX).
-- 2. Authentication → URL Configuration → Site URL + Redirect URLs apontando
--    para onde o index.html será hospedado (+ http://localhost:8765 para dev).
-- 3. Storage → New bucket → "capas" (Public bucket = ON).
-- 4. Storage → New bucket → "livros-json" (Public bucket = ON).
-- 5. Rodar o script supabase/storage-policies.sql (próximo arquivo) para
--    restringir escrita nos buckets a usuários com role='adm'.
-- ============================================================================
