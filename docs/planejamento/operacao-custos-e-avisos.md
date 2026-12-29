# Operação, custos, avisos e widgets (P8, P9, P14, P16, P18, P19)

Preços consultados em 29/12/2026, em dólar, sem impostos. Uso por pessoa é **estimativa**: 60 chamadas por dia, nada medido em produção.

## Recomendações

| Pergunta | Resposta | Quando rever |
|---|---|---|
| P16 Redis | Não | Abuso real que o limite por instância não segure, ou consulta repetida lenta depois de índice revisto |
| P18 Webhooks | Não | Ao cobrar. Aí: conferir assinatura e ignorar repetidos |
| P19 Hospedagem | Manter Vercel Hobby + Neon gratuito, US$ 0 | Perto de 65 pessoas ativas por dia o Neon esgota as 100 horas de banco do mês e **suspende** até o ciclo seguinte. Migrar aos 70% |
| P8 Notificações | Lembrete **local**, sem servidor | Push só quando existir aviso que nasça no servidor |
| P9 Widget | Só atalhos (água, refeição, treino), sem números | — |
| P14 MiroFish | Não usar para avaliar o app | — |

## Hospedagem

| Fase | Montagem | Por mês |
|---|---|---|
| Agora | Vercel Hobby + Neon gratuito | US$ 0 |
| 100 ativos por dia, não comercial | Vercel Hobby + Neon Launch | cerca de US$ 13 |
| 100 ativos por dia, comercial | Vercel Pro + Neon Launch | cerca de US$ 33 |
| 1.000 ativos por dia | Vercel Pro + Neon Launch | cerca de US$ 43 a 62 |

- O plano Hobby proíbe uso comercial ([termos](https://vercel.com/legal/terms)): anúncio, cobrança ou patrocínio exigem mudar **antes**.
- Plano B: Google Cloud Run, porque o `Dockerfile` já existe. Render (banco expira em 30 dias), Supabase gratuito (500 MB para 398 MB já usados) e Oracle não compensam.
- O diário grava cada operação três vezes. Medir o tamanho real por registro antes de decidir retenção: 1 GB pode encher em poucos meses com 100 ativos.

## Monitorar sem gastar o banco

Chamar `/api/v1/health/live` a cada 5 minutos e `/api/v1/health/ready` a cada 60. O `ready` consulta o banco: a cada 5 minutos ele consumiria cerca de 182 horas por mês, contra 100 disponíveis. O [UptimeRobot](https://uptimerobot.com/pricing/) gratuito atende. O autor cria a conta.

## Backup do banco de produção

Hoje só existem as 6 horas de histórico do Neon. Proposta: cópia semanal, cifrada e fora do GitHub (quem lê o repositório baixa artefatos), **sem os alimentos do catálogo**, que podem ser importados de novo e pesariam nos 5 GB mensais de saída. Ensaiar uma restauração em banco local, reaplicar as exclusões (`cmd/privacy-restore`) e só então confiar na cópia. Falta o autor escolher o lugar.

## Lembretes no Android (P8)

- `flutter_local_notifications` linha 21/22, compatível com o Flutter 3.41 e o AGP 8.11 do projeto; a 23 pede versões mais novas.
- Pedir a permissão só quando a pessoa ligar um lembrete. Alarme inexato: pode atrasar até uma hora, e não pede acesso especial.
- Texto neutro na tela bloqueada ("Hora do seu registro"), sem peso, caloria ou treino.
- Samsung pode adormecer apps sem uso: não prometer pontualidade e reagendar ao abrir.
- Acompanhar o treino na notificação fica para depois da tela de treino (P6).

## Widget (P9)

`home_widget` 0.11, com o desenho em Kotlin. Sem números: o diário é cifrado, e copiar consumo para o widget criaria uma segunda cópia aberta, visível a quem olhar o celular.

## MiroFish (P14)

Simula pessoas reagindo a um **texto**. Não abre telas nem encontra erro de uso, exige chaves de dois serviços externos e custaria de US$ 5 a 10 por rodada (estimativa). Observar 5 a 8 pessoas fazendo três tarefas no app dá resposta melhor de graça.
