-- ============================================================================
-- Fase C — Popular a tabela "livros" com os 2 livros já existentes no projeto.
-- Rode DEPOIS de subir os 4 arquivos no Storage (ver supabase/README.md,
-- seção "Fase C — Migrar livros existentes").
-- ============================================================================

insert into public.livros (slug, titulo, subtitulo, descricao, status, capa_path, json_path)
values
  (
    'feiticeiro-montanha-fogo',
    'O Feiticeiro da Montanha de Fogo',
    'Uma aventura solo na Montanha de Fogo',
    'Enfrente o labirinto do temível Feiticeiro e conquiste seu tesouro.',
    'disponivel',
    'feiticeiro-montanha-fogo.jpg',
    'feiticeiro-montanha-fogo.json'
  ),
  (
    'cidadela-do-caos',
    'A Cidadela do Caos',
    'Magia e perigo na fortaleza de Zharradan',
    'Domine encantos e invada a cidadela do feiticeiro do Caos.',
    'disponivel',
    'cidadela-do-caos.png',
    'cidadela-do-caos.json'
  )
on conflict (slug) do update set
  titulo = excluded.titulo,
  subtitulo = excluded.subtitulo,
  descricao = excluded.descricao,
  status = excluded.status,
  capa_path = excluded.capa_path,
  json_path = excluded.json_path,
  updated_at = now();
