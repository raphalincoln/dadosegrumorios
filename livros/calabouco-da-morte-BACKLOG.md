# Backlog — O Calabouço da Morte

## ✅ Livro completo: 400/400 trechos convertidos

Todos os parágrafos (1–400) foram convertidos para `livros/calabouco-da-morte.json`. Varredura de integridade confirmou que **todos os destinos referenciados no livro** (`destino`/`sucesso`/`falha`/`resultado[].destino`) **apontam para trechos que existem** — zero links quebrados. Todas as lacunas de mecânica do motor identificadas durante a conversão foram fechadas (ver seção abaixo) — sobram só duas erratas confirmadas do livro impresso, que ficam registradas mas não alteradas. Nada bloqueia jogar do início ao fim.

Status: `🔴 bloqueante` · `🟡 contornável` (aproximado, funciona mas perde nuance) · `🟢 resolvido`.

## Mecânicas novas implementadas no motor (jogo-aventureiro.html)

Todos os itens abaixo eram aproximações no JSON — foram resolvidos de vez adicionando os campos correspondentes ao motor, e o JSON já foi atualizado pra usá-los.

### 🟢 `dano_aleatorio` — dano de magnitude aleatória, destino fixo
Novo campo em `aplicarEfeitosImediatos`: `{ qtd, bonus, multiplicador, atributo, label }`, fórmula `dano = (soma dos dados + bonus) × multiplicador`, aplicado ao atributo indicado (`energia_atual`/`habilidade_atual`/`sorte_atual`). Cobre o padrão "jogue N dados, cada ponto/resultado desconta um valor fixo" que apareceu 7 vezes: §16, §132, §249, §287, §392 (zap da fechadura de gemas: 1d+1), §199 (dardos: 1d×2), §223/§246 (farpas: 2d), §247 (espinhos do Mantécora: 1d×2), §350 (queda: 1d), §394 (ferroadas: 1d+2). Todos os 7 trechos foram atualizados no JSON pra usar o campo em vez de ficar só narrativo.

### 🟢 `zerar_provisoes` — irmão do `zerar_ouro` já existente
Novo campo booleano, mesmo padrão do `zerar_ouro`. Substituiu o hack `provisao_delta: -99` em §10, §112, §146 e §209.

### 🟢 `perde_todos_itens` — esvazia o inventário de itens
Novo campo booleano em `aplicarEfeitosImediatos`: registra cada item em `itensPerdidos` (mesma lógica do `item_perdido`) e limpa `personagem.itens`. Aplicado em §306 (Leprechauns roubam a mochila inteira), junto com o `zerar_ouro` que já estava lá.
- **§209** segue sem solução: "risque um item à sua escolha" é um caso diferente — o jogador *escolhe* o quê perder entre vários possíveis, não é uma perda total automática. Isso exigiria uma UI de seleção de item, fora de escopo por ora; deixei só com `zerar_provisoes` (a parte automatizável do parágrafo).

### 🟢 `requer_item` agora aceita lista (OR) + novo `requer_itens_todos` (AND)
`requer_item` em uma escolha pode ser uma string (como antes) ou um array — nesse caso basta ter QUALQUER UM dos itens listados. Novo campo `requer_itens_todos` (sempre array) exige TODOS ao mesmo tempo. Aplicado em:
- **§357**: "jogar uma gema" agora aceita `["Esmeralda","Diamante","Safira"]` (antes só gatilhava com Esmeralda).
- **§315**: "corda e gancho de ferro" agora exige `requer_itens_todos: ["Corda","Gancho"]` (antes só checava Corda).
- §159/§342 (dois punhais) continuam como estavam — duas `escolhas` separadas também resolve bem quando são só 2 itens e cada um merece seu próprio rótulo de botão.

### 🟢 `combate.forca_ataque_letal` — desfecho instantâneo por Força de Ataque do inimigo
Novo campo `{ valor, destino, mensagem }`: se a Força de Ataque do inimigo numa rodada atingir esse valor, o combate termina imediatamente (derrota), independente da Energia restante. Resolve §143 (Escorpião: FA 22 = derrota instantânea, vá para §2) — regra rara (1/36 por rodada) mas agora fielmente implementada.

### 🟢 `combate.parar_apos_ferimento.teste_sorte` — encadeia um teste de sorte em vez de ir direto a um destino
`parar_apos_ferimento` (objeto) agora aceita `teste_sorte: {sucesso, falha}` em vez de (ou além de) `destino` — ao atingir o nº de ferimentos causados, testa a Sorte do jogador e navega pro destino correspondente. Resolve a cadeia da Besta Sangrenta: §225 e §294 agora testam sorte de verdade ao vencer a 1ª Série de Ataque (sucesso→97, falha→21, que já fazia seu próprio segundo teste) — a probabilidade real do livro (dois testes possíveis) está preservada, não é mais uma aproximação.

## ✅ Lacunas do motor — todas fechadas

### 🟢 §148 — `combate.fuga_apos_ferimentos` (novo campo)
Irmão do `fuga_apos_rodadas` que já existia, mas contando **acertos causados** em vez de rodadas transcorridas — desbloqueia o botão de Fugir só depois de N ferimentos causados no inimigo. Aplicado como `fuga_apos_ferimentos: 1` em §148 (só foge depois de matar o primeiro Cão de Guarda da dupla).

