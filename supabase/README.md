# Fase A — Setup do Supabase

Siga esta ordem. Nenhum desses passos altera código do projeto — é 100% configuração no Dashboard do Supabase (e no Google Cloud Console, para o login com Google).

## 1. Criar o projeto
1. Acesse [supabase.com](https://supabase.com) → **New project**.
2. Anote depois de criado: **Project URL** e **anon public key** (Settings → API). Vamos precisar dos dois no código (Fase B).

## 2. Rodar o schema
1. Dashboard → **SQL Editor** → **New query**.
2. Cole o conteúdo de [`schema.sql`](schema.sql) inteiro e clique **Run**.
3. Confirme que apareceram as tabelas `profiles`, `livros`, `aventuras` em **Table Editor**.

## 3. Criar os buckets de Storage
1. Dashboard → **Storage** → **New bucket** → nome `capas` → marque **Public bucket** → Create.
2. Repita para o bucket `livros-json` (também **Public bucket**).
3. Volte ao **SQL Editor**, cole o conteúdo de [`storage-policies.sql`](storage-policies.sql) e clique **Run** (isso restringe upload/edição/exclusão nesses buckets a usuários com `role='adm'`; a leitura pública já vem do bucket ser público).

## 4. Habilitar os provedores de login
Dashboard → **Authentication** → **Providers**:
- **Email**: habilitar (ligar o toggle). Ajuste "Confirm email" conforme sua preferência (recomendo deixar desligado no começo, para testar mais rápido — pode religar depois).
- **Google**: precisa de um Client ID/Secret do Google Cloud Console:
  1. [console.cloud.google.com](https://console.cloud.google.com) → criar/selecionar um projeto → **APIs & Services** → **Credentials** → **Create Credentials** → **OAuth client ID** → tipo **Web application**.
  2. Em **Authorized redirect URIs**, adicione: `https://<SEU-PROJECT-REF>.supabase.co/auth/v1/callback` (o `project-ref` está na sua Project URL do Supabase).
  3. Copie o **Client ID** e **Client Secret** gerados e cole no Supabase Dashboard → Authentication → Providers → Google.

## 5. Configurar URLs de redirecionamento
Dashboard → **Authentication** → **URL Configuration**:
- **Site URL**: a URL onde o `index.html` vai ficar hospedado quando publicado (se ainda não tiver, pode deixar `http://localhost:8765` por enquanto e atualizar depois).
- **Redirect URLs**: adicione `http://localhost:8765` (para testar local via `.claude/launch.json`) e a URL de produção quando existir.

## 6. Promover seu próprio usuário a admin
Depois de fazer o primeiro login (Fase B) pelo app, uma linha sua vai aparecer em `profiles` com `role='jogador'`. Para virar adm:
1. Table Editor → `profiles` → encontre a linha com seu `email`.
2. Edite a coluna `role` para `adm`.

Isso é manual por design — evita que qualquer usuário se autopromova a admin pela UI.

## Critério de saída da Fase A
- [ ] Projeto criado, URL + anon key anotadas.
- [ ] `schema.sql` rodou sem erro; tabelas `profiles`/`livros`/`aventuras` existem.
- [ ] Buckets `capas` e `livros-json` criados como públicos; `storage-policies.sql` rodou sem erro.
- [ ] Provedores Google e Email habilitados em Authentication → Providers.
- [ ] Site URL / Redirect URLs configuradas.

Quando terminar, me passe a **Project URL** e a **anon public key** (não a `service_role` — essa nunca deve ir para o código do client) para eu seguir com a Fase B.
