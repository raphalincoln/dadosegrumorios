-- ============================================================================
-- Grimório do Aventureiro — Políticas de Storage (Fase A)
-- Rode DEPOIS de criar os buckets "capas" e "livros-json" (Storage → New bucket,
-- ambos com "Public bucket" = ON, para permitir leitura pública das imagens/JSON).
-- ============================================================================

-- "Public bucket = ON" libera o DOWNLOAD direto (via URL pública) sem precisar
-- de policy de SELECT. Mas o upload com upsert (sobrescrever um arquivo já
-- existente) faz um "ON CONFLICT DO UPDATE" internamente, e isso exige que o
-- Postgres consiga checar se o arquivo já existe — o que precisa de uma
-- policy de SELECT em storage.objects. Sem ela, upload com upsert falha com
-- "new row violates row-level security policy" mesmo em arquivo novo.

drop policy if exists "capas_select_public" on storage.objects;
create policy "capas_select_public"
  on storage.objects for select
  using (bucket_id = 'capas');

drop policy if exists "livrosjson_select_public" on storage.objects;
create policy "livrosjson_select_public"
  on storage.objects for select
  using (bucket_id = 'livros-json');

-- As policies abaixo cuidam de restringir ESCRITA (insert/update/delete) a
-- usuários com role='adm'.

drop policy if exists "capas_write_admin" on storage.objects;
create policy "capas_write_admin"
  on storage.objects for insert
  with check (bucket_id = 'capas' and public.is_admin());

drop policy if exists "capas_update_admin" on storage.objects;
create policy "capas_update_admin"
  on storage.objects for update
  using (bucket_id = 'capas' and public.is_admin());

drop policy if exists "capas_delete_admin" on storage.objects;
create policy "capas_delete_admin"
  on storage.objects for delete
  using (bucket_id = 'capas' and public.is_admin());

drop policy if exists "livrosjson_write_admin" on storage.objects;
create policy "livrosjson_write_admin"
  on storage.objects for insert
  with check (bucket_id = 'livros-json' and public.is_admin());

drop policy if exists "livrosjson_update_admin" on storage.objects;
create policy "livrosjson_update_admin"
  on storage.objects for update
  using (bucket_id = 'livros-json' and public.is_admin());

drop policy if exists "livrosjson_delete_admin" on storage.objects;
create policy "livrosjson_delete_admin"
  on storage.objects for delete
  using (bucket_id = 'livros-json' and public.is_admin());
