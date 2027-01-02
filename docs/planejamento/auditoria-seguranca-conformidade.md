# Auditoria de segurança e conformidade (P37, P15, P17)

Conferida em 29/12/2026 sobre a versão 0.5.29+59 e as correções da mesma data. Método: dez análises independentes, cada uma em cópia limpa e sem o contexto das outras, conferidas no código e revisadas pelo Codex em rodadas somente leitura. Análise técnica de risco, **não é parecer jurídico**. Os painéis da Vercel, do Neon e do Google não foram abertos.

## Situação dos 45 itens

"Corrigido" quer dizer: no código, com teste. A API é publicada a cada push; o app muda só na versão seguinte à 0.5.29. A cota de contribuições vale desde 30/12 (migração 19).

| Item | Situação | Evidência ou o que falta |
|---|---|---|
| S1 Autenticação segura | Atende | `internal/auth/google.go` confere assinatura, destino, emissor, validade e e-mail. Acesso de 15 min, renovação de 30 dias sem extensão. Corrigido: resposta perdida na renovação já não encerra a sessão; o reuso continua encerrando |
| S2 Controle de acesso | Atende | A conta vem da sessão, nunca do corpo; todas as consultas privadas lidas filtram por `user_id` |
| S3 Criptografia | Em parte | Diário em SQLCipher, chave no armazenamento seguro. Cifra em repouso no Neon: conferir no painel |
| S4 HTTPS/TLS | Atende | A API recusa HTTP em produção; texto claro só no build de depuração |
| S5 Hash de senhas | Não se aplica | Só login Google; credenciais de 256 bits guardadas como SHA-256 |
| S6 Injeção de SQL | Atende | Valores sempre em parâmetros |
| S7 XSS/CSRF | Atende | Sem cookie, sem CORS aberto, JSON com `nosniff` |
| S8 Limite de chamadas | Em parte | Por IP e por conta, mas em cada instância. Reforço gratuito: regra no firewall da Vercel (autor) |
| S9 Proteção de APIs | Em parte | Limites de corpo, tempo e concorrência. Corrigido: teto de 20 contribuições abertas e 40 MB por conta (migração 19) |
| S10 Dependências | Corrigido | Seis falhas alcançáveis no Go 1.27.4; com 1.27.5 e `x/net` 0.64.0 o `govulncheck` não acha nenhuma. O verificador passou a rodar toda semana |
| S11 Política | Em parte | Rascunho 1.1 em [politica-1.1-rascunho.md](politica-1.1-rascunho.md). Corrigido: os documentos abrem antes do login |
| S12 Bases legais | Em parte | O rascunho 1.1 liga cada dado à sua base; falta advogado |
| S13 Minimização | Em parte | Corpo e perfil ficam no aparelho e são opcionais |
| S14 Finalidades | Em parte | Resolvido no rascunho 1.1 |
| S15 Consentimento | Corrigido | Treino passou a respeitar o consentimento no app; decisões não se perdem, não vão com outra conta e a revogação vale ao chegar. Desde 02/01/2027 o servidor também exige, na mesma transação da gravação |
| S16 Cookies | Não se aplica | Sem versão web e sem rastreadores |
| S17 Direitos | Corrigido | "Baixar meus dados" gera um arquivo com o que está no aparelho, inclusive peso, medidas e fotos |
| S18 Exclusão | Corrigido | A exclusão apaga também perfil, medidas, aceites e fotos do aparelho, e é retomada se o app fechar no meio |
| S19 Retenção | Em parte | Prazos propostos no rascunho 1.1. Corrigido: a limpeza de sessões vencidas aceita o banco de produção |
| S20 Operadores | Não verificado | Conferir o aceite dos termos de dados da Vercel, do Neon e do Google (autor) |
| S21 Termos | Em parte | Versão 1.1, com a cláusula de treinos, depende de advogado |
| S22 a S25 Preço, cobrança, cancelamento, reembolso | Não se aplica | App gratuito, sem pagamento |
| S26 Fornecedor | Em parte | Nome e e-mail; CPF e endereço são pergunta para o advogado |
| S27 Publicidade | Corrigido | A frase "Nada gerado por IA" saiu: 58 das 122 sessões não têm autor |
| S28 Depoimentos | Não se aplica | Não há; os números do visitante são exemplos |
| S29 Licenças | Em parte | 31 fotos de pessoas ainda sem página de origem ([banners-creditos.md](../conteudo/banners-creditos.md)) |
| S30 Transparência de IA | Corrigido em parte | Texto do app corrigido; marcar as 58 sessões na tela depende do esboço de treino |
| S31 Backups | Não atende | Roteiro pronto em [operacao-custos-e-avisos.md](operacao-custos-e-avisos.md); falta escolher onde guardar |
| S32 Logs | Atende | Sem corpo, credencial, IP, busca ou conta |
| S33 Monitoramento | Em parte | Corrigido: o reuso de credencial é registrado. Falta alerta externo |
| S34 e S35 Incidentes | Corrigido em parte | [Roteiro de incidente](../aprendizado/roteiro-incidente.md); falta o autor aprovar |
| S36 Testes de segurança | Em parte | Conta alheia, corridas, limites e segredos; sem teste de invasão |
| S37 Revisão de código | Em parte | CI em todo push; proteção de branch não verificada |
| S38 Privilégios | Em parte | Papel restrito da API conferido por teste; no banco real, não |
| S39 Vulnerabilidades | Corrigido em parte | Verificação semanal; falta um canal público de aviso |
| S40 Conformidade | Em parte | Base boa; falta revisão jurídica |
| S41 Filtro por conta (RLS) | Em parte | O filtro existe em todas as consultas lidas; a segunda barreira no banco não é urgente, só a API acessa |
| S42 Segredo no app | Atende | Nenhum encontrado em `lib`, `android` e `ios`; o APK não foi aberto |
| S43 Permissão só no app | Corrigido | Todas as rotas privadas exigem sessão; gravar dado de saúde exige o consentimento no servidor (S15) |
| S44 Rota sem limite | Em parte | Nenhuma fica sem; vale por instância (S8) |
| S45 Webhook sem assinatura | Não se aplica | Não há webhook |

