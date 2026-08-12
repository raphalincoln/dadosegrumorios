-- ============================================================================
-- Grimório do Aventureiro — Políticas de Storage (Fase A)
-- Rode DEPOIS de criar os buckets "capas" e "livros-json" (Storage → New bucket,
-- ambos com "Public bucket" = ON, para permitir leitura pública das imagens/JSON).
-- ============================================================================

-- Leitura pública já é garantida por "Public bucket = ON" nas configurações do
-- bucket (não precisa de policy de SELECT aqui). As policies abaixo cuidam só
-- de restringir ESCRITA (insert/update/delete) a usuários com role='adm'.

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
