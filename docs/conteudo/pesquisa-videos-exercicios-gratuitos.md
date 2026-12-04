# Vídeos dos exercícios que faltarem no pacote comprado (P59)

Pesquisa de 02/12/2026, a pedido do autor. Nada foi instalado, comprado, baixado ou integrado. Os termos de licença foram lidos em páginas públicas e precisam ser conferidos de novo na data da decisão.

## Pergunta

O plano é comprar o pacote de demonstrações (MoveKit Complete, ver [avaliação](avaliacao-movekit-2026-10-29.md) e [plano de integração](plano-integracao-midias-movekit.md)). Alguns exercícios não estarão nele. Comprá-los avulsos de outra fonte deixaria a identidade visual misturada. Como criar os vídeos que faltam, de graça e no mesmo visual dos comprados?

## Resposta curta

1. **Não existe conector ou MCP gratuito que gere o vídeo pronto no mesmo visual.** Canva e Figma, já conectados, não fazem animação 3D de corpo humano. Os geradores de vídeo por IA (fal.ai e semelhantes) são pagos e esbarram em duas regras: a licença do MoveKit **proíbe usar os assets para treinar IA ou gerar animações por IA**, e a regra de treino do app é sem IA.
2. **O caminho gratuito é montar uma pequena "linha de produção" 3D própria**, que copia o *estilo* (ângulo da câmera, luz, fundo, cor, ritmo, duração, enquadramento), não os *assets* do pacote. O estilo não é protegido; o personagem e os arquivos do pacote são.
3. **O MCP útil é o do Blender** ([mcp-for-blender](https://github.com/ahujasid/blender-mcp), licença MIT): o Claude monta a cena, aplica o movimento e renderiza em lote, todos com os mesmos parâmetros. É ele que garante que os vídeos novos saiam todos iguais entre si.
4. **Antes de decidir, perguntar ao próprio fornecedor.** O MoveKit vende clipes avulsos (a partir de US$ 1,99 segundo [AlternativeTo](https://alternativeto.net/software/movekit/about/)); se ele aceitar pedidos sob encomenda, essa é a única forma de ter o mesmo personagem. Pedir orçamento não é compra, mas contato com fornecedor só com autorização do autor.

## Linha de produção gratuita proposta

| Etapa | Ferramenta gratuita | Licença / limite | Para que serve |
|---|---|---|---|
| Personagem | [MakeHuman](https://static.makehumancommunity.org/oldsite/faq/can_i_sell_models_created_with_makehuman.html) | Exportação CC0 (versão oficial, sem modificar; ativos de terceiros podem ter outra licença) | Corpo próprio, ajustável para ficar parecido em proporção, roupa e cor com o do pacote |
| Movimento (1): pronto | [Mixamo](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html) (conta Adobe gratuita) | Uso comercial livre de royalties; não redistribuir os arquivos brutos | Base de movimentos comuns; poucos exercícios de academia |
| Movimento (2): gravar alguém fazendo | [FreeMoCap](https://pypi.org/project/freemocap/) (uma câmera desde a v1.4) | Ferramenta AGPL; o movimento gerado é dado, não código, e nenhum código entra no app | Captura o exercício executado por um profissional, o que mantém a regra de autoria humana |
| Movimento (3): alternativa | [Rokoko Vision](https://rokoko.com/products/video) | Grátis só 30 s/mês; o uso comercial do resultado não está claro nos termos oficiais | Teste rápido; não serve para escala |
| Ajuste fino | Blender (GPL; o que se cria nele é seu) | Grátis | Corrigir pés e mãos, laço do movimento, velocidade |
| Montagem e render em lote | Blender + [mcp-for-blender](https://github.com/ahujasid/blender-mcp) | MIT; desligar a telemetria (ela cede prompts e capturas ao mantenedor) | Mesma câmera, luz, fundo e codificação em todos os vídeos |

O [Cascadeur](https://cascadeur.com/plans) ficou de fora: a versão gratuita não permite uso comercial.

## Como manter o mesmo visual

Depois que o pacote chegar, medir um clipe comprado e escrever uma "ficha de estilo" com: resolução e taxa de quadros, duração do laço, ângulo e altura da câmera, distância focal, cor e textura do fundo (ou transparência), direção e dureza da luz, cor da pele, da roupa e do tênis, velocidade de execução e enquadramento do corpo.

Essa ficha vira um arquivo de cena do Blender (`.blend`) usado como molde. Cada exercício novo entra no mesmo molde e o render sai em MP4 H.264 com o mesmo poster. Os arquivos do pacote servem só de comparação visual lado a lado, **nunca** de entrada para ferramenta de IA nem de base para recortar ou modificar.

Limites honestos:

- O personagem não será o mesmo, só parecido. Quem olhar com atenção perceberá a diferença. Se isso incomodar, a saída é a encomenda ao fornecedor ou trocar todo o conjunto por vídeos próprios.
- Captura por uma câmera erra em agachamentos fundos e em movimentos no chão; esses exigem ajuste manual no Blender.
- Mais horas de trabalho por vídeo do que comprar: é razoável para dezenas de exercícios, não para centenas.

## Regra de validade dos treinos

O vídeo mostra a execução; ele não é a prescrição. A execução capturada precisa vir de pessoa responsável identificável (educador físico, fisioterapeuta), e a ficha do exercício continua com fonte e autor registrados. Animação "inventada" à mão, sem referência de execução profissional, não deve entrar.

## Próximos passos (dependem do autor)

1. Comprar o pacote e listar quais exercícios do catálogo ficaram sem vídeo (a lista real decide o tamanho do trabalho).
2. Autorizar ou não o contato com o MoveKit para perguntar sobre encomenda e sobre a cláusula de modificação do personagem.
3. Autorizar ou não a instalação do Blender e do `mcp-for-blender` (nova integração local) para um piloto com um exercício.