## Por que o login se perdeu (P63)

Causa mais provável, **não provada**: a resposta da renovação se perdeu (rede ou app fechado) e o app apresentou de novo a credencial já usada, o que o servidor tratava como cópia roubada. Outras possíveis: fechar à força segundos depois de entrar, antes de o Android gravar em disco; ou trocar de build apontando para outro servidor. O app agora avisa quando a sessão termina e registra `session_ended`, então uma repetição mostra a causa. Atualizar `flutter_secure_storage` de 10.0.0 para 10.3.4 fica separado, porque exige instalar por cima em aparelho real.

## Perguntas para o advogado

1. O app deve ser só para maiores de 18?
2. Configuração de treino e refeição são dado de saúde aqui?
3. Metas de proteína, energia por refeição e sessões com dose podem ser lidas como atividade de nutricionista ou educador físico?
4. Login Google e provedores estrangeiros pedem texto de transferência internacional?
5. Pessoa física precisa indicar encarregado, guardar registros de acesso ou publicar CPF e endereço?

## Fontes de jejum conferidas (P28)

- **Ramadã:** o jejum vai da alvorada ao pôr do sol, que mudam por cidade e dia ([Dar al-Ifta](https://dar-alifta.org/en/fatwa/details/6234/fasting-and-the-time-of-dawn-and-sunset)). O padrão 04:40–18:00 terminava cedo demais em boa parte do Brasil: foi retirado, e a pessoa digita o seu.
- **Quaresma:** a Igreja pede jejum na Quarta de Cinzas e na Sexta-feira Santa, e abstinência de carne às sextas ([cânones 1249–1253](https://www.vatican.va/archive/cod-iuris-canonici/eng/documents/cic_lib4-cann1244-1253_en.html)). Não é jejum de horas: o app deixou de mostrar horário.
- **PAT:** a portaria citada foi revogada pela [Portaria MTP 672/2021](https://www.gov.br/trabalho-e-emprego/pt-br/servicos/empregador/programa-de-alimentacao-do-trabalhador-pat/portaria-no-672-de-8-de-novembro-de-2021-portaria-no-672-de-8-de-novembro-de-2021-dou-imprensa-nacional.pdf); o texto agora diz isso.
