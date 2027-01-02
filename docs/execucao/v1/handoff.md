# Handoff vigente — TrainForge

Atualizado em **02/01/2027 (BRT)**. Checkout `C:/dev/TrainForge/trainforge`, branch `main`.

## Onde estamos

| Parte | Situação |
|---|---|
| App publicado | **0.5.31+61** (02/01/2027): tudo da 0.5.30 e mais modo escuro Preto e menta, Cozinhas do mundo com selos, armazenamento seguro 10.3.4 e a pausa por consentimento. **Pendente da validação do autor** |
| App no código | Igual à 0.5.31 |
| API | Vercel, publica sozinha a cada push em `main`. No ar com as correções de 29/12. Desde 02/01/2027 o servidor exige o consentimento de saúde para gravar refeição e treino |
| Banco | Neon, **19 migrações** (18 e 19 aplicadas em 30/12, com cópia antes: ramo `copia-antes-m18-m19-20261230`) |
| Figma | [Arquivo](https://www.figma.com/design/bX6YjBBLIJgoo2MtiFLntl) com as telas de 30/12 e os esboços marcados com a escolha; as anteriores ficam na página de arquivo |

**Próximo passo:** o autor instala a 0.5.31 pelo link fixo, por cima da versão que tiver, e valida V1 a V31 (P77). O assunto seguinte é só o vídeo dos exercícios (P5).

## O que falta fazer

**Depende só do autor**

| Assunto | O que decidir | P |
|---|---|---|
| Cópia do banco | Apagar o ramo `copia-antes-m18-m19-20261230` do Neon depois de validar | P73 |
| Validação no celular | Instalar a 0.5.31 pelo link e conferir V1 a V31, abaixo | P77 |
| Publicação | Nome do pacote, idade mínima, conta da Play, licença das 31 fotos | P20, P66 |
| Privacidade | Advogado, prazos e ok da Política 1.1; aprovar o roteiro de incidente | P67, P74 |
| Operação | Onde guardar o backup; firewall da Vercel e monitor externo | P68, P69 |
| Regras do app | IMC sem idade informada; faixa da panturrilha | P72, P22 |
| Imagens | Foto do Gatorade; apagar ou manter as 410 telas antigas do Figma | P61, P11 |
| Lembretes e widget | Aprovar a recomendação | P8, P9 |
| Vídeo dos exercícios | Criar a conta gratuita do Higgsfield e fazer o teste; depois escolher entre ele e o 3D próprio | P5, P75 |
| Pacotes por região para quem usa em inglês ou espanhol | O cartão "Pacote de alimentos" ainda promete Europa, EUA etc. "em breve". Tirar ou trocar pelas cozinhas? | P78 |

**Trabalho a fazer depois das decisões**

| O quê | P |
|---|---|
| GIF ou vídeo em cada exercício: o lugar já existe (tocar no nome abre o detalhe) | P5, P75 |
| Treinos feitos também na conta (hoje só no celular) | P76 |
| Lembretes locais e widget de atalhos | P8, P9 |
| Página de exclusão, política pública, AAB e troca do pacote | P20, P66 |
| Treinos com programa e vídeos (dependem de conteúdo e compra) | P4, P5, P59 |
| iOS | P26 |

## O que falta validar no celular

**Pendência P77, aberta em 02/01/2027.** Está tudo feito e publicado: V1 a V25 desde a 0.5.30, V26 a V31 desde a 0.5.31. O autor ainda não validou nada desta lista no aparelho. Quando ele confirmar um item, trocar "Pendente" por "Validado" com a data; se houver problema, abrir uma pendência nova com o que ele viu.

| # | O quê | Como conferir | Origem | Situação |
|---|---|---|---|---|
| V1 | Atualização por cima | Instalar sobre a 0.5.29 sem perder diário, peso e login; ver o espaço que o app ocupa | 29/12 | Pendente |
| V2 | Login que se perdia | Entrar, usar por 20 minutos, fechar e reabrir; repetir com a internet ruim | P63, 29/12 | Pendente |
| V3 | Login real com Google | Sair e entrar de novo | P25 | Pendente |
| V4 | Sincronização | Registrar, apagar e ver que não surge conflito; registrar sem internet e reconectar | 29/12 | Pendente |
| V5 | Registrar refeição | Alimentação → Buscar, Falar ou Foto: escolher a refeição e montar o prato; "+" → Refeição faz o mesmo | P3, P41, 30/12 | Pendente |
| V6 | Gramas | Tocar na quantidade, digitar outra e ver as kcal mudarem; − e + | P62, 30/12 | Pendente |
| V7 | Repetir | Na segunda vez, "Comece por algo pronto" traz o que você costuma comer | P62, 30/12 | Pendente |
| V8 | Trocar | Trocar um alimento mantém a quantidade; Confirmar | P62, 30/12 | Pendente |
| V9 | Treino | Marcar exercícios, "Fiz este treino", conferir na Evolução e no Histórico; apagar e desfazer | P6, 30/12 | Pendente |
| V10 | Meus dados | Perfil → Meus dados: ligar e desligar dados de saúde; Apagar minha conta (com conta de teste) | P58, 30/12 | Pendente |
| V11 | Setas no gráfico | Histórico → Água e Energia: ‹ e › mudam o dia | P23, 30/12 | Pendente |
| V12 | Horário da refeição | Mudar o horário do prato e conferir no dia certo | 29/12 | Pendente |
| V13 | Baixar meus dados | Perfil → Meus dados → Baixar meus dados; abrir o arquivo | 29/12 | Pendente |
| V14 | Excluir conta | Com uma conta de teste: nada pode sobrar ao entrar de novo | 29/12 | Pendente |
| V15 | Consentimento | Retirar a autorização de saúde; refeição e treino ficam só no celular | 29/12 | Pendente |
| V16 | Jejum e idade | Ramadã sem horário pronto; Quaresma sem jejum de horas; 19 anos incompletos sem conta de energia | 29/12 | Pendente |
| V17 | Tela Hoje | Kcal sem casas decimais | 29/12 | Pendente |
| V18 | Leitor de tela | TalkBack: registrar água, refeição e peso | 29/12 | Pendente |
| V19 | Cultura, religião e origem | Alimentação → jeito de comer e trocas | P1 | Pendente |
| V20 | Exemplos de corpo | Sobre você → Quem aparece nos exemplos | P27 | Pendente |
| V21 | Tour e "Conheça o app" | Menu da foto → Ver o tour; entrada → Conheça o app sem criar conta | P7, P57 | Pendente |
| V22 | Texto do IMC, esqueleto e carregamento lento | Corpo; abrir as telas com internet ruim | P24, P36, P64 | Pendente |
| V23 | Abertura animada | Fechar e abrir com a conta conectada | P60 | Pendente |
| V24 | Energia do dia, jejum e plano na tela | Alimentação → Refeições de hoje | C9, C11 | Pendente |
| V25 | Textos explicativos | Ler as dicas, avisos e fontes nas telas de jejum, água e energia: frases claras e sem corte | P28, P29 | Pendente |
| V26 | Modo escuro Preto e menta | Foto → Aparência → Escuro; passar por Hoje, Treino, Alimentação, Evolução, Corpo, Sobre você e pela entrada: nada ilegível nem claro demais | P10, 02/01 | Pendente |
| V27 | Cozinhas do mundo | Buscar alimento → Cozinhas do mundo: baixar, cancelar no meio, baixar de novo, tirar | P25, 02/01 | Pendente |
| V28 | Alimento de uma cozinha no prato | Buscar "hummus", registrar, ver as kcal, sincronizar; tirar a cozinha e ver que a refeição continua | P25, 02/01 | Pendente |
| V29 | Selo na embalagem | Buscar alimento → Vegano, Sem glúten, Halal, Kosher; ler o aviso | P25, 02/01 | Pendente |
| V30 | Armazenamento seguro | Instalar por cima e **não** desinstalar: continuar conectado, com diário, peso, foto e aceites; fechar e abrir duas vezes | P70, 02/01 | Pendente |
| V31 | Consentimento no servidor | Meus dados → desligar dados de saúde; registrar e apagar uma refeição: o app diz que a sincronização está pausada, e só a exclusão vai para a conta. Ligar de novo: o resto sincroniza | P71, 02/01 | Pendente |

## Rodada de 02/01/2027

Escolhas do autor: modo escuro C (Preto e menta), pacotes C (por cozinha, com selos como filtro), ok para P70 e P71. Publicado em 02/01/2027 na 0.5.31, **pendente da validação do autor** (V26 a V31).

| Área | O que mudou |
|---|---|
| Modo escuro | Paleta nova em `trainforge_colors.dart`, cores próprias para água e exclusão, cartões claros viram tons fundos da mesma cor. Entrada e perguntas também seguem o tema. O claro não mudou |
| Cozinhas do mundo | Cinco coleções de 10 mil produtos (Árabe, Japonesa, Italiana, Portuguesa, Americana), 5 a 7 MB para baixar e cerca de 14 MB no celular. Somam-se ao Brasil na busca e no código de barras; não o substituem. `tools/food_collections.py` gera e assina |
| Alimento de cozinha | O servidor só conhece o Brasil: ao registrar, o app cria uma cópia pessoal com a mesma composição, uma por alimento. Tirar a cozinha não muda as refeições |
| Selos | Halal, kosher, vegano e sem glúten na busca, com aviso para ler a embalagem. No Brasil há poucos: 37 halal, 64 kosher, 699 veganos, 1.712 sem glúten |
| Armazenamento seguro | `flutter_secure_storage` 10.0.0 → 10.3.4. Código nativo lido: nada muda de formato nas opções que o app usa |
| Consentimento | O servidor recusa refeição, treino e configuração sem autorização de saúde (403), dentro da mesma transação da gravação. Ler, exportar e apagar continuam livres. O app guarda tudo no celular e diz que pausou. Hoje há 7 contas: 6 autorizaram e 1 não respondeu. Versões antigas mostram falha de sincronização e guardam os registros |

Validação: **652 testes do app**, análise sem avisos, testes Go, todas as suítes SQL em PostgreSQL 17 descartável e testes Python. Contraste das duas paletas medido por teste. Com as cinco cozinhas, a busca levou até 0,2 s no computador. O Codex criticou o plano (8 pontos, todos aceitos) e o código (4 pontos médios, todos corrigidos, sem nova leitura dele). **Não feito**: teste no celular, inclusive a busca com o índice do Android nas cozinhas.

Limites: os nomes das cozinhas estão no idioma da embalagem ("hummus" acha, "grão-de-bico" nem sempre). Os pacotes estão no GitHub Release [catalog-packs-v1](https://github.com/richardcastrogois/TrainForge/releases/tag/catalog-packs-v1); as cópias de origem, em `.local/food-catalog/collections`.

## Rodada de 30/12

Escolhas do autor nos esboços: refeição A; plano A com o "repetir" da C e gramas editáveis; treino A com a lista de feito; privacidade A; sim para os dois ajustes.

| Área | O que mudou |
|---|---|
| Refeição | Um caminho só: escolher a refeição e montar o prato. Buscar, Falar, Foto e Código caem nele. "Monte o prato" e o plano viraram a mesma tela (`meal_draft_page.dart`) |
| Quantidade | Tocar nas gramas abre a folha com kcal na hora, medidas da fonte e "Pesei na balança". Sem quantidade conhecida, fica "quanto?" e fora da soma |
| Repetir | Até 3 refeições do mesmo tipo dos últimos 60 dias, das mais repetidas para as mais recentes, com as quantidades da última vez |
| Treino | Lista com "feito", "Fiz este treino" (quando, quanto tempo, esforço). Fica cifrado só no celular, entra na cópia e na exclusão. Conta na Evolução e no Histórico |
| Meus dados | Uma página: baixar, dados de saúde, termos, cópia da conta e apagar. Apagar mostra o que some, oferece a cópia e confirma com Google |
| Evolução | Três treinos recentes e "Ver todos"; setas no gráfico de água e energia |
| Banco | Migrações 18 e 19 em produção; contagens iguais antes e depois |

Validação: análise sem avisos; **633 testes do app**, um deles do caminho inteiro com o banco local (escolher, pesar, salvar, repetir); 226 testes Python; empacotamento dos recursos. Com 5.000 registros no diário, abrir o prato bloqueou a tela por no máximo 5 ms no computador. APK 0.5.30 gerado e publicado depois. **Não feito**: teste no celular; Go e SQL não mudaram e não foram repetidos. O Codex aprovou com ajustes: seis corrigidos, o nome da contagem acertado e um recusado (a limpeza já usa a conta que o servidor confirmou), sem nova leitura dele.

## Rodada de 29/12

Pedido do autor: fazer de uma vez os 14 itens que não dependiam dele, com análises independentes e o Codex. Commits: `aadfc56` (API), `bbafdc9` (app), `a3bd155` (Figma) e o de documentação que traz este texto. O push publica a API; **o app só muda com a próxima versão do APK**.

| Área | O que mudou |
|---|---|
| Sincronização | Exclusão confirmada não vira conflito; item recusado não trava os outros e pode ser tentado de novo ou ficar só no celular; foto de rótulo recusada aparece |
| Sessão | Resposta perdida na renovação não encerra a sessão; rede lenta abre o perfil guardado; fim de sessão é avisado |
| Dados pessoais | A exclusão apaga tudo do aparelho e é retomada se interrompida; "Baixar meus dados" gera um arquivo; catálogo antigo (cerca de 100 MB) é removido |
| Consentimento | Vale também para treino; decisão não se perde nem vai com outra conta; na dúvida, vale a revogação |
| Saúde | Conta de energia e faixa do IMC só para 19 anos completos; textos do jejum, do PAT e da água corrigidos; Hoje mostra kcal sem casas decimais |
| Refeição | O prato salva o título, o dia certo e o mesmo horário para todos os itens |
| Acessibilidade | Botões acionáveis pelo leitor de tela, contraste, gráfico navegável, erros anunciados |
| API | Go 1.27.5 e `x/net` 0.64.0 (sem falhas conhecidas), cota de contribuições (migração 19), limpeza no banco de produção, região fixa em São Paulo |

Validação: análise sem avisos; **620 testes do app**; testes Go; todas as suítes SQL em PostgreSQL 17 descartável; 226 testes Python. **Não feito**: APK novo e teste no celular. O último parecer do Codex pedia ajustes; foram feitos e testados, sem nova leitura dele.

## Todas as pendências (P1 a P78)

Toda pendência pedida pelo autor entra aqui na hora em que é pedida; ao fechar, muda o estado. Ordem não é prioridade.

| # | Pendência | Observação |
|---|---|---|
| P1 | Alimentos sugeridos conforme cultura, religião e origem (a inclusão muda o que aparece da base) | **Pronto (04/12). Aguardando lapidação e validação do autor no celular (0.5.28).** Pesquisa: [pesquisa-inclusao-cultural-alimentacao.md](../../conteudo/pesquisa-inclusao-cultural-alimentacao.md); esboços aprovados em [Inclusão: exemplos visuais](https://claude.ai/artifact/BGidafFPPtffUrugjy4X8s). No app: novas práticas (sem carne bovina, sangue, álcool, cafeína, café ou chá) e "Alimentos que eu evito" (qualquer item, sem motivo) em `eating_style.dart`/`eating_style_cards.dart`; etiquetas por palavra-chave nos 597 itens da TACO, pratos mistos ficam "sem informação" para vegetariano/vegano; "Comidas de casa" por região do Brasil (`regional_foods.dart`, só pt-BR) primeiro nas trocas, com selo "De casa"; "Cadastrar meu prato" com foto que fica só no celular (`own_food_photos.dart`). Fora do pt-BR (inclusive pt-PT), "Comidas da sua região" (`FoodPackCard`, em Sobre você e nos ajustes de Refeições): a pessoa escolhe o pacote (Europa, EUA, América Latina, Ásia e Oceania, África e Oriente Médio), salvo em `foodPack`; o texto diz que o pacote está em preparo e que aparecerá em Alimentação → Catálogo offline, e indica cadastrar o prato com foto. Lista regional com 71 itens, todos conferidos contra os 597 da TACO embutida, publicada para revisão em [pesquisa-inclusao-cultural-alimentacao.md](../../conteudo/pesquisa-inclusao-cultural-alimentacao.md#lista-de-comidas-de-casa-para-revisão-0412). Testes: `test/inclusion_food_test.dart`, `test/food_pack_card_test.dart`. Falta só: lapidação do autor (incluindo a lista regional) e validação no celular. O download real depende de publicar os pacotes (fora deste item) |
| P2 | Atalhos do botão "+" ainda não levam a nada | **Fechado** em C5 |
| P3 | Unificar o registro de refeição: hoje há três caminhos ("Como quer registrar?", anel → Refeições de hoje → plano, atalho do "+"); o plano por etapas não tem voz nem foto | **Escolhida e feita (30/12)**, falta validar no celular (0.5.30): tela "O que você vai registrar?" e um prato só. |
| P4 | Treinos de fato (programas) | Bloqueado por conteúdo revisado (V1-015/016). O vídeo (P5, P59, P75) não libera o programa: falta um profissional definir a sequência e a dose |
| P5 | Vídeos dos exercícios | **Próximo assunto.** Autor quer testar o Higgsfield no plano grátis. Conferido em 02/01 na página oficial: o grátis não tem crédito mensal; fontes de terceiros falam em 10 créditos únicos (1 ou 2 clipes curtos, com marca-d'água). O controle de movimento só existe nos planos pagos. Imagens e texto do teste em `.local/teste-higgsfield`. Alternativa pronta: [piloto 3D próprio](https://claude.ai/artifact/2S7xArh3dmypjwfSVv6uBV) |
| P6 | UX da tela de treino | **Escolhida e feita (30/12)**, falta validar no celular (0.5.30): "Fiz este treino" e lista com feito. GIF: P75. |
| P7 | Tour guiado do app na primeira abertura | **Implementado (02/12), opção holofote**: `lib/shared/widgets/spotlight_tour.dart`; 6 passos (dia, +, Alimentação, Treino, Evolução, perfil), uma vez por conta, "Ver o tour do app" no menu da foto. Textos a ajustar com o autor no celular. **Aguardando validação do autor no celular.** |
| P8 | Notificações reais do sistema (push), alegres, animadas e leves, inclusive durante o treino | **Pesquisado (29/12)**: lembrete local, sem servidor; push não agora. [operacao-custos-e-avisos.md](../../planejamento/operacao-custos-e-avisos.md). Falta o autor aprovar. |
| P9 | Widgets do app na tela inicial do Android | **Pesquisado (29/12)**: widget só de atalhos, sem números. [operacao-custos-e-avisos.md](../../planejamento/operacao-custos-e-avisos.md). Falta o autor aprovar. |
| P10 | Modo escuro em todas as telas | **Feita e publicada na 0.5.31 (Preto e menta). Pendente da validação do autor** (V26) |
| P11 | Atualizar o Figma com base no app atual | **Feito (29/12)**: 19 telas atuais em camadas editáveis, esboços e cores do tema. As 410 telas antigas foram para a página de arquivo, com os mesmos links; apagá-las depende do ok do autor. Refazer: [docs/design](../../design/README.md). |
| P12 | Documentação, diagramas e graphify revisados como um todo | **Feito (29/12)** junto com esta rodada. |
| P13 | Instalar a skill "Untangle Codebase" (Maze) e procurar funções duplicadas e arquivos sem uso | **Feito (29/12)**: saíram classes, funções, 39 textos, 70 chaves de tradução e 11 ícones sem uso. A skill da Maze não foi instalada: a busca foi feita com as ferramentas do projeto. |
| P14 | MiroFish (666ghj, GitHub): simular público para avaliar o app | **Fechado (29/12)**: não usar; simula reação a texto, não testa o app. [operacao-custos-e-avisos.md](../../planejamento/operacao-custos-e-avisos.md). |
| P15 | Revisar os 40 requisitos de conformidade (autenticação, criptografia, LGPD, consentimento, cookies, termos, preços, reembolso, logs, backups, incidentes, testes de segurança, CDC, Marco Civil etc.) | **Feito (29/12)** com a P37: [auditoria-seguranca-conformidade.md](../../planejamento/auditoria-seguranca-conformidade.md). |
| P16 | Pesquisar se Redis vale a pena | **Fechado (29/12)**: não vale agora; o documento diz quando rever. [operacao-custos-e-avisos.md](../../planejamento/operacao-custos-e-avisos.md). |
| P17 | Revisão geral de segurança | **Feito (29/12)** com a P37: [auditoria-seguranca-conformidade.md](../../planejamento/auditoria-seguranca-conformidade.md). |
| P18 | Avaliar se webhooks são necessários | **Fechado (29/12)**: não são necessários até haver cobrança. [operacao-custos-e-avisos.md](../../planejamento/operacao-custos-e-avisos.md). |
| P19 | Pesquisar hospedagem gratuita e segura (onde e qual) | **Fechado (29/12)**: manter Vercel + Neon gratuitos; o banco esgota perto de 65 pessoas por dia (estimativa). [operacao-custos-e-avisos.md](../../planejamento/operacao-custos-e-avisos.md). |
| P20 | Regras da Play Store: pesquisar e implementar | **Pesquisado (29/12)**: [publicacao-play-store.md](../../planejamento/publicacao-play-store.md). O primeiro passo é do autor: nome do pacote. |
| P21 | Claude e Codex revisando juntos: vulnerabilidades, UX, clean code, segurança e revisão geral | **Feito (29/12)**: dez análises independentes e três etapas com o Codex (plano, código e correções). O último parecer ainda pedia ajustes; foram feitos e testados, sem nova leitura dele. |
| P22 | Faixa da panturrilha: os cortes vêm de consensos de sarcopenia (AWGS 2019, EWGSOP2), definidos e validados em pessoas idosas; exigiria perguntar a idade | Decisão do autor |
| P23 | Evolução com treinos registrados: a lista de sessões pode fazer a tela rolar | **Escolhida e feita (30/12)**, falta validar no celular (0.5.30): 3 treinos recentes, "Ver todos" e setas no gráfico. |
| P24 | Texto do IMC mais curto, com "Saiba mais" | **Feito (02/12)**: uma linha ("Uma triagem, não um diagnóstico.") + "Saiba mais" abre folha com 💡/⚠️/📚; o aviso sem cintura ficou em uma linha. pt/en/es. **Aguardando validação do autor no celular.** |
| P25 | Login Google real a confirmar no celular; pacotes de alimentos | Login: V3. **Pacotes por cozinha, com selos como filtro, feitos e publicados na 0.5.31. Pendente da validação do autor** (V27 a V29). Os pacotes regionais do [plano antigo](../../planejamento/melhoria-pacotes-regionais.md) foram trocados por estes |
| P26 | iOS e lojas (EP11) | Backlog |
| P27 | Exemplos de corpo escolhidos pela pessoa | **Pronto (04/12). Aguardando lapidação e validação do autor no celular (0.5.28).** Esboço aprovado: [Inclusão: exemplos visuais](https://claude.ai/artifact/BGidafFPPtffUrugjy4X8s), tela 3. No app: 25 camadas SVG do Open Peeps (Pablo Stanley, CC0) em `assets/body_figure/`; `body_figure.dart` monta corpo (peito reto/com seios), cabelo (5), idade (3) e tom (10, escala Monk), todos independentes, pele tingida pelo tom, balanço suave que para com movimento reduzido e peças pré-carregadas. Seletor "Quem aparece nos exemplos" em Sobre você; as telas de medida desenham a pessoa escolhida com as linhas de fita (sem escolha, o corpo segue a tabela de referência). A escolha da tabela de referência continua com a silhueta simples. Perna protética (abaixo do joelho) como opção independente "Pernas": desenho próprio de cada corpo (`pose-prost.svg`, `pose2-prost.svg` e peles), a canela é recortada por `clipPath` (funciona sobre qualquer fundo) e, no corpo com seios, a linha da panturrilha passa para a outra perna. Teste: `test/body_figure_test.dart`. Falta só: lapidação do autor e validação no celular, inclusive a posição das linhas de fita em cada corpo |
| P29 | Aplicar o padrão de notas (💡 Dica, ⚠️ Atenção, 📚 Fonte) nos outros textos explicativos do app | **Feito (29/12)**: mais 11 textos no padrão de notas. |
| P30 | Medir o custo do vidro (Liquid Glass "premium") na barra e no topo em celulares mais fracos e, se pesar, usar uma qualidade menor | **Medido (05/12, Galaxy A34, build `TF_FRAME_LOG` com roteiro fixo de 12 trocas de aba e 4 rolagens)**: premium × standard: quadros acima de 16 ms nas abas 314 × 137; rolagem 24 × 9; desenho na rolagem (mediana/máx.) 12/18 ms × 7/13 ms. O autor achou o standard feio: **fica o premium**, com `GlassAdaptiveScope` em `app.dart` (começa no premium; com quadros lentos seguidos, ou celular quente, tira primeiro só o fosco e depois vai ao standard, nunca abaixo). No A34 continua premium (mesmos números). Celular mais fraco que o A34: não medido (não há aparelho) |
| P31 | Troca de abas: 1–2 quadros de 27–38 ms no desenho da aba que entra (fotos e vidro) | **Medido (05/12)**: 1–3 quadros por troca com construção de 18–27 ms ou desenho de 24–31 ms (mais na Alimentação); 55 ms na primeira visita. Não piorou; o vidro premium é parte do custo (ver P30) |
| P32 | Primeira abertura depois de instalar: aquecer os sombreadores do vidro durante a abertura | **Feito (05/12)**: `ShaderWarmup` também desenha o vidro premium, então a preparação (~2,4 s) acontece durante "Confirmando sua sessão"; a tela principal chegou em ~3,5–3,7 s após abrir, contra ~4,3 s antes (2 medições cada). A pausa em si não some (ver P47) |
| P33 | Jejum e jeito de comer no formato escolhido | **Fechado** em C9 (0.5.22) |
| P34 | Fotos de alimentos reais no plano e na troca | **Feito (0.5.24)**: 205 entradas, 2 MB, fotos 200 px do Wikimedia Commons (só domínio público, CC0 ou CC BY; cada uma revisada à mão), créditos em Fontes → Fotos dos alimentos, `tools/fotos_alimentos.py` instala e confere. 469 de 597 itens da TACO e 45 de 49 do plano têm foto; faltam leite, castanha-do-pará, cocada e jiló (sem foto livre adequada) |
| P35 | Estimativa de kcal por refeição | **Fechado** em C11 (0.5.23) |
| P36 | Skeleton (esqueleto de carregamento) nas telas que leem dados | **Feito (02/12)**: `lib/shared/widgets/skeleton.dart`; só aparece se a carga passar de 400 ms (rede boa não vê), pulsa leve e fica parado com movimento reduzido. Hoje, Alimentação (refeições, plano, troca, diário), Evolução, Atividade, catálogo e detalhes, Configuração de treino, textos legais e créditos. Ações (salvar, confirmar, Google) seguem com barra. Não medido no aparelho. **Aguardando validação do autor no celular.** |
| P37 | Auditoria de segurança e conformidade: conferir item por item (lista abaixo, prints do autor de 01/12) e registrar evidência, "não se aplica" com motivo ou correção | **Feito (29/12)**: 45 itens com evidência em [auditoria-seguranca-conformidade.md](../../planejamento/auditoria-seguranca-conformidade.md). O que sobra virou P66 a P74. |
| P38 | Ajuste rápido em popup | **Feito (0.5.24)**: ⚙️ ao lado do título abre folha de baixo (até 75% da tela, rola em celular pequeno, abre por cima da barra) em Refeições de hoje, Energia do dia, Corpo e Medidas |
| P39 | Energia do dia com o visual vivo do app | **Feito (0.5.24, opção B)**: tela com anel colorido das refeições, cartões por refeição e perguntas uma por vez (ano na roleta, atividade em cartões, divisão do dia). Divisões prontas e "Do meu jeito" (− / + de 5%) só na ⚙️; só o padrão segue o PAT, as outras são escolha da pessoa |
| P40 | Fotos dos alimentos: busca no Commons em 2 rodadas (TACO e fotos específicas), andamento em `.local/fotos-alimentos/andamento.md`; o celular ainda não tem fotos (0.5.23 não as inclui) | **Fechado (05/12)**: as fotos estão no app desde a 0.5.24–0.5.26, cada uma revisada ao entrar (P34, P44, P54, P61). O que resta está em P61 |
| P41 | Revisar a tela que abre ao tocar em "Registrar" alimento: registro por fala, por foto e a busca | **Escolhida e feita (30/12)**, falta validar no celular (0.5.30): junto com a P3; falar, foto, busca e código no próprio prato. |
| P42 | Alimentação: cartão do dia com anel colorido | **Feito (0.5.24, opção 1)**: anel com uma fatia por refeição (cor quando registrada), fundo padrão, sem os ícones; a energia mostra a meta do dia quando existe |
| P43 | Varredura de desempenho no celular da 0.5.24 (anel, fotos, ⚙️) | **Feita no aparelho (05/12)** com a 0.5.28: abertura, abas e rolagem (P30, P31, P47, P65). Nenhum bloqueio da linha da interface (`TF_BLOCK`) |
| P44 | Fotos: 5ª busca no Commons para os 86 alimentos (119 itens da TACO) ainda sem foto: peixes e frutas regionais, pratos típicos, leite, chocolate, couve, couve-flor, amendoim, castanha-do-pará, noz, soja, paçoca | **Feito (0.5.25)**: 22 fotos novas; com P54, 537 de 597 itens da TACO têm foto (90%) |
| P45 | Próxima ordem do autor (02/12): finalizar as telas Alimentação e Energia do dia (testar a 0.5.24 no celular), depois Treino e a questão dos vídeos | Registrado |
| P46 | Cadastro (altura e peso): os botões − e + mexem quando o número muda de largura (1 ocupa menos que 8); fixar a largura do número (algarismos de mesma largura) | **Feito (0.5.25)**: número com largura fixa e algarismos de mesma largura; − e + não mexem |
| P47 | Primeiro acesso: tela branca por alguns segundos entre o fim das perguntas e a tela inicial. Investigar se é carregamento (então skeleton) ou peso/bug, e remover | **Causa achada (05/12)**: é o sombreador do vidro premium. Instalar ou atualizar apaga o cache do Android e o Impeller (Vulkan) prepara de novo esse sombreador: um quadro de 2,3–2,5 s, só no desenho (a linha da interface não trava). Com o vidro standard a pausa some (2 medições), mas o autor mantém o premium; abrir de novo sem atualizar não tem pausa. Mitigação em P32. Antes, **mitigado (0.5.26), medido**: o primeiro quadro da tela principal após instalar/atualizar ainda leva ~2,2 s (uma vez por instalação). O branco vinha do fade de entrada (1º quadro com opacidade 0): o fade saiu, então a tela anterior fica até o conteúdo aparecer. O aquecimento de efeitos (abertura e perguntas) não removeu o quadro lento; próximo passo, se ainda incomodar: descobrir o que o quadro carrega (imagens grandes do topo) |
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
| P58 | Privacidade e Conta: deixar mais intuitivo e organizado | **Escolhida e feita (30/12)**, falta validar no celular (0.5.30): central "Meus dados". |
| P59 | Vídeos dos exercícios que faltarem no pacote, de graça e no mesmo visual | **Pesquisa feita (02/12)**: [pesquisa-videos-exercicios-gratuitos.md](../../conteudo/pesquisa-videos-exercicios-gratuitos.md). Não há MCP gratuito que gere no mesmo visual; a licença MoveKit proíbe IA sobre os assets. Caminho: Blender + mcp-for-blender (MIT) + MakeHuman (CC0) + Mixamo/FreeMoCap, com ficha de estilo medida no pacote. Aguarda compra do pacote e autorizações |
| P60 | Abertura A+D com saída 1 | **Implementado, falta ver no aparelho** (`app_opening.dart`): 2 s de abertura com o TF pulsando e os ícones, o verde clareia e o TF voa até o logo do topo, esqueleto até a tela de baixo estar desenhada, e cada bloco some em sequência revelando o componente. Letra Outfit ainda não baixada (cai na Inter até lá). Celular estava sem login em 03/12, então a abertura não foi vista |
| P61 | Fotos: rodadas até cobrir todos os itens da TACO | 9 rodadas feitas (02/12): 595 de 597 itens com foto (291 arquivos), contando equivalentes (sarapatel, dobradinha, virado, maria mole, cuxá, arroz carreteiro, barreado). Sem foto: fermento biológico (sem foto livre do tablete) e o item "L" (erro da base). Isotônico mostra garrafa Gatorade (CC BY 4.0): trocar se a marca incomodar. Detalhes em `.local/fotos-alimentos/andamento.md`. **Falta só a decisão do autor sobre a foto do Gatorade** (05/12) |
| P62 | Plano de refeição e troca **iguais ao app de referência** (C10): porção em g e kcal por alimento, total estimado da refeição, "Trocar" com contorno, tela "Escolha um alimento" com busca, lista com foto e "+", e Confirmar | **Escolhida e feita (30/12)**, falta validar no celular (0.5.30): foto, porção, kcal, total, Trocar com contorno, gramas editáveis e "Comece por algo pronto". Referência: C10. |
| P64 | Modo de teste com carregamento lento para conferir skeleton e transição | **Feito (02/12)**: build com `--dart-define=TF_SLOW_LOAD_MS=5000` atrasa leituras da API (GET) e das bases locais; conteúdo que substitui o skeleton entra com fade suave (`SkeletonFadeIn`). Desligado em build normal. **Aguardando validação do autor no celular.** |
| P63 | Sessão não sobreviveu ao reinício do app (03/12): depois de fechar e reabrir (force-stop), o app voltou para a entrada sem login. Investigar com o autor logado: entrar, reabrir e ler o registro | **Corrigida a causa mais provável (29/12), não provada**: [auditoria-seguranca-conformidade.md](../../planejamento/auditoria-seguranca-conformidade.md). O app agora avisa quando a sessão termina e registra o motivo. Perguntas ao autor: apareceu mensagem? quanto tempo depois do login? qual build? |
| P65 | A tela principal era criada duas vezes ao abrir: ~4 s depois, no fim da abertura (P60), as abas, o estado e os dados do dia recomeçavam | **Corrigido (05/12)**: a abertura devolvia a tela fora do `Stack` ao terminar, e o Flutter a recriava; agora ela fica no mesmo lugar e só a camada da abertura sai (`app_opening.dart`). Teste `test/app_opening_test.dart` (falha sem a correção). Conferido no A34: `shell:init` uma vez só |
| P28 | Revisar as frases do jejum da Quaresma no texto do Código e os horários do Ramadã (a pessoa digita; o app não calcula o sol) | **Feito (29/12)**: fontes conferidas; saíram o horário padrão do Ramadã e o jejum de horas da Quaresma. [auditoria-seguranca-conformidade.md](../../planejamento/auditoria-seguranca-conformidade.md). |
| P66 | Decisões para publicar: nome do pacote, idade mínima (18+?), conta da Play, licença das 31 fotos de pessoas | Autor. Trocar o pacote apaga os dados locais de quem já usa: decidir cedo |
| P67 | Política 1.1 | [Rascunho](../../planejamento/politica-1.1-rascunho.md) pronto. Falta advogado, prazos e o ok para ativar |
| P68 | Backup semanal do banco de produção | Roteiro em [operacao-custos-e-avisos.md](../../planejamento/operacao-custos-e-avisos.md). Autor escolhe onde guardar |
| P69 | Regra de limite no firewall da Vercel e monitor externo | Autor (contas dele); gratuito |
| P70 | Atualizar `flutter_secure_storage` 10.0.0 para 10.3.4 | **Feito e publicado na 0.5.31. Pendente da validação do autor**, por cima no celular (V30). A versão 11 fica para depois |
| P71 | Servidor exigir o consentimento de saúde | **Feito e no ar desde 02/01/2027. Pendente da validação do autor** (V31) |
| P72 | IMC: esconder a faixa quando a pessoa não informou a idade? | Impasse com o Codex. Ele: sem idade não há como saber se vale. Claude: os Termos pedem 18+, a tela avisa, e esconder tira a informação de quem já usa. Autor decide |
| P73 | **Aplicar as migrações 18 e 19 no Neon** | **Feito (30/12)**: 18 e 19 aplicadas e conferidas em produção (versão 19, mesmas contagens, API pronta). Cópia de antes no ramo `copia-antes-m18-m19-20261230` do Neon: apagar depois de validar. |
| P74 | Aprovar o [roteiro de incidente](../../aprendizado/roteiro-incidente.md) | Autor |
| P75 | GIF ou vídeo mostrando como fazer cada exercício (pedido de 30/12) | O detalhe do exercício já abre ao tocar no nome. Os exercícios do app têm nome, dose e fonte, mas **não têm o passo a passo**: tirar da fonte antes de animar. Cada movimento precisa da conferência de um profissional (P5, P59) |
| P76 | Guardar os treinos feitos também na conta | Hoje ficam só no celular, com aviso; exige rota e tabela novas no servidor |
| P77 | **Validar no celular o que já foi feito** (pedido de 02/01/2027) | **Pendente, com o autor.** Itens V1 a V31 em [O que falta validar no celular](#o-que-falta-validar-no-celular), na 0.5.31. Cobre P1, P3, P6, P7, P10, P23 a P25, P27 a P29, P36, P41, P57, P58, P60, P62 a P64, P70 e P71 |
| P78 | Cartão "Pacote de alimentos" para quem usa o app em inglês ou espanhol ainda promete pacotes por região | Autor decide: tirar ou trocar pelas cozinhas. Não aparece em português |

A lista dos 45 itens da P37 (S1 a S45), com situação e evidência, fica na [auditoria](../../planejamento/auditoria-seguranca-conformidade.md).

## Fluxo pedido pelo autor

Regra de 01/12: cada rodada de ajustes, melhorias ou complementos termina com uma varredura de impacto e desempenho (o que pode travar ou pesar no celular: trabalho pesado na linha da interface, página inteira redesenhada a cada quadro, animações contínuas, vidro/blur), medindo no aparelho quando conectado; o commit sai só depois dela.

Pendências tratadas **uma por vez**; ao fechar cada uma: commit/push quando houver mudança (sem coautor Claude), `python tools/gerar_documentacao.py --write --check`, diagramas se o produto mudou e `python tools/atualizar_graphify.py --write`. Stage explícito por path, nunca `git add .`; gitleaks no staged antes de commitar.

| # | Pendência | Estado |
|---|---|---|
| 1 | APK release | **Concluída**: 0.5.0+30 assinado e verificado (abaixo) |
| 2 | Importar pacote Brasil + Portugal no Neon | **Cancelada**: banco fica só com o Brasil ([melhoria](../../planejamento/melhoria-pacotes-regionais.md)) |
| 3 | Publicar pacotes no GitHub Releases | Adiada para a melhoria dos pacotes regionais |
| 4 | Commitar tela de pacotes + manifest do pacote Brasil | **Concluída**: os dois estão no repositório |
| 5 | Google: `TF_GOOGLE_SERVER_CLIENT_ID` na Vercel e teste de login | **Servidor configurado** e consentimento **Em produção**; login real a confirmar no celular |
| 6 | Licença proprietária + Termos/Privacidade | **Implementada** (abaixo) |

## Arquitetura de distribuição (19/11)

- **API**: `https://trainforge-api.vercel.app` (Vercel Hobby, projeto `trainforge-api`, região gru1, root `services/api`, deploy a cada push em `main`). Entrada `services/api/api/index.go` → pacote público `serverless` → `internal/app` (mesma montagem de rotas do servidor `cmd/api`). `vercel.json` reescreve tudo para `/api/index`. Proxy confiável `127.0.0.1/32`; o edge da Vercel substitui `X-Forwarded-*`.
- **Banco**: Neon gratuito, organização `org-rapid-leaf-05707803` (não é a org Neon×Vercel do autor; os 4 bancos dele não foram tocados), projeto `trainforge` (`fragrant-recipe-20177567`), região sa-east-1, database `trainforge_v1_prod`, **19 migrações aplicadas** (a 18 e a 19 em 30/12). Papéis: `trainforge_owner` (dono/migrações), `trainforge_runtime` (grants de `tools/db_permissions.py`) e `trainforge_api` (login da API, membro de `trainforge_runtime`). Conexões só em `.local/neon.env` e na variável sensível `TF_DATABASE_URL` da Vercel.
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

## Histórico das rodadas

### Versões publicadas

Última versão publicada: 0.5.31+61 (02/01/2027): [v0.5.31](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.31), SHA-256 `34f7b65694a88972…`, 161.417.022 bytes, mesmo certificado e pacote, atualização por cima aceita na comparação com a 0.5.30; ainda não vista no celular. Antes: 0.5.30+60 (30/12): [v0.5.30](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.30), SHA-256 `e2ce8577b916aa31…`, 161.045.487 bytes, mesmo certificado e pacote da 0.5.29, atualização por cima aceita na comparação dos dois APKs; ainda não vista no celular. Leva as correções de 29/12 e as telas de 30/12. Antes: 0.5.29+59 (11/12): [v0.5.29](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.29), SHA-256 `c1b194325045ff1d…`, 157.200.713 bytes, download público conferido (HTTP 200, mesmo SHA-256); leva P30, P32 e P65, para o teste do autor e de um amigo. Antes: 0.5.28+58 (04/12): [v0.5.28](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.28), SHA-256 `2a1a9307f18ee59c…`, 157.167.945 bytes, download público conferido (HTTP 200), ainda não instalada; P1 e P27 prontos para lapidação do autor (commit `2f634a8`). A 0.5.27+57 foi gerada e não publicada. Antes: 0.5.26+56 (02/12): [v0.5.26](https://github.com/richardcastrogois/TrainForge/releases/tag/v0.5.26), SHA-256 `6499dc2f74b4981c…`, 156.198.910 bytes, download público conferido e instalada no Galaxy A34; corrige P55 (busca do catálogo) e a tela branca (P47). Antes: 0.5.25+55 (`7094037aa80a8943…`): correções do teste do autor (P44–P56). Antes: 0.5.24+54 (`4dbbfe29a4fb4367…`): fotos dos alimentos, ⚙️ de ajustes rápidos, Energia do dia com anel e divisão, anel no cartão da Alimentação. Antes: 0.5.23+53 (`a5099ff22f739fc4…`): energia do dia (NASEM 2023) e faixa por refeição (PAT), C11. Antes: 0.5.22+52 (`ab13064301c0c0c5…`), jejum e jeito de comer com Não/Sim (C9). Antes: 0.5.21+51 (`56f5664c38b2c8ba…`): régua, Refazer, troca de abas, "+" Refeição e IMC com cintura (rodada C). Anterior: v0.5.20 (`4acf6325d53f580b…`). Em `main` (push 4112408): proteína pela DGA 2025–2030, Alimentação em uma tela com "Refeições de hoje" e plano do Guia com "Trocar", medidas do corpo com silhueta e aba Medidas no Histórico, escala das abas pela tela (sem rolagem) e laranja só no "+". As seções de 19/11 abaixo ficam como registro.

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

## Preservação e limites

`.local` contém bancos, chaves (catálogo, assinatura Android), `neon.env` e backups: nunca publicar nem imprimir. Preservar dados reais locais (consumo, refeição 20 g de teste, configuração 047). Postgres local tem o catálogo global ativo (6.702.350, [recibo](food-catalog-local-import.json)); não confundir com o Neon, que tem só o pacote Brasil. Treino continua com 73 metadados de consulta e zero programa/instrução/dose/mídia liberados. Mídias MoveKit aguardam compra (plano do Codex em `docs/conteudo/`, ainda não versionado). iOS não validado nativamente.

[Registro por etapa](food-offline-progress.json) · [Escopo](escopo.md) · [Implementação](implementacao.md) · [Validação/entrega](validacao-e-entrega.md) · [Operação local](../../aprendizado/operacao-local.md) · [Histórico](../../historico/README.md)
