# Handoff vigente — TrainForge

Atualizado em **01/12/2026 (BRT)**. Checkout `C:/dev/TrainForge/trainforge`. Última versão publicada: 0.5.26+56 (02/12): [v0.5.26](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.26), SHA-256 `6499dc2f74b4981c…`, 156.198.910 bytes, download público conferido e instalada no Galaxy A34; corrige P55 (busca do catálogo) e a tela branca (P47). Antes: 0.5.25+55 (`7094037aa80a8943…`): correções do teste do autor (P44–P56). Antes: 0.5.24+54 (`4dbbfe29a4fb4367…`): fotos dos alimentos, ⚙️ de ajustes rápidos, Energia do dia com anel e divisão, anel no cartão da Alimentação. Antes: 0.5.23+53 (`a5099ff22f739fc4…`): energia do dia (NASEM 2023) e faixa por refeição (PAT), C11. Antes: 0.5.22+52 (`ab13064301c0c0c5…`), jejum e jeito de comer com Não/Sim (C9). Antes: 0.5.21+51 (`56f5664c38b2c8ba…`): régua, Refazer, troca de abas, "+" Refeição e IMC com cintura (rodada C). Anterior: v0.5.20 (`4acf6325d53f580b…`). Em `main` (push 4112408): proteína pela DGA 2025–2030, Alimentação em uma tela com "Refeições de hoje" e plano do Guia com "Trocar", medidas do corpo com silhueta e aba Medidas no Histórico, escala das abas pela tela (sem rolagem) e laranja só no "+". As seções de 19/11 abaixo ficam como registro.

## Pendências do app (lista do autor, 01/12)

Toda pendência pedida pelo autor entra aqui na hora em que é pedida; ao fechar, muda o estado e ganha o commit. Ordem não é prioridade.

### Rodada de 01/12

| # | Pendência | Estado |
|---|---|---|
| A1 | Inclusão (esboço v3): tabela do corpo para a água (nunca o gênero), origem opcional nas faixas do IMC, jeito de comer e jejum, nome e pronomes no primeiro uso, "Sobre você" no Perfil | **Feita**: `1d6b859`, `9bbfb79`, `ab3de68`, `11ed4ca`, `1f7d8b8`. O card "Seu jeito de comer" ficou em "Refeições de hoje" (não na tela principal, para não rolar). Fotos de exemplo por pessoa: não feito |
| A2 | Gordura estimada pela fórmula da Marinha dos EUA, com o ponto "abdômen no umbigo" | **Feita**: `fbc8fd9` |
| A3 | Lembrete semanal das medidas (aviso dentro do app) | **Feita**: `4173b33`. O do peso também é aviso dentro do app, não notificação do sistema (ver P8) |
| A4 | Plano: kcal de cada item e última quantidade registrada | **Feita**: `3a6194a` (diário lido 60 dias para trás) |
| A5 | Tela inicial, opção C: primeiros passos | **Feita**: `a6fff8b` |
| A6 | Navbar: ícone da tela aberta laranja | **Feita**: `982d7ec` |
| A7 | Tirar a seta de histórico da água e o "Histórico ›" da Consistência | **Feita**: `982d7ec` |
| A8 | Open Food Facts: baixar a base completa de novo | **Não precisa agora** (autor, 01/12): a base de 17/11/2026 já é do ano corrente, que é o que o plano pede. Atualizar periodicamente; o catálogo completo leva cerca de 20 h para gerar e passa de 4 GB |
| A9 | Versão 0.5.19, publicar o APK e registrar | **Publicada** em 01/12: [v0.5.19](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.19), SHA-256 `2cf7f3beb3153d48…`, 153.366.292 bytes, download público conferido; com a base Open Food Facts de 17/11 (A8 fica pendente) |

### Rodada de 01/12 (tarde): travamento e prints 1–3 do celular

| # | Item | Estado |
|---|---|---|
| B1 | Travamento ao preencher altura e peso no cadastro | **Causa achada e corrigida**: ao terminar de arrastar, o encaixe da régua disparava outro "fim de rolagem", que pedia outro encaixe, sem parar (estouro de pilha reproduzido em teste); além disso, o traço verde do meio engolia o toque, e quem pegava a régua pelo meio não conseguia arrastar. Agora o encaixe roda uma vez, o traço deixa o toque passar e a régua só redesenha o número enquanto se move. Teste novo arrasta a partir do meio |
| B2 | Outros pesos encontrados na varredura | Conferência do catálogo de alimentos (SHA-256 de 103 MB) e leitura da biblioteca de treinos (330 KB) saíram da linha da interface; o cartão de fotos da Hoje e o carrossel de objetivos param quando a aba não está na tela |
| B3 | Print 1: objetivo | Cartão mais largo, título em 2 linhas, bolinhas visíveis, dica dentro do cartão, sem o card repetido "Como fica o seu dia", rodapé virou uma linha clara que abre fonte e aviso |
| B4 | Print 2: folha da água | Padrão de notas do app (💡 Dica, ⚠️ Atenção, 📚 Fonte) em `info_note.dart`; a escolha fica marcada antes de a folha fechar |
| B5 | Print 3: Alimentação | Selo do objetivo em tamanho normal (o espaço do jejum dividia a linha), "Ajustar" menor à direita, "+ Garrafa" centralizado como o copo |
| B6 | Prints 4–7 | Viraram a rodada C abaixo |
| B7 | Medir no aparelho | Feito na rodada C (C1–C3) |

### Rodada de 01/12 (noite): teste no celular e prints 1–6

Medido no Galaxy A34 (60 Hz) com build `TF_FRAME_LOG` (quadros acima de 16,7 ms e bloqueio da linha da interface no logcat).