### 🟢 §209 — `descartar_item` (campo já existia no motor, só não tinha sido usado neste livro)
Descoberto que o motor já tem esse mecanismo pronto: `descartar_item: { destino, ouro_alternativo?, destino_recusar? }` renderiza um botão pra cada item do inventário do jogador, ele escolhe qual descartar e segue pro destino. Aplicado em §209 (`descartar_item: {destino:356}`) — resolve exatamente "risque um item à sua escolha", com UI de verdade, sem precisar de nada novo no motor. Único risco (pré-existente do próprio recurso, não introduzido agora): se o jogador chegar a esse parágrafo sem nenhum item no inventário, a tela trava com um aviso "não é possível continuar por este caminho" — cenário raro dado o quanto de itens o livro distribui até ali, mas vale ter em mente.

## Flags de conhecimento pendentes de fechamento

- **`bebeu-liquido-bambu`** (introduzida em §182): deveria ser setada em §147, mas §147 só é alcançável se §13 apontasse pra lá — e §13 aponta pra §141 (errata confirmada, ver abaixo). Na prática, seguindo o livro à risca, essa flag nunca é setada por esse caminho, e o jogador sempre cai no ramo "não bebeu" em §182 mesmo tendo bebido. Consequência direta da errata do §13, não vou mexer sem autorização.
- **`leu-poema-garota-espirito`** (introduzida em §188, resolvida em §229): ✅ fechada, sem pendência — §229 seta a flag corretamente.

## Itens com nome pendente de confirmação na origem

- **"Tubo de Madeira"** — usado em §47/§10; origem confirmada em §257. ✅ sem pendência.
- **"Anel dos Desejos"** — usado em §50/§64/§74; origem confirmada em §251. ✅ sem pendência.
- **"Amuleto de Osso de Macaco"** — usado em §129; origem confirmada em §281. ✅ sem pendência.
- **Nomenclatura "Gancho" vs "Gancho de Ferro"**: §33/§150 usam item `"Gancho"`; §129/§167/§171 falam em "gancho de ferro" só narrativamente (sem `requer_item`), então não há impacto funcional — possível o mesmo objeto, mantido como observação.

## Erratas confirmadas do livro original (mantidas fielmente, não alteradas)

### §13 → §141
§13 manda "beber o líquido" para §141 (Demônio do Espelho, sem relação nenhuma com beber água de bambu — o conteúdo que bateria é §147). Usuário confirmou via foto da página impressa que o original realmente traz "vá para 141". Mantido `141` sem alterar.

### §218 → §65 — ❌ NÃO é errata (retratação de uma suspeita anterior)
Cheguei a marcar esse caso como possível errata e pedir pra você procurar outra edição do livro — pode descartar a busca. Com §65, §345 e §372 todos recebidos, ficou claro que bate perfeitamente: §65 é um nó de verificação reaproveitado ("bebeu a Poção de Detecção de Cilada?"), usado tanto na cena do livro-armadilha (§284→398) quanto na cena da jóia armadilhada do guerreiro morto (§218). Sucesso (bebeu) → 345 (percebe o perigo, não entra). Falha (não bebeu) → 372 (toca na jóia, é esmagado pelo teto). Está correto como está.

## Convenções adotadas para este livro

- **Sem redundância texto/escolha**: `texto` nunca repete a frase "Se quiser... vá para X" de uma escolha — vira só o rótulo do botão em `escolhas[].texto`, adaptado pra fazer sentido como ação isolada. Vale pra `escolhas` comuns; `teste_sorte`/`rolagem_dado`/`combate` mantêm a narrativa de contexto (a mecânica já não repete números de destino na tela).
- **Item "requer X"**: condições tipo "Se você tiver [item], vá para X; se não, vá para Y" viram duas `escolhas`, uma com `requer_item` — a alternativa "sem o item" sempre visível, a outra só aparece com o item no inventário.
- **Combate "duplas"** (§124, §143, §151, §166): "duas partes de um mesmo inimigo atacam toda rodada, mas só uma pode ser ferida por vez" usa `combate.modo_especial: "duplas"` + `dupla: N` em cada monstro — diferente do combate sequencial comum ("lute um de cada vez", só um array de monstros sem `modo_especial`).
- **`combate.parar_apos_ferimento`** (§172, §236): "vença sua Nª Série de Ataque e já segue pro destino" (vitória por nº de acertos causados, não por zerar a Energia do monstro). Aceita também `teste_sorte: {sucesso, falha}` em vez de `destino` fixo (§225/§294 — Besta Sangrenta), quando o livro pede um teste de sorte no momento do ferimento decisivo em vez de ir direto a um resultado.
- **Reencontros do mesmo combate por caminhos diferentes**: vários combates (Orcas em §91/§189/§326/§380, Mantécora em §6/§196/§247, Guardiões Voadores em §151/§166, Diabo do Poço em §203/§245/§349) aparecem mais de uma vez com os mesmos monstros mas contextos de entrada diferentes (às vezes com dano/penalidade prévia) — são pontos de convergência legítimos da história, não duplicação de erro.
- **Correção silenciosa de erros de OCR/digitação óbvios**: caracteres corrompidos (`□uxá-lo`, `□oloca-la`, `□obra-la`, `□etira-la`) e erros claros de datilografia ("paia protegê-la"→"para protegê-la", "a raça"→"a taça") foram restaurados sem alterar o sentido — são falhas de digitalização, não intenção do autor.
- **§28** — o texto original diz que você veste a cota de malha do Anão "sobre sua cabeça" (estranho para uma armadura de corpo). Mantido literal, sem corrigir — é conteúdo do livro, não decisão minha.
