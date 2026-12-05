# Inclusão cultural: alimentos, religião, origem e visual (P1 / P27)

Pesquisa de 02/12/2026, pedida pelo autor como "de extrema importância". Nada foi implementado a partir dela. A pesquisa separa **evidência** (o que as fontes mostram), **risco** (o que pode dar errado) e **proposta** (o que fazer no TrainForge), e termina com as decisões que cabem ao autor.

## Resposta curta

1. **Adaptar os alimentos à cultura vale a pena.** Intervenções de nutrição adaptadas à cultura tendem a melhorar a dieta e a adesão. Porém o efeito médio é modesto e mal medido: as revisões não conseguem atribuir o ganho só à adaptação ([Proceedings of the Nutrition Society, 2023](https://www.cambridge.org/core/journals/proceedings-of-the-nutrition-society/article/cultural-adaptations-and-tailoring-of-public-health-nutrition-interventions-in-indigenous-peoples-and-ethnic-minority-groups-opportunities-for-personalised-and-precision-nutrition/EDE36B9A2A9F72EBE7EC583CDD4411E6); [revisão em mulheres afro-americanas](https://pmc.ncbi.nlm.nih.gov/articles/PMC4159728/); [estudo transcultural na Itália](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC7730264/)).
2. **Mudar o visual do app automaticamente pela etnia, religião ou origem não é recomendado.** A pesquisa sobre interfaces "culturalmente adaptativas" mostra benefício possível, mas aponta o risco central de **estereotipar**: tratar um grupo como se todos quisessem a mesma coisa ([Nature Sci. Reports, 2025](https://www.nature.com/articles/s41598-025-13386-5); [Personalization Double Binds, Cornell](https://angelina-wang.infosci.cornell.edu/files/personalization_in_practice.pdf)). Pessoas negras, em especial mulheres negras, relatam mais preocupação com isso. O que a pesquisa sustenta é outra coisa: **representação** (ver pessoas parecidas consigo nas imagens) e **escolha pela própria pessoa**.
3. **Perguntar pela prática, não pela identidade.** "Você não come porco?" resolve o cardápio sem perguntar "Qual é a sua religião?". Isso respeita quem pratica de modo diferente do grupo (nem todo hindu é vegetariano, nem todo budista evita carne; ver [HealthLinkBC](https://www.healthlinkbc.ca/living-well/healthy-schools/bc-school-food-toolkit/safety-inclusion/faith-based-dietary-practices) e [Yale](https://chaplain.yale.edu/sites/default/files/2025-02/Dietary%20Cheat%20Sheet%20Landscape%201%20page.pdf)). Também reduz o peso legal, porque origem racial ou étnica e convicção religiosa são **dados sensíveis** na LGPD (art. 5º, II) e exigem consentimento específico e destacado (art. 11, I) ([texto da lei](https://planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/L13709compilado.htm); [Serpro](https://serpro.gov.br/lgpd/menu/protecao-de-dados/dados-sensiveis-lgpd)).

## O que o app já tem (código atual)

- "Seu jeito de comer" (`eatingStyle`): sem porco, vegetariano, vegano, halal, kosher, sem frutos do mar, sem carne vermelha. Hoje só marca os planos de refeição.
- Jejum (`fastKind`): Ramadã, Quaresma e "meu horário"; a pessoa digita os horários.
- Origem (`origin`): só ajusta as faixas do IMC (NICE para quem é do sul da Ásia, por exemplo). É opcional, nunca é inferida e tem "Prefiro não dizer".
- Tudo isso fica no aparelho (`flutter_secure_storage`), o que já é a escolha mais protetora.

O que falta é o P1 (os alimentos sugeridos mudarem conforme essas respostas) e o P27 (fotos de exemplo de corpo escolhidas pela pessoa).

## 1. Alimentos conforme a cultura (P1)

### Base brasileira

O Guia Alimentar (2014) orienta a respeitar os padrões tradicionais e a cultura alimentar de cada lugar. O livro *Alimentos Regionais Brasileiros* (Ministério da Saúde, 2ª ed., 2015, ISBN 978-85-334-2145-5, gratuito) lista frutas, hortaliças e preparações típicas por região ([CFN](https://cfn.org.br/alimentos-regionais-brasileiros-2-edicao/); [FAO/AGRIS](https://agris.fao.org/search/en/records/6473af9c13d110e4e7a92ec0)). Ele é a fonte natural para "comida da minha região", sem inventar.

Há um alerta: em comunidades quilombolas da Amazônia, seguir o Guia é difícil por falta de acesso, e muitas famílias dependem de ultraprocessados ([Saúde e Sociedade, 2021](https://scielo.br/j/sausoc/a/WtGxvT8jzVFRXp5XffWFMSg/?lang=en)). Sugerir só o "ideal" sem considerar o que a pessoa consegue comprar afasta em vez de incluir.

### Quem é o público (Censo 2022)

No Censo 2022, 45,3% da população se declarou parda, 43,5% branca, 10,2% preta, 0,8% indígena e 0,4% amarela. Na religião, 56,7% eram católicos, 26,9% evangélicos e 9,3% sem religião ([IBGE](https://agenciadenoticias.ibge.gov.br/agencia-noticias/2012-agenciade-noticias/noticias/38719-censo-2022-pela-primeira-vez-desde-1991a-maior-parte-da-populacao-do-brasil-se-declara-parda); [Agência Gov](https://agenciagov.ebc.com.br/noticias/202506/censo-2022-catolicos-seguem-em-queda-evangelicos-e-sem-religiao-crescem-no-pais)). As maiores restrições práticas no Brasil, portanto, não são as mais citadas em guias estrangeiros (halal, kosher), e sim estas:

| Prática | O que muda no prato | Observação |
|---|---|---|
| Adventistas do Sétimo Dia | Muitos são vegetarianos (com ovo e leite); muitos evitam cafeína e carne de porco | Já coberto por "vegetariano" e "sem porco"; falta "sem cafeína" |
| Santos dos Últimos Dias | Sem café, chá preto e álcool; carne opcional | Falta "sem café/chá" e "sem álcool" |
| Testemunhas de Jeová | Sem sangue: chouriço/morcela, sarapatel, cabidela | Falta "sem sangue" e a marcação desses pratos na TACO |
| Candomblé e outras religiões de matriz africana | **Quizilas** individuais, que variam conforme o orixá e a nação; não há lista única ([Demetra/UERJ, 2026](https://www.e-publicacoes.uerj.br/demetra/article/view/93165); [RACA/Fiocruz, 2022](https://raca.fiocruz.br/index.php/raca/article/download/116/62/516); [UFRB, 2018](https://ri.ufrb.edu.br/bitstream/123456789/2228/1/Praticas_Alimentares_Terreiros_TCC_2018.pdf)) | O app **não pode deduzir** a quizila. A saída respeitosa é "Alimentos que eu evito": a pessoa marca os itens, sem dizer o motivo |
| Católicos (Quaresma) | Sem carne às sextas e dias de jejum | Já existe o jejum da Quaresma; a P28 revisa as frases |
| Muçulmanos | Halal, sem porco, sem álcool; Ramadã | Já existe; falta "sem álcool" e ingredientes escondidos (gelatina, banha) |
| Judeus | Kosher; sem misturar carne e leite | O "kosher" existe; a separação carne/leite no mesmo prato não é tratada |
| Hindus | Varia: vegano, ovolactovegetariano ou come peixe; muitos evitam carne bovina | Falta "sem carne bovina" separada de "sem carne vermelha" |
| Jainistas | Sem raízes (batata, cebola, alho, cenoura) e outras regras | Raro no Brasil; "Alimentos que eu evito" resolve |
| Budistas, Rastafári (Ital), espíritas | Sem regra universal; muitos vegetarianos | "Vegetariano" e "vegano" cobrem a maioria |

### Cozinhas de origem no Brasil

Comida de família não é só religião: nordestina, mineira, gaúcha, amazônica, japonesa, árabe (sírio-libanesa), italiana, alemã, africana, indígena, boliviana e outras. A TACO já tem muitos desses itens (cuscuz, tapioca, açaí, quibe, esfirra, missô). O que falta é **marcar** cada item com as cozinhas a que pertence, para o plano sugerir primeiro o que é familiar.

### Proposta para o app (P1)

1. **Uma pergunta nova, opcional, de múltipla escolha:** "Que comidas são de casa para você?" (regiões do Brasil e cozinhas de origem), com "Prefiro não dizer". Ela não pergunta etnia nem religião. A resposta reordena as sugestões e as trocas: o que é familiar vem primeiro, e nada fica escondido.
2. **Ampliar "Seu jeito de comer"** com práticas, não crenças: sem cafeína, sem café ou chá, sem álcool, sem sangue, sem carne bovina e "Alimentos que eu evito" (lista livre, sem motivo).
3. **Marcar a TACO e o catálogo** com etiquetas revisáveis: contém porco, sangue, álcool, cafeína, gelatina ou banha, frutos do mar, carne bovina, raízes, e região/cozinha (fonte: *Alimentos Regionais Brasileiros*). Esse é o trabalho mais pesado e deve ser feito item por item, com a fonte registrada, como foi feito nas fotos.
4. **Considerar o acesso:** nas trocas, mostrar também opções baratas e fáceis de achar, sem julgamento.
5. **Calendário:** além de Ramadã e Quaresma, avaliar Yom Kippur e Pessach, Navaratri e outras datas, sempre com a pessoa digitando os horários.

## 2. Fotos de exemplo escolhidas pela pessoa (P27)

O que a pesquisa sustenta é **representação**: imagens com diversidade de corpo, tom de pele e idade motivam mais e estigmatizam menos do que o padrão "fitspiration" ([The Conversation, Western University](https://theconversation.com/why-social-media-fitspiration-can-fail-weight-inclusive-fitness-posts-are-more-likely-to-motivate-young-women-to-exercise-184525); [Bournemouth](https://www.bournemouth.ac.uk/node/103511); [Getty Creative Insights](https://creativeinsights.gettyimages.com/en/trends/realness/real-people-real-bodies)).

Proposta:

- No lugar onde hoje o app mostra a referência de corpo (tabela do corpo e medidas), a pessoa escolhe **"Quem aparece nos exemplos"**: tom de pele, tipo de corpo, faixa de idade e, por opção, cobertura de cabeça (hijab, turbante, ojá), cadeira de rodas ou prótese. A escolha é só visual e não altera cálculo nenhum.
- Para o tom de pele, usar a escala **Monk** (10 tons, licença CC BY 4.0, criada para ser mais inclusiva que a Fitzpatrick; o Google alerta que tom de pele não é raça) ([Wikipedia](https://en.wikipedia.org/wiki/Monk_Skin_Tone_Scale); [Google Research](https://research.google/blog/consensus-and-subjectivity-of-skin-tone-annotation-for-ml-fairness/)).
- As imagens devem ser **ilustrações próprias ou de fontes livres**, revisadas uma a uma, como nas fotos de alimentos. Fotos reais de corpos exigem autorização de imagem e são caras; ilustração com tom e forma ajustáveis cobre mais pessoas com um conjunto pequeno de arquivos.

## 3. O visual do app muda por cultura?

Recomendação: **não por identidade, sim por escolha**.

- **Não fazer:** trocar cores, fontes ou ícones porque a pessoa disse ser negra, indígena, muçulmana ou de outra origem. Isso supõe que o grupo inteiro tem o mesmo gosto, que é justamente o estereótipo apontado pela pesquisa, e transformaria um dado sensível em algo visível na tela (por exemplo, para quem olha o celular por cima do ombro).
- **Fazer:**
  - representação nas imagens (fotos de exemplo, ilustrações das telas iniciais e da apresentação);
  - linguagem que não presume (pronomes, já feito na A1; "comidas de casa" em vez de "sua etnia");
  - pratos e nomes regionais ("macaxeira", "aipim", "mandioca" como sinônimos na busca);
  - uma escolha de **cor de destaque e fundo decorativo aberta a todos**, que a pessoa troca por gosto. Padrões de tecidos e grafismos de culturas específicas (kente, grafismos indígenas) só com autoria e autorização de quem os criou, para não se apropriar deles sem crédito.
- O verde segue como cor principal da marca; qualquer variação é secundária (regra do autor: verde domina, laranja é secundária).

## 4. Privacidade (LGPD)

- Origem racial ou étnica e convicção religiosa são dados sensíveis (art. 5º, II). Tratá-los exige consentimento específico, destacado e para finalidade específica (art. 11, I).
- Perguntar pela **prática** ("não como porco") ainda pode revelar a religião, então merece o mesmo cuidado: ficar no aparelho, ser opcional, ter "Prefiro não dizer", poder ser apagado em Perfil → Sobre você e trazer uma frase curta dizendo para que serve.
- Nunca inferir origem ou religião a partir do que a pessoa come, do nome ou da foto.
- Se algum dia esses dados forem para o servidor (sincronizar entre aparelhos), é preciso um consentimento próprio e o registro em `legal_consents`. Isso já está ligado à auditoria P37 (S12, S13 e S15).

## Lista de comidas de casa para revisão (04/12)

Fonte do código: `lib/features/nutrition/domain/regional_foods.dart`. Os 71 nomes foram conferidos com os 597 itens da TACO embutidos no app (`assets/food_catalog/catalog.sqlite.gz`, fonte `AL-TACO`): todos existem com o nome exato. O agrupamento por região segue os capítulos de *Alimentos Regionais Brasileiros* (Ministério da Saúde, 2ª ed., 2015) e pratos conhecidos de cada região. Os itens marcados "(novo)" entraram nesta rodada. Só a ordem muda nas trocas: nada some para ninguém. Falta a revisão do autor, item por item.

| Região | Itens TACO |
|---|---|
| Norte | Açaí, polpa, congelada; Cupuaçu, cru; Tucumã, cru; Abiu, cru; Jambo, cru; Pupunha, cozida; Farinha, de mandioca, torrada; Mandioca, cozida; Castanha-do-Brasil, crua; Tucunaré, filé, congelado, cru; Tacacá; Tucupi, com pimenta-de-cheiro; Cará, cozido (novo); Dourada de água doce, fresca (novo) |
| Nordeste | Cuscuz, de milho, cozido com sal; Tapioca, com manteiga; Mandioca, cozida; Inhame, cru; Feijão, fradinho, cozido; Baião de dois, arroz e feijão-de-corda; Caju, cru; Cajá, polpa, congelada; Umbu, cru; Ciriguela, crua; Graviola, crua; Pitanga, crua; Jaca, crua; Coco, cru; Maxixe, cru; Quibebe; Carne, bovina, seca, cozida; Acarajé; Vatapá; Camarão à baiana (novo); Caranguejo, cozido (novo); Sarapatel (novo); Castanha-de-caju, torrada, salgada (novo) |
| Centro-Oeste | Pequi, cru; Macaúba, crua; Jurubeba, crua; Mandioca, cozida; Pintado, grelhado; Pamonha, barra para cozimento, pré-cozida; Dourada de água doce, fresca (novo) |
| Sudeste | Pão, de queijo, assado; Milho, fubá, cru; Curau, milho verde; Feijão tropeiro mineiro; Virado à paulista; Couve, manteiga, refogada; Quiabo, cru; Jiló, cru; Taioba, crua; Jabuticaba, crua; Queijo, minas, frescal; Vaca atolada; Cuscuz, paulista (novo); Farinha, de milho, amarela (novo); Chuchu, cozido (novo); Feijão, preto, cozido (novo) |
| Sul | Pinhão, cozido; Polenta, pré-cozida; Chá, mate, infusão 5%; Uva, Itália, crua; Nêspera, crua; Arroz carreteiro; Barreado; Carne, bovina, charque, cozido; Pêssego, Aurora, cru (novo); Feijão, preto, cozido (novo); Carne, bovina, costela, assada (novo) |

## Decisões do autor

1. Aprovar a pergunta "Que comidas são de casa para você?" (regiões e cozinhas) no lugar de perguntar etnia ou religião.
2. Aprovar as novas práticas em "Seu jeito de comer": sem cafeína, sem café ou chá, sem álcool, sem sangue, sem carne bovina e "Alimentos que eu evito".
3. Aprovar a marcação da TACO por etiquetas, a partir de *Alimentos Regionais Brasileiros*. É um trabalho longo, feito em rodadas como as fotos.
4. Para o P27: ilustrações (recomendado) ou fotos reais, e quem as produz. Lembrar que ilustração gerada por IA conflita com o espírito da regra do app.
5. Confirmar que o visual **não** muda por identidade, apenas por escolha aberta a todos.

Com essas respostas, o próximo passo é um esboço das telas (pergunta nova, folha "Alimentos que eu evito", escolha de "Quem aparece nos exemplos") para aprovação antes de implementar.