| # | Item | Estado |
|---|---|---|
| C1 | Régua de altura e peso no celular | **Corrigida**: arrastar pelo meio, devagar ou rápido não gera quadro lento nem bloqueio. Achado no aparelho: o deslize até a marca era cancelado na hora (começava dentro do próprio "fim de rolagem") e a régua parava entre duas marcas; agora começa logo depois e sempre encaixa (6 de 6 arrastes) |
| C2 | Troca de abas | **Otimizada**: cada troca reconstruía todas as abas visitadas (30–53 ms); agora as páginas são reaproveitadas. Quadros com construção acima de 16 ms: 11 → 4 na mesma sequência. Sobra 1–2 quadros por troca no desenho da aba que entra (fotos), ver P31 |
| C3 | Abertura do app | 293 ms até o app a frio, sem bloqueio. Só na primeira abertura depois de instalar: ~4,6 s de preparação (conferência do catálogo, sem travar a tela) e um quadro de 2,8 s (sombreadores do Impeller), ver P32 |
| C4 | "Refazer perguntas iniciais" sumiu do Perfil | **Corrigido**: a página procurava as respostas a partir da própria rota, acima delas. Refazer agora guarda as respostas e os dados do corpo (antes apagava pesagens e medidas) |
| C5 | Atalhos do "+" | Treino, Água e Peso já iam ao lugar certo; **Refeição** agora abre "Refeições de hoje" (antes só trocava de aba). Fecha P2 |
| C6 | Print 2: IMC só com o peso | **Corrigido**: o IMC aparece depois de medir a cintura (Lancet 2025: o IMC é triagem e precisa de outra medida); sem a cintura, uma linha pede a medida |
| C7 | Print 1: subtítulo amarelo e nota azul | Subtítulo "0 de 4 · na ordem…" removido; nota do jeito de comer reescrita |
| C8 | Print 6: nota vermelha | Encurtada: "Pulou ou mudou a ordem? Tudo bem, nada fica bloqueado." |
| C9 | Print 1: jejum e jeito de comer | **Feito (opção 1 nos dois, escolha do autor)**: "Você faz jejum?" e "Tem algo que você não come?" com Não/Sim; "Não" fecha o cartão em uma linha com "Mudar"; "Sim" mostra as opções. A resposta fica salva no perfil (`fasts`, `restricts`). Esboços: [Esboços Refeições de Hoje](https://claude.ai/artifact/DJn7orHhCCfD15FsNmg7ms). Conferência na tela do celular pendente: exige login |
| C10 | Prints 3–5: plano e troca no modelo do app de referência (foto, porção em g e kcal, total, Trocar; tela "Escolha um alimento") | Esboço no mesmo link; **aguardando decisão das fotos**: TACO e USDA não têm imagens; OFF só tem fotos de embalados, com CC BY-SA (crédito e mesma licença) |
| C11 | Print 6: estimativa por refeição com margem | **Feito (0.5.23)**: ano de nascimento e nível de atividade em Sobre você e no cartão "Energia do dia" de Refeições de hoje (só com consentimento de saúde); o sexo vem da tabela do corpo já existente ("Não sei" usa o meio, como a água). Energia: NASEM 2023, Tabela S-3 (19+, para manter o peso), margem = RMSE da Tabela S-1 (339/246 kcal). Por refeição: PAT, Portaria Interministerial 5/1999, art. 5º §3º (redação da 66/2006): 15–20% no café e lanches, 30–40% no almoço e jantar. Menor de 19 ou dado faltando: sem número. Conferência na tela do celular pendente (exige login) |
| C12 | Atualizar a base Open Food Facts | Não precisa agora: o download de 17/11/2026 já é do ano corrente; atualizar periodicamente (ver A8) |

### Pendentes

| # | Pendência | Observação |
|---|---|---|
| P1 | Alimentos sugeridos conforme cultura, religião e origem (a inclusão muda o que aparece da base) | **Feito (04/12). Aguardando validação do autor no celular.** Pesquisa: [pesquisa-inclusao-cultural-alimentacao.md](../../conteudo/pesquisa-inclusao-cultural-alimentacao.md); esboços aprovados em [Inclusão: exemplos visuais](https://claude.ai/artifact/BGidafFPPtffUrugjy4X8s). No app: novas práticas (sem carne bovina, sangue, álcool, cafeína, café ou chá) e "Alimentos que eu evito" (qualquer item, sem motivo) em `eating_style.dart`/`eating_style_cards.dart`; etiquetas por palavra-chave nos 597 itens da TACO, pratos mistos ficam "sem informação" para vegetariano/vegano; "Comidas de casa" por região do Brasil (`regional_foods.dart`, só pt-BR) primeiro nas trocas, com selo "De casa"; "Cadastrar meu prato" com foto que fica só no celular (`own_food_photos.dart`). Teste: `test/inclusion_food_test.dart`. Pendentes: revisar a lista de comidas por região (curada do guia *Alimentos Regionais Brasileiros*, MS 2015); oferta do pacote regional fora do Brasil não feita (pacotes não publicados) |
| P2 | Atalhos do botão "+" ainda não levam a nada | **Fechado** em C5 |
| P3 | Unificar o registro de refeição: hoje há três caminhos ("Como quer registrar?", anel → Refeições de hoje → plano, atalho do "+"); o plano por etapas não tem voz nem foto | Precisa de esboço |
| P4 | Treinos de fato (programas) | Bloqueado por conteúdo revisado (V1-015/016) |
| P5 | Vídeos e GIFs dos exercícios: pesquisar, comprar/licenciar e implementar | Compra só com autorização |
| P6 | UX da tela de treino | Precisa de esboço |
| P7 | Tour guiado do app na primeira abertura | **Implementado (02/12), opção holofote**: `lib/shared/widgets/spotlight_tour.dart`; 6 passos (dia, +, Alimentação, Treino, Evolução, perfil), uma vez por conta, "Ver o tour do app" no menu da foto. Textos a ajustar com o autor no celular. **Aguardando validação do autor no celular.** |
| P8 | Notificações reais do sistema (push), alegres, animadas e leves, inclusive durante o treino | Hoje os lembretes são avisos dentro do app |
| P9 | Widgets do app na tela inicial do Android | — |
| P10 | Modo escuro em todas as telas (depois de todas prontas) | Esboços seguem só no claro |
| P11 | Atualizar o Figma com base no app atual | — |
| P12 | Documentação, diagramas e graphify revisados como um todo | — |
| P13 | Instalar a skill "Untangle Codebase" (Maze) e procurar funções duplicadas e arquivos sem uso | — |
| P14 | MiroFish (666ghj, GitHub): simular público para avaliar o app | Avaliar custo de IA antes |
| P15 | Revisar os 40 requisitos de conformidade (autenticação, criptografia, LGPD, consentimento, cookies, termos, preços, reembolso, logs, backups, incidentes, testes de segurança, CDC, Marco Civil etc.) | Auditoria de conformidade |
| P16 | Pesquisar se Redis vale a pena | — |
| P17 | Revisão geral de segurança | — |
| P18 | Avaliar se webhooks são necessários | — |
| P19 | Pesquisar hospedagem gratuita e segura (onde e qual) | Hoje: Vercel Hobby + Neon |
| P20 | Regras da Play Store: pesquisar e implementar | — |
| P21 | Claude e Codex revisando juntos: vulnerabilidades, UX, clean code, segurança e revisão geral | — |
| P22 | Faixa da panturrilha: os cortes vêm de consensos de sarcopenia (AWGS 2019, EWGSOP2), definidos e validados em pessoas idosas; exigiria perguntar a idade | Decisão do autor |
| P23 | Evolução com treinos registrados: a lista de sessões pode fazer a tela rolar | Verificar |
| P24 | Texto do IMC mais curto, com "Saiba mais" | **Feito (02/12)**: uma linha ("Uma triagem, não um diagnóstico.") + "Saiba mais" abre folha com 💡/⚠️/📚; o aviso sem cintura ficou em uma linha. pt/en/es. **Aguardando validação do autor no celular.** |
| P25 | Login Google real a confirmar no celular; pacotes regionais (itens 3 e 4 abaixo) | De 19/11 |
| P26 | iOS e lojas (EP11) | Backlog |
| P27 | Exemplos de corpo escolhidos pela pessoa | **Feito (04/12). Aguardando validação do autor no celular.** Esboço aprovado: [Inclusão: exemplos visuais](https://claude.ai/artifact/BGidafFPPtffUrugjy4X8s), tela 3. No app: 21 camadas SVG do Open Peeps (Pablo Stanley, CC0) em `assets/body_figure/`; `body_figure.dart` monta corpo (peito reto/com seios), cabelo (5), idade (3) e tom (10, escala Monk), todos independentes, pele tingida pelo tom, balanço suave que para com movimento reduzido e peças pré-carregadas. Seletor "Quem aparece nos exemplos" em Sobre você; as telas de medida desenham a pessoa escolhida com as linhas de fita (sem escolha, o corpo segue a tabela de referência). A escolha da tabela de referência continua com a silhueta simples. Teste: `test/body_figure_test.dart`. Pendentes: perna protética como opção independente (cota do Figma acabou); conferir no aparelho a posição das linhas de fita em cada corpo |
| P29 | Aplicar o padrão de notas (💡 Dica, ⚠️ Atenção, 📚 Fonte) nos outros textos explicativos do app | Começou na folha da água e no objetivo |
| P30 | Medir o custo do vidro (Liquid Glass "premium") na barra e no topo em celulares mais fracos e, se pesar, usar uma qualidade menor | Medir no aparelho |
| P31 | Troca de abas: 1–2 quadros de 27–38 ms no desenho da aba que entra (fotos e vidro) | Medir de novo depois de P30 |
| P32 | Primeira abertura depois de instalar: aquecer os sombreadores do vidro durante a abertura | Avaliar; só acontece uma vez por instalação |
| P33 | Jejum e jeito de comer no formato escolhido | **Fechado** em C9 (0.5.22) |
| P34 | Fotos de alimentos reais no plano e na troca | **Feito (0.5.24)**: 205 entradas, 2 MB, fotos 200 px do Wikimedia Commons (só domínio público, CC0 ou CC BY; cada uma revisada à mão), créditos em Fontes → Fotos dos alimentos, `tools/fotos_alimentos.py` instala e confere. 469 de 597 itens da TACO e 45 de 49 do plano têm foto; faltam leite, castanha-do-pará, cocada e jiló (sem foto livre adequada) |
| P35 | Estimativa de kcal por refeição | **Fechado** em C11 (0.5.23) |
| P36 | Skeleton (esqueleto de carregamento) nas telas que leem dados | **Feito (02/12)**: `lib/shared/widgets/skeleton.dart`; só aparece se a carga passar de 400 ms (rede boa não vê), pulsa leve e fica parado com movimento reduzido. Hoje, Alimentação (refeições, plano, troca, diário), Evolução, Atividade, catálogo e detalhes, Configuração de treino, textos legais e créditos. Ações (salvar, confirmar, Google) seguem com barra. Não medido no aparelho. **Aguardando validação do autor no celular.** |
| P37 | Auditoria de segurança e conformidade: conferir item por item (lista abaixo, prints do autor de 01/12) e registrar evidência, "não se aplica" com motivo ou correção | Pedido do autor (01/12); nada conferido ainda |
| P38 | Ajuste rápido em popup | **Feito (0.5.24)**: ⚙️ ao lado do título abre folha de baixo (até 75% da tela, rola em celular pequeno, abre por cima da barra) em Refeições de hoje, Energia do dia, Corpo e Medidas |
| P39 | Energia do dia com o visual vivo do app | **Feito (0.5.24, opção B)**: tela com anel colorido das refeições, cartões por refeição e perguntas uma por vez (ano na roleta, atividade em cartões, divisão do dia). Divisões prontas e "Do meu jeito" (− / + de 5%) só na ⚙️; só o padrão segue o PAT, as outras são escolha da pessoa |
| P40 | Fotos dos alimentos: busca no Commons em 2 rodadas (TACO e fotos específicas), andamento em `.local/fotos-alimentos/andamento.md`; o celular ainda não tem fotos (0.5.23 não as inclui) | Em andamento; depois revisar uma a uma, instalar e publicar |
| P41 | Revisar a tela que abre ao tocar em "Registrar" alimento: registro por fala, por foto e a busca | Pedido do autor (01/12), para uma próxima rodada; detalhar com o autor antes |
| P42 | Alimentação: cartão do dia com anel colorido | **Feito (0.5.24, opção 1)**: anel com uma fatia por refeição (cor quando registrada), fundo padrão, sem os ícones; a energia mostra a meta do dia quando existe |
| P43 | Varredura de desempenho no celular da 0.5.24 (anel, fotos, ⚙️) | A depuração sem fio caiu em 02/12; feita só por código e testes (320 px e texto 2×). Medir no aparelho na próxima conexão |
| P44 | Fotos: 5ª busca no Commons para os 86 alimentos (119 itens da TACO) ainda sem foto: peixes e frutas regionais, pratos típicos, leite, chocolate, couve, couve-flor, amendoim, castanha-do-pará, noz, soja, paçoca | **Feito (0.5.25)**: 22 fotos novas; com P54, 537 de 597 itens da TACO têm foto (90%) |
| P45 | Próxima ordem do autor (02/12): finalizar as telas Alimentação e Energia do dia (testar a 0.5.24 no celular), depois Treino e a questão dos vídeos | Registrado |
| P46 | Cadastro (altura e peso): os botões − e + mexem quando o número muda de largura (1 ocupa menos que 8); fixar a largura do número (algarismos de mesma largura) | **Feito (0.5.25)**: número com largura fixa e algarismos de mesma largura; − e + não mexem |
| P47 | Primeiro acesso: tela branca por alguns segundos entre o fim das perguntas e a tela inicial. Investigar se é carregamento (então skeleton) ou peso/bug, e remover | **Mitigado (0.5.26), medido**: o primeiro quadro da tela principal após instalar/atualizar ainda leva ~2,2 s (uma vez por instalação). O branco vinha do fade de entrada (1º quadro com opacidade 0): o fade saiu, então a tela anterior fica até o conteúdo aparecer. O aquecimento de efeitos (abertura e perguntas) não removeu o quadro lento; próximo passo, se ainda incomodar: descobrir o que o quadro carrega (imagens grandes do topo) |
| P48 | Bug visual no menu do ícone de perfil (cartão com as opções) | **Feito (0.5.25)**: o cartão do menu ficou quase opaco (o título aparecia através dele) |
| P49 | Evolução: ao registrar o peso, os pontos do gráfico que acompanham o dedo não estão fluidos como na tela inicial; descobrir qual dos dois está errado e corrigir | **Feito (0.5.25)**: a régua do registro de peso acompanha o dedo a cada quadro (antes pulava de 0,1 em 0,1 kg) e só ela redesenha |
| P50 | Corpo/Medidas: o ícone de informação abaixo do título abre com atraso e bugado e está no lugar errado; deve ficar ao lado da ⚙️ das medidas | **Feito (0.5.25)**: ⓘ ao lado da ⚙️ nas Medidas, abre na folha de baixo |
| P51 | Corpo: o cartão "Quer um resultado mais certo…" vem aberto por padrão. Deve mostrar só a pergunta, a explicação e a escolha entre responder ou manter como está (nunca pré-marcado); ao tocar, abre o cartão de baixo com as opções | **Feito (0.5.25)**: só a pergunta, a explicação e duas escolhas iguais (Manter como está / Escolher origem); a lista abre ao tocar |
| P52 | Alimentação: os cartões que passam com o objetivo cortam a caixa quando o texto é longo; rever | **Feito e conferido no aparelho (0.5.26)**: os 6 cartões cabem inteiros |
| P53 | Energia do dia: "só o padrão segue o PAT" sem explicar o que é o PAT; explicar em poucas palavras (programa do governo para a alimentação do trabalhador) | **Feito (0.5.25)**: o PAT vem explicado (regra do governo para as refeições de quem trabalha) |
| P54 | Fotos: quando não houver foto do item exato, reaproveitar a de um alimento equivalente (ex.: leite de vaca integral e os outros leites, os bifes entre si); rever junto com a 5ª busca (P44) | **Feito (0.5.25)**: peixes regionais usam a foto de peixe; leite, a do copo de leite; peru, a do frango; coentro, acelga e catalonha, folhas equivalentes. Leite condensado e de coco ficam com ícone |
| P55 | Registrar refeição: o botão de registrar ficou desabilitado e "Trocar" alimento não carrega nada. Investigar e corrigir (possível bug grave) | **Corrigido (0.5.26), causa achada no aparelho**: a busca do catálogo juntava os termos com " AND "; no SQLite do celular (sintaxe padrão do FTS) o AND vira uma palavra a procurar, então todo nome com 2+ palavras não achava nada (plano "Não encontrado", Registrar desabilitado, Trocar vazio). Agora os termos são separados por espaço. Conferido no Galaxy A34: plano carrega com fotos e kcal, botão habilitado. Também: kcal do plano arredondado |
| P56 | Atalho "+" → Água: abrir o registro rápido de água (como o do peso), sem ir para a tela Alimentação. "Refeição" já está certo | **Feito (0.5.25)**: o atalho abre o registro rápido de água (folha de baixo), sem sair da tela |
| P57 | "Conheça o app sem criar conta" | **Implementado (02/12), opção histórias**: `guest_page.dart` com 5 histórias animadas (avançam sozinhas, segurar pausa, toque volta/avança, "Pular"); a última abre treinos, alimentos e o Google. Parado com movimento reduzido. **Aguardando validação do autor no celular.** |
| P58 | Privacidade e Conta: deixar mais intuitivo e organizado | **Para 03/12**, assim que o limite de uso renovar, junto com P44 |
| P59 | Vídeos dos exercícios que faltarem no pacote, de graça e no mesmo visual | **Pesquisa feita (02/12)**: [pesquisa-videos-exercicios-gratuitos.md](../../conteudo/pesquisa-videos-exercicios-gratuitos.md). Não há MCP gratuito que gere no mesmo visual; a licença MoveKit proíbe IA sobre os assets. Caminho: Blender + mcp-for-blender (MIT) + MakeHuman (CC0) + Mixamo/FreeMoCap, com ficha de estilo medida no pacote. Aguarda compra do pacote e autorizações |
| P60 | Abertura A+D com saída 1 | **Implementado, falta ver no aparelho** (`app_opening.dart`): 2 s de abertura com o TF pulsando e os ícones, o verde clareia e o TF voa até o logo do topo, esqueleto até a tela de baixo estar desenhada, e cada bloco some em sequência revelando o componente. Letra Outfit ainda não baixada (cai na Inter até lá). Celular estava sem login em 03/12, então a abertura não foi vista |
| P61 | Fotos: rodadas até cobrir todos os itens da TACO | 9 rodadas feitas (02/12): 595 de 597 itens com foto (291 arquivos), contando equivalentes (sarapatel, dobradinha, virado, maria mole, cuxá, arroz carreteiro, barreado). Sem foto: fermento biológico (sem foto livre do tablete) e o item "L" (erro da base). Isotônico mostra garrafa Gatorade (CC BY 4.0): trocar se a marca incomodar. Detalhes em `.local/fotos-alimentos/andamento.md` |
| P62 | Plano de refeição e troca **iguais ao app de referência** (C10): porção em g e kcal por alimento, total estimado da refeição, "Trocar" com contorno, tela "Escolha um alimento" com busca, lista com foto e "+", e Confirmar | Lembrete do autor (03/12): ainda não está igual; as fotos já entraram (P34), falta o layout |
| P64 | Modo de teste com carregamento lento para conferir skeleton e transição | **Feito (02/12)**: build com `--dart-define=TF_SLOW_LOAD_MS=5000` atrasa leituras da API (GET) e das bases locais; conteúdo que substitui o skeleton entra com fade suave (`SkeletonFadeIn`). Desligado em build normal. **Aguardando validação do autor no celular.** |
| P63 | Sessão não sobreviveu ao reinício do app (03/12): depois de fechar e reabrir (force-stop), o app voltou para a entrada sem login. Investigar com o autor logado: entrar, reabrir e ler o registro | Possível bug grave; autor vai entrar depois. Só então ver a abertura nova no aparelho (P60) |
| P28 | Revisar as frases do jejum da Quaresma no texto do Código e os horários do Ramadã (a pessoa digita; o app não calcula o sol) | Conferir fontes |

### Auditoria pendente (P37): verificações pedidas pelo autor

Fonte: dois prints enviados pelo autor em 01/12 ("40 requisitos para seu app feito com IA não ser processado" e "5 erros"). Estado de todos: **não conferido**. Ao conferir, anotar evidência (arquivo, teste, configuração) ou "não se aplica" com motivo; itens de cobrança só valem se o app passar a cobrar.

| # | Verificação | # | Verificação |
|---|---|---|---|
| S1 | Autenticação segura | S21 | Termos de uso |
| S2 | Controle de acesso | S22 | Transparência de preços |
| S3 | Criptografia de dados | S23 | Cobranças transparentes |
| S4 | HTTPS / TLS | S24 | Cancelamento de assinaturas |
| S5 | Hashing de senhas | S25 | Política de reembolso |
| S6 | SQL injection | S26 | Identificação do fornecedor |
| S7 | XSS / CSRF | S27 | Publicidade transparente |
| S8 | Rate limiting | S28 | Depoimentos autênticos |
| S9 | Proteção de APIs | S29 | Licenças de uso |
| S10 | Auditoria de dependências | S30 | Transparência sobre IA |
| S11 | Política de privacidade | S31 | Backups automatizados |
| S12 | Bases legais (LGPD) | S32 | Logs seguros |
| S13 | Minimização de dados | S33 | Monitoramento de ameaças |
| S14 | Finalidades documentadas | S34 | Resposta a incidentes |
| S15 | Gestão de consentimento | S35 | Notificação de incidentes |
| S16 | Política de cookies | S36 | Testes de segurança |
| S17 | Direitos dos titulares | S37 | Revisão de código |
| S18 | Exclusão de dados | S38 | Privilégios administrativos |
| S19 | Retenção de dados | S39 | Gestão de vulnerabilidades |
| S20 | Contratos com operadores | S40 | Auditoria de conformidade (LGPD, Código de Defesa do Consumidor) |

Erros comuns do segundo print, conferir também:

| # | Verificação |
|---|---|
| S41 | RLS (segurança por linha) desligado no banco: conferir se cada consulta filtra pela conta dona do dado |
| S42 | Segredo no front end: nenhuma chave ou senha dentro do APK |
| S43 | Permissão só no front: toda regra de acesso repetida no servidor |
| S44 | Sem rate limit nas rotas da API |
| S45 | Webhook sem assinatura: todo webhook recebido confere a assinatura |

## Fluxo pedido pelo autor

Regra de 01/12: cada rodada de ajustes, melhorias ou complementos termina com uma varredura de impacto e desempenho (o que pode travar ou pesar no celular: trabalho pesado na linha da interface, página inteira redesenhada a cada quadro, animações contínuas, vidro/blur), medindo no aparelho quando conectado; o commit sai só depois dela.

Pendências tratadas **uma por vez**; ao fechar cada uma: commit/push quando houver mudança (sem coautor Claude), `python tools/gerar_documentacao.py --write --check`, diagramas se o produto mudou e `python tools/atualizar_graphify.py --write`. Stage explícito por path, nunca `git add .`; gitleaks no staged antes de commitar.

| # | Pendência | Estado |
|---|---|---|
| 1 | APK release | **Concluída**: 0.5.0+30 assinado e verificado (abaixo) |
| 2 | Importar pacote Brasil + Portugal no Neon | **Cancelada**: banco fica só com o Brasil ([melhoria](../../planejamento/melhoria-pacotes-regionais.md)) |
| 3 | Publicar pacotes no GitHub Releases | Adiada para a melhoria dos pacotes regionais |
| 4 | Commitar tela de pacotes + manifest do pacote Brasil | Pendente |
| 5 | Google: `TF_GOOGLE_SERVER_CLIENT_ID` na Vercel e teste de login | **Servidor configurado** e consentimento **Em produção**; login real a confirmar no celular |
| 6 | Licença proprietária + Termos/Privacidade | **Implementada** (abaixo) |

## Arquitetura de distribuição (19/11)

- **API**: `https://trainforge-api.vercel.app` (Vercel Hobby, projeto `trainforge-api`, região gru1, root `services/api`, deploy a cada push em `main`). Entrada `services/api/api/index.go` → pacote público `serverless` → `internal/app` (mesma montagem de rotas do servidor `cmd/api`). `vercel.json` reescreve tudo para `/api/index`. Proxy confiável `127.0.0.1/32`; o edge da Vercel substitui `X-Forwarded-*`.
- **Banco**: Neon gratuito, organização `org-rapid-leaf-05707803` (não é a org Neon×Vercel do autor; os 4 bancos dele não foram tocados), projeto `trainforge` (`fragrant-recipe-20177567`), região sa-east-1, database `trainforge_v1_prod`, 16 migrations. Papéis: `trainforge_owner` (dono/migrações), `trainforge_runtime` (grants de `tools/db_permissions.py`) e `trainforge_api` (login da API, membro de `trainforge_runtime`). Conexões só em `.local/neon.env` e na variável sensível `TF_DATABASE_URL` da Vercel.
- **Conteúdo no Neon**: 73 itens de exercícios (`import-content`) e pacote alimentar **Brasil** ativo (57.326 alimentos, artefato `04a6bf39…ee9a`). `import-food` legado falhou ("food review evidence changed", evidências compactadas); não necessário com o catálogo novo. Importadores só aceitam o Neon com `TF_HOSTED_TARGET=neon`, host `*.neon.tech`, TLS e database `trainforge_v1_prod`.
- **Catálogo alimentar**: `tools/food_catalog_slim.py --pack br|br-pt` recorta o catálogo completo assinado (`.local/food-catalog/full-assets` + `distribution/catalog.sqlite`) em pacotes regionais assinados com a mesma chave: genéricos (TACO, Ciqual, CoFID, USDA Foundation/SR Legacy/FNDDS) + produtos Open Food Facts do(s) país(es).

| Pacote | Alimentos | Gzip/ZIP | Instalado | Onde |
|---|---|---|---|---|
| `br` | 57.326 | 41 MB | 103 MB | Embutido no APK; ativo no Neon |
| `br-pt` | 78.262 | 52 MB | 129 MB | Download opcional (GitHub Releases) |
| completo | 6.702.350 | 3,2 GB | 8,8 GB | Só local (`.local/food-catalog/full-assets`) |

Hoje o app oferece só o pacote Brasil (aparece como **Instalado**, com aviso de tamanho e progresso no botão). O `br-pt` não é oferecido: substituiria o catálogo e alimentos portugueses não sincronizariam. Próxima melhoria, decidida pelo autor: [6 pacotes regionais que se somam](../../planejamento/melhoria-pacotes-regionais.md), publicados no GitHub Releases, com o banco só com o Brasil.

## Distribuição (19/11)

### Retomada da correção no celular (19/11, noite BRT)

- **0.5.3+33 publicada**, SHA `d3aa1962d5f6d7ea…`, [release](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.3). O autor instalou e confirmou que a busca alimentar funciona pelo servidor; Google não abria.
- **Causa nativa confirmada no aparelho** via ADB pareado por Wi-Fi: `ClassNotFoundException: io.flutter.plugins.GeneratedPluginRegistrant`. A classe também está ausente no DEX do APK 0.5.3. O script apagava o registrador e usava `--no-pub`, que pula sua regeneração. O cliente Android, SHA-1 do APK, cliente Web e consentimento Em produção foram conferidos sem mudar o Google Cloud.
- **0.5.18+48 publicada em 29/11** no [GitHub Release v0.5.18](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.18) (SHA `a160d9634bf3eec5…`, 152.562.680 bytes, mesmo certificado, download público conferido). Inclui a 0.5.17 não publicada: desfoque do topo em uma passada e só com conteúdo rolado; Histórico e Evolução leem o diário uma vez (`DiaryDays`); prévia do prato com cache. Mais: Evolução sem "Começar primeiro treino" e compacta; Corpo com média no gráfico e no IMC e ordem gráfico, IMC, Registrar peso, pesagens, lembrete; objetivo com "Escolher" pequeno; topo flutuante nas telas de consulta (formulários mantêm topo fixo). 443 testes, análise limpa; `test/no_scroll_test.dart` mede caber em 411×891 e 360×780 (Evolução em 360×640 ainda rola ~115; objetivo em 360×780 ~70). Não instalada/vista pelo agente.
- **0.5.16+46 publicada em 28/11** no [GitHub Release v0.5.16](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.16) (SHA `4782eb45cb5998a2…`, 152.415.280 bytes, mesmo certificado, download público conferido): histórico mensal (peso, água, energia, treinos) com comparação ao mês anterior, Corpo por mês, registro de refeição como prato com kcal/macros das fontes, ícone corpo + kg, topo flutuante com desfoque leve (25%) e correções do teste no A34 (Salvar sob a barra do Android, aviso da água persistente, piscada ao registrar água). 435 testes e análise limpa. Não instalada/vista pelo agente. O teste opcional `TF_RENDER_SHELL` trava (`pumpAndSettle`) na aba Alimentação desde as animações contínuas e grava em `.local/android-evaluation`; nesta rodada sobrescreveu `today`/`workouts-shell-preview.png`.
- **0.5.15+45 publicada em 28/11** no [GitHub Release v0.5.15](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.15) (SHA `b64a8c816d6452de…`, 152.021.940 bytes, mesmo certificado, download público conferido): Alimentação v2 (carrossel didático do objetivo, painel com anel contínuo e garrafa ajustável), botões principais verdes e Corpo na Evolução (pesagens, média semanal, IMC OMS, lembrete no app, bolha Peso no "+"). Não instalada/vista pelo agente.
- **0.5.14+44 publicada em 28/11** no [GitHub Release v0.5.14](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.14) (SHA `7d49088a2f2417c4…`, 151.399.176 bytes, mesmo certificado, download público conferido): "Refeições de hoje" na Alimentação e página "Metas de alimentação e água" em Fontes e transparência (ISSN/IOM/EFSA com DOI e regras próprias do app separadas). Não instalada/vista pelo agente.
- **0.5.13+43 publicada em 28/11** no [GitHub Release v0.5.13](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.13) (SHA `1e84ac60a85016f9…`, 151.382.216 bytes, mesmo certificado, download público conferido): Alimentação com objetivo (6 opções), meta de proteína pelo peso, anéis do dia (refeições por objetivo e água), água em gotas e "Registrar refeição". Meta de energia pendente (idade/atividade). Não instalada/vista pelo agente.
- **0.5.12+42 publicada em 28/11** no [GitHub Release v0.5.12](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.12) (SHA `396dae75c4969c14…`, 151.267.076 bytes, mesmo certificado, download público conferido): barra com fosco leve, leque do "+", Hoje do primeiro uso com a semana, Evolução com consistência do mês e dados reais. Não instalada/vista pelo agente.
- **0.5.11+41 publicada em 27/11** no [GitHub Release v0.5.11](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.11) (SHA `3093ccbe7c2420f4…`, 151.152.136 bytes, mesmo certificado, download público conferido): barra de vidro líquido com fosco, ícone ativo laranja, "+" de vidro sem borda, vidro nos painéis e botões principais. Não instalada/vista pelo agente.
- **0.5.10+40 publicada em 27/11** no [GitHub Release v0.5.10](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.10) (SHA `348610a2fb993371…`, 151.152.140 bytes, mesmo certificado, download público conferido): barra `GlassTabBar` estilo iOS 26 com lente arrastável, só o "+" saltado. Não instalada/vista pelo agente.
- **0.5.9+39 publicada em 27/11** no [GitHub Release v0.5.9](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.9) (SHA `0b9ec5ec73532a60…`, 150.251.016 bytes, mesmo certificado, download público conferido): barra Liquid Glass, ícone garfo+copo, água com um toque, foto do perfil. Não instalada/vista pelo agente.
- **27/11 — revisão da barra após teste na 0.5.8:** círculo afunda perto do "+", sem esticar/ripple, entalhe curvo, "+" maior saltado, lente `liquid_glass_widgets`, ícone comida+bebida, água com um toque (C43 parcial), foto do Google + trocar foto nos ajustes (só no aparelho). Detalhes em [navegação](../../planejamento/melhoria-navegacao-e-inicio.md).
- **0.5.8+38 publicada em 27/11** no [GitHub Release v0.5.8](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.8) (SHA `f49f2b9e434f769f…`, 149.275.904 bytes, mesmo certificado, download público conferido). Não instalada/vista pelo agente.
- **27/11 — C44 navegação implementada:** barra Hoje · Treinos · (+) · Alimentação · Evolução com nomes, painéis de vidro do "+" e do perfil, Hoje em dois cenários (1º uso com um cartão e "Começar"; com uso: semana e dia sem "—"), Treinos = biblioteca com filtros, Evolução = sessões + diário, "indisponíveis" fora, textos pt-PT do BR corrigidos. Detalhes e limites em [navegação em 5 posições](../../planejamento/melhoria-navegacao-e-inicio.md). Análise 0, 414 testes. **Não visto no celular** (autor fora de casa, com iOS); próximo: APK quando o autor puder instalar.
- **0.5.7+37 publicada em 26/11** no [GitHub Release v0.5.7](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.7) (SHA `a7d5290e6151ddd7…`, 149.259.112 bytes, download público conferido), redesenho do primeiro uso feito ao vivo pelo [teste por Wi-Fi](../../aprendizado/teste-ao-vivo-wifi.md). Tema claro corrigido (o nativo devolvia "system" sem preferência salva, `MainActivity.kt`). Perguntas iniciais após o consentimento de saúde (`lib/features/onboarding/`): animação de boas-vindas (lápis anotando o treino, `welcome_animation.dart`), gênero inclusivo, altura e peso só com consentimento, lugares em quadrados com as [fotos escolhidas pelo autor](../../conteudo/banners-creditos.md), confiança com medidor animado → nível; tudo opcional, criptografado só no aparelho; "Refazer perguntas iniciais" na conta. Tela inicial: cartão com fotos do lugar escolhido (troca a cada 5 s, zoom lento, botão de vidro "Ver treinos") e "+ Montar meu treino"; semana e números do dia só com registros, erro e resumo parcial continuam visíveis. Vidro fosco nativo (`BackdropFilter`, `glass_surface.dart`) na barra inferior, que agora flutua sobre o conteúdo; `expo-glass-effect` é Expo/iOS e os equivalentes Flutter (`liquid_glass_renderer` e forks) são pré-release e pesados, por isso não foram usados. Animações em loop param com reduzir movimento e em testes (`AppMotion.ambient`). 16 textos pt-PT trocados por pt-BR. Análise 0, 413 testes. **Não visto no celular:** animação de boas-vindas, fotos, vidro e nova tela de confiança foram feitos depois que o autor desconectou. Pendente: links/licenças das fotos (créditos acima), decisão sobre ano de nascimento + cartão de IMC/peso na Evolução, C41–C44.
- **Retorno do autor sobre a 0.5.6 (23/11):** voz entendeu "arroz, feijão e bife", mas não aproveita "200 g" (C41); treinos prontos precisam de ajuda para escolher lugar e nível (C42); app pouco visual e didático para idosos (C44, ao vivo pelo [teste por Wi-Fi](../../aprendizado/teste-ao-vivo-wifi.md), C40); hidratação planejada em [melhoria-hidratacao](../../planejamento/melhoria-hidratacao.md) (C43); mídia: [revisão de 23/11](../../conteudo/pesquisa-treinos/midia-orcamento-20261121.md#revisão-de-2311-decisão-para-comprar-até-3011), compra MoveKit até 30/11 (A17). Tema escuro ao instalar por cima: preferência salva no aparelho, não na conta.
- **0.5.6+36 publicada em 23/11** no [GitHub Release v0.5.6](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.6) (SHA `00b681ac0bed6dfd…`, 145.685.931 bytes, download público conferido): registrar por voz (reconhecimento de fala do celular + tradutor próprio para os 370 alimentos, 111/111 nas frases de teste) e "Treinos prontos" na aba Planos com as 122 sessões da pesquisa (`tools/gerar_treinos_app.py`). A 0.5.5 gravava `legalAppVersion` 0.5.4+34 nos aceites; corrigido na 0.5.6.
- **0.5.5+35 publicada em 23/11** no [GitHub Release v0.5.5](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.5) (SHA `b9539ec889e78d90…`, 145.374.442 bytes, download público conferido): botão "Reconhecer por foto" na tela de consumo (modelo int8 4,4 MB pelo LiteRT do Google Play Services; números em [pesquisa de voz e foto](../../planejamento/pesquisa-registro-voz-e-foto.md)) e correção do cartão de totais. Voz ainda não implementada; biblioteca de treinos ainda fora do app. Falta o teste do autor no celular (instalar por cima).
- **Correção validada no aparelho, 0.5.4+34**, SHA `7d0ad4e3e8ea04c0…`: preparar tooling com `--release --config-only` (com pub), medir as fontes após a geração e só então compilar; exigir a definição do registrador no DEX antes de emitir recibo. Cancelamento do Google agora oferece mensagem neutra e nova tentativa, sem exibir descrição privada do provedor. APK assinado e verificado; o autor havia desinstalado a 0.5.3 por iniciativa própria e a 0.5.4 foi instalada via ADB/Wi-Fi. **Autor confirmou: abriu o Google e conseguiu entrar.** Em atualizações futuras basta instalar por cima, sem desinstalar.
- **Segunda falha reproduzida no emulador Android 15**: `quick_check` de FTS4 em conexão somente leitura devolvia `attempt to write a readonly database`. Validar uma cópia temporária com conexão gravável evita isso e a alteração de metadados de locale que o Android faz ao abrir um banco gravável. O original permanece assinado, com hash conferido antes/depois; leitores permanecem somente leitura. O teste nativo focado passou (busca TACO/arroz, detalhes, SHA preservado, recusa de escrita e remoção da cópia temporária).
- O botão Brasil prepara novamente o catálogo embutido em vez de baixar: `catalog-packs-v1` ainda não existe no GitHub. Importação assinada mantida; pacotes regionais continuam adiados.
- Validação atual: **387 testes Flutter**, 22 dirigidos incluídos; análise **0 problemas**; **10 testes Python de release**; gitleaks de `827f737..8e4f9bb` e alterações de código atuais sem achados. Teste nativo focado passou. Teste nativo amplo avançou por catálogo, fila cifrada, reabertura e isolamento, mas falhou na leitura da imagem EAN sintética; não declarar scanner validado.
- [Recibo da correção](android-release-fix-20261119.json). **0.5.4 publicada** no [release v0.5.4](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.4), após autorização do autor para commit/push/publicação. Implementação `83f2225` enviada a `main`. Link fixo/QR confirmado por download completo: **139.268.925 bytes**, SHA `7d0ad4e3e8ea04c0781d61cd042558b4788b544119604b6e3cec42533daeb26a`. Emulador isolado e captura de logs encerrados; AVD de benchmark e arquivos da apresentação preservados.
- CI de documentação: os testes/vet Go passaram, mas o build padrão colidia com a nova pasta `services/api/api`. O workflow agora escreve o binário em `$RUNNER_TEMP/trainforge-api`; o build com saída explícita foi validado localmente, sem alteração da API ou do APK.

APK **0.5.2+32** publicado no [GitHub Release v0.5.2](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.2) como `TrainForge.apk` (SHA `88f6825c51ccad9a…`, download conferido). A 0.5.1 mostrava os termos antes da entrada e ficava em tela vazia no celular do autor ao aceitar; a 0.5.2 pede termos só após login Google, por conta, com memória e servidor como garantia. Link fixo e QR code em [distribuição](../../distribuicao/README.md); novas versões com `tools/publicar_release_android.py --confirm-publish`. Próximas tarefas registradas: [pacotes regionais](../../planejamento/melhoria-pacotes-regionais.md) e [desvincular o Bootcamp](../../planejamento/melhoria-identidade-google.md); em 20/11 o autor acrescentou [pesquisa de registro por voz e foto](../../planejamento/pesquisa-registro-voz-e-foto.md) e [APK simples e didático](../../planejamento/melhoria-apk-simplificado.md) (planos, nada executado), e o [plano do incremento de lançamento](../../planejamento/plano-incremento-lancamento.md) com [checklist](../../planejamento/checklist-incremento-lancamento.md); C1 (auditoria Play: SDK 36 e 16 KB OK, `com.example` e falta de AAB pendentes) concluído. Em 21/11: anúncios em segundo plano (autor decide onde/quanto/frequência pelas propostas do plano); repositório público será `trainforge-app`; [pesquisa de treinos etapa 1](../../conteudo/pesquisa-treinos/README.md) iniciada (buscas registradas, 23 candidatos). Regra absoluta do autor para treinos: sem IA, autor profissional identificado, benefício declarado, fonte e autor registrados; o autor não revisa. [Biblioteca de treinos](../../conteudo/pesquisa-treinos/README.md) com 149 exercícios e 42 treinos de 17 fontes: casa, praça, academia e pausa, níveis N1–N4 com ≥2 opções e regras de 1 a 7 dias; PDFs em `.local/pesquisa-corpos/2026-11-21-treinos/`; ainda não integrada ao app. [Debate Claude × Codex](../../conteudo/pesquisa-treinos/debate-claude-codex-20261121.md): "não pronto"; só Workout to Go é autônomo, 29 treinos exigem profissional, NHS traduzido fora por crédito; MoveKit cobre bem só academia. Autor decidiu (A16): modo único, composição coerente permitida e frequência livre de 1 a 7 dias; minuta dos Termos v1.1 pronta (C27). Mídia: [análise](../../conteudo/pesquisa-treinos/midia-orcamento-20261121.md) Home MoveKit + GIFs GymVisual dentro de R$ 720, pendente de testar amostras. Sessões (21/11): meta do autor de 108 (9 por lugar × nível); inventário com 117 sessões, praça só com aparelhos (6 por nível) e casa só com material doméstico; o Codex julgou "insuficiente" até extrair as sessões (C30). Extração: rodada 5 do Codex "insuficiente"; rodada 6 (21/11) "suficiente com ajustes pontuais" após combinação de modalidades por fontes profissionais (MS 2021, NIA, OMS, Cochrane) e 16 sessões novas: Rodada 7 (dose de máquinas NSCA 2019, opção sem peso, modalidades complementares): 120 prontas de 162, meta 9 nas 12 células; variedade restante em C36; C35 implementado (campo opcional `weeklyMix` na API, migração 00018, Flutter; Figma pendente por limite do MCP, script em `docs/design/`). Rodada final de conteúdo: Pilates de solo e relaxamento progressivo prontos; yoga na cadeira candidata. Ajustes C37: tema claro padrão, barra do Android na abertura e arrastar no menu. Migração 00018 só roda no Neon/local por decisão do autor; SQL descartável roda no CI. Tela de consentimento Google publicada **Em produção** em 19/11 pelo autor (nome TrainForge, links de Termos/Privacidade no GitHub, domínio `github.com` autorizado): qualquer conta Google entra, só escopos básicos, sem verificação.

## Licença, termos e aceite registrado (pendência 6)

- [LICENSE](../../../LICENSE) proprietária com exceção de terceiros; [avisos de terceiros](../../../THIRD_PARTY_NOTICES.md); [Termos de Uso](../../../assets/legal/termos-de-uso.md) e [Política de Privacidade](../../../assets/legal/politica-de-privacidade.md) v1.0 (titular Richard Castro Gois, contato público aprovado pelo autor). Não houve revisão jurídica; recomendada antes de lançamento comercial.
- App 0.5.1+31: `lib/features/legal/` — aceite obrigatório no primeiro uso (também visitante), consentimento separado de dados de saúde (LGPD art. 11) após login, nova versão pede novo aceite, tela Configurações → Termos e privacidade. Entrada em cascata/saída suave (`StaggeredEntrance`), respeitando reduzir movimento. Aceite guarda versão, SHA-256 do texto empacotado, data, app e idioma; fila por conta envia ao servidor e repete se falhar. Sem consentimento de saúde a sincronização alimentar fica pausada (`syncAllowed`).
- API: migration 17 `legal_consents` (append-only, cascade com a conta), `GET/POST /api/v1/me/legal-consents` (`internal/legal`), grants em `db_permissions.py`, CI conta 39 tabelas. Aplicada no Neon.
- Telas renderizadas em `docs/design/termos/`. **Figma não atualizado**: limite de chamadas MCP do plano Starter.

## APK release (pendência 1, concluída)

`build/app/outputs/flutter-apk/app-release.apk`: **0.5.0+30**, 135.738.243 bytes (129,5 MB, 3 ABIs), SHA `7f73e507ace7…` (com a tela de pacotes final), certificado de release `BF:A9:1D…` (o mesmo registrado no Google), `allowBackup=false`, sem debuggable/cleartext, catálogo Brasil verificado dentro do APK. Recibo: `.local/android-release/artifact.json`. Não instalado nem publicado.

- JDK: **Temurin 21.0.13 LTS** (Gradle 8.14 não roda em Java 25). Exportar `JAVA_HOME="C:\Program Files\Eclipse Adoptium\jdk-21.0.13.9-hotspot"` em shells abertos antes da instalação.
- Correções: `GeneratedPluginRegistrant.java` (gerado, ignorado) estava com o plugin de teste do build debug; agora o próprio `preparar_release_android.py` o apaga antes de compilar, e o Flutter gera a versão release. `tools/preparar_release_android.py` resolve os recursos XML encurtados no release (`res/xml/backup_rules.xml` → `res/Qq.xml`) pela tabela do `aapt2`.
- Validação: `flutter analyze` 0 problemas e **374 testes Flutter** (inclui `test/catalog_tools_page_test.dart`); `go test ./...` completo; gitleaks sem achados nos commits.
- Comando: `python tools/preparar_release_android.py --config .local/android-release/release-config.json --certificate-sha256 BFA91D8792CE53124A777B15BF4650C40AB72592366362B6A5581F211C208878`.

## Preservação e limites

`.local` contém bancos, chaves (catálogo, assinatura Android), `neon.env` e backups: nunca publicar nem imprimir. Preservar dados reais locais (consumo, refeição 20 g de teste, configuração 047). Postgres local tem o catálogo global ativo (6.702.350, [recibo](food-catalog-local-import.json)); não confundir com o Neon, que tem só o pacote Brasil. Treino continua com 73 metadados de consulta e zero programa/instrução/dose/mídia liberados. Mídias MoveKit aguardam compra (plano do Codex em `docs/conteudo/`, ainda não versionado). iOS não validado nativamente.

[Registro por etapa](food-offline-progress.json) · [Escopo](escopo.md) · [Implementação](implementacao.md) · [Validação/entrega](validacao-e-entrega.md) · [Operação local](../../aprendizado/operacao-local.md) · [Histórico](../../historico/README.md)
