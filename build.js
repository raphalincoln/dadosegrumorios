#!/usr/bin/env node
/*
 * Build de produção — gera uma cópia do site em dist/ com o JS inline
 * de index.html e jogo-aventureiro.html ofuscado (nomes de variável
 * embaralhados, comentários/espaços removidos).
 *
 * Isso NÃO é segurança de verdade — qualquer pessoa com DevTools ainda
 * consegue ler o código, só fica mais chato de copiar casualmente.
 * O código-fonte legível continua sendo o que fica versionado no Git;
 * dist/ é gerado a cada build e não deve ser commitado.
 *
 * Uso local (deploy manual via Netlify Drop):
 *   npm install
 *   npm run build
 *   (depois suba o CONTEÚDO da pasta dist/, não a raiz do projeto)
 *
 * No deploy automático (Netlify ligado ao GitHub), o Netlify roda
 * "npm install && npm run build" sozinho a cada push, conforme
 * netlify.toml — não precisa rodar isso manualmente.
 */
const fs = require('fs');
const path = require('path');
const { minify } = require('terser');

const ROOT = __dirname;
const DIST = path.join(ROOT, 'dist');

// HTMLs com JS inline que vale a pena ofuscar.
const HTML_TO_OBFUSCATE = ['index.html', 'jogo-aventureiro.html'];
// Arquivos copiados sem alteração.
const COPY_ONLY = ['admin.html', 'sw.js', 'manifest.json', 'privacidade.html'];
// Pastas copiadas sem alteração.
const COPY_DIRS = ['icons', 'fonts', 'capas', 'livros'];

async function obfuscateHtml(fileName) {
  const filePath = path.join(ROOT, fileName);
  let html = fs.readFileSync(filePath, 'utf8');

  // Só pega <script> sem atributo src (JS inline) — scripts externos
  // (ex.: CDN do Supabase) ficam intactos.
  const scriptRe = /<script(?![^>]*\ssrc=)([^>]*)>([\s\S]*?)<\/script>/gi;
  const blocks = [];
  let match;
  while ((match = scriptRe.exec(html)) !== null) {
    blocks.push({ full: match[0], attrs: match[1], code: match[2] });
  }

  for (const block of blocks) {
    if (!block.code.trim()) continue;
    const result = await minify(block.code, {
      mangle: true,
      compress: { drop_console: false },
    });
    if (result.error) {
      throw new Error(`Erro ao ofuscar script em ${fileName}: ${result.error}`);
    }
    const replaced = `<script${block.attrs}>${result.code}</script>`;
    html = html.replace(block.full, replaced);
  }

  return html;
}

function copyRecursive(src, dest) {
  const stat = fs.statSync(src);
  if (stat.isDirectory()) {
    fs.mkdirSync(dest, { recursive: true });
    for (const entry of fs.readdirSync(src)) {
      copyRecursive(path.join(src, entry), path.join(dest, entry));
    }
  } else {
    fs.copyFileSync(src, dest);
  }
}

async function main() {
  fs.rmSync(DIST, { recursive: true, force: true });
  fs.mkdirSync(DIST, { recursive: true });

  for (const fileName of HTML_TO_OBFUSCATE) {
    console.log(`Ofuscando ${fileName}...`);
    const html = await obfuscateHtml(fileName);
    fs.writeFileSync(path.join(DIST, fileName), html, 'utf8');
  }

  for (const fileName of COPY_ONLY) {
    const src = path.join(ROOT, fileName);
    if (fs.existsSync(src)) fs.copyFileSync(src, path.join(DIST, fileName));
  }

  for (const dirName of COPY_DIRS) {
    const src = path.join(ROOT, dirName);
    if (fs.existsSync(src)) copyRecursive(src, path.join(DIST, dirName));
  }

  console.log('\nBuild pronto em dist/.');
  console.log('Suba o CONTEÚDO da pasta dist/ (não a raiz do projeto) no Netlify Drop.');
}

main().catch(err => {
  console.error(err);
  process.exit(1);
});
