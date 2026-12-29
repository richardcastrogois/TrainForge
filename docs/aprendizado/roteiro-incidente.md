# Roteiro de incidente com dados

Rascunho para aprovação do autor. Vale para vazamento, acesso indevido, perda de dados ou credencial exposta. A lei pede aviso à ANPD e às pessoas em até **3 dias úteis** quando houver risco relevante ([ANPD](https://www.gov.br/anpd/pt-br/canais_atendimento/agente-de-tratamento/comunicado-de-incidente-de-seguranca-cis)).

1. **Anotar** a hora em que soube, quem avisou e o que foi visto.
2. **Preservar** os registros da Vercel na hora: o plano gratuito guarda só 1 hora.
3. **Conter**, nesta ordem: pausar o projeto na Vercel; trocar a senha do papel da API no Neon e atualizar a variável na Vercel; revogar todas as sessões; trocar o segredo exposto, se houver.
4. **Medir** o que foi afetado: quais tabelas, quantas contas, desde quando. Não copiar dado pessoal para a anotação.
5. **Decidir** se há risco relevante: dado de saúde conta como sensível. Na dúvida, avisar.
6. **Avisar** a ANPD pelo formulário e cada pessoa por e-mail: o que aconteceu, quais dados, o que foi feito, o que ela pode fazer e o contato.
7. **Corrigir** a causa com teste, publicar e retomar o serviço.
8. **Registrar** o caso em local privado, com datas e decisões, mesmo quando não houver aviso.

Modelo de aviso:

> Em [data] identificamos [o que aconteceu]. Podem ter sido afetados: [dados]. Já fizemos: [medidas]. Você pode: [o que fazer]. Dúvidas: [contato].

Se o banco for restaurado de uma cópia, reaplicar as exclusões antes de voltar ao ar, para que contas apagadas não reapareçam.
