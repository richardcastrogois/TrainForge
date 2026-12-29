# Planejamento do TrainForge

A [visão R01–R18](visao-produto.md) preserva o produto pretendido: treino, movimento, alimentação, aprendizagem e acompanhamento para pessoas com diferentes experiências, incluindo idosos e cuidadores. Android e iOS fazem parte da visão; o desenvolvimento e a validação começaram por Android.

- [Decisões, experiência, viabilidade e critérios de entrega](decisoes-e-viabilidade.md): síntese das propostas de setembro e das decisões posteriores, com fontes e limites.
- [História e roteiro para apresentação](../historico/README.md): perguntas, pesquisas, mudanças de direção e marcos verificáveis.
- [Escopo e ordem da execução V1](../execucao/v1/escopo.md), [backlog canônico](../execucao/v1/backlog.json) e [handoff vigente](../execucao/v1/handoff.md): estados e próxima ação.
- [Pesquisa e conteúdo](../conteudo/README.md): fontes, direitos, acervo e integração.
- [Melhoria: desvincular o login do projeto Bootcamp](melhoria-identidade-google.md): projeto Google, identificador do app e domínios antigos; junto com os pacotes.
- [Melhoria: pacotes regionais que se somam](melhoria-pacotes-regionais.md): 6 pacotes extras no GitHub Releases, banco só com o Brasil; próxima execução após a feira.
- [Plano do incremento de lançamento](plano-incremento-lancamento.md) e [checklist com passo a passo](checklist-incremento-lancamento.md): Play Store, testes/CI/estresse, repositório privado, anúncios, treino e MoveKit, separando o que o Claude inicia sozinho do que depende do autor.
- [Auditoria de segurança e conformidade](auditoria-seguranca-conformidade.md): 45 itens com evidência, perguntas para o advogado e fontes de jejum.
- [Publicar na Google Play](publicacao-play-store.md): bloqueios, declarações e ordem.
- [Operação, custos, avisos e widgets](operacao-custos-e-avisos.md): Redis, webhooks, hospedagem, backup, lembretes, widget e MiroFish.
- [Política de Privacidade 1.1](politica-1.1-rascunho.md): rascunho, não ativo.
- [Método de pesquisa de treinos](metodo-pesquisa-treinos.md): programas comprovados, com autor humano identificado e revisão CREF; sem treino gerado por IA.
- [Pesquisa: registrar refeição por voz e por foto](pesquisa-registro-voz-e-foto.md): transcrição e extração locais e gratuitas, foto/OCR no aparelho, sempre com confirmação; pesquisa ainda não executada.
- [Melhoria: APK simples e didático](melhoria-apk-simplificado.md): inventário, decisão do que ocultar ou tirar e registro do que ficou fora, sem perder código.
- [Melhoria: navegação em 5 posições e tela Hoje em dois cenários](melhoria-navegacao-e-inicio.md): pesquisa de 10 apps líderes, barra Hoje · Treinos · + · Alimentação · Evolução, perfil na foto, primeiro uso com uma única ação; aprovado em 27/11, não implementado.

Planejamento descreve a intenção e seus critérios. Não certifica que uma jornada, licença, capacidade clínica ou infraestrutura já foi entregue. As antigas filas “próxima V1-001” e “Go futuro” foram substituídas pelo backlog e pelo handoff. Os documentos originais continuam no [acervo documental](../historico/README.md).

Os JSON e scripts de `evidencias/` preservam a coleta de 22/09/2026; seus [resultados e limites de reprodução](../conteudo/pesquisa-e-decisoes.md#amostras) estão no guia de pesquisa. Alguns insumos são somente locais e não podem ser presumidos disponíveis num clone novo.
