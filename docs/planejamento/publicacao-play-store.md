# Publicar na Google Play (P20)

Páginas oficiais consultadas em 29/12/2026. Reconferir no Console ao enviar. Complementa o [checklist de lançamento](checklist-incremento-lancamento.md).

## Bloqueios

| O que falta | Quem | Observação |
|---|---|---|
| Nome definitivo do pacote (hoje `com.example.trainforge`) | Autor escolhe, time troca | É permanente. Trocar cria **outro app**: quem usa o APK atual não atualiza por cima e perde peso, medidas e fotos do aparelho. Decidir antes de mais gente instalar. A recusa de `com.example` é muito relatada, mas não achei página oficial |
| Conta de desenvolvedor | Autor | US$ 25 uma vez, identidade e aparelho Android ([ajuda](https://support.google.com/googleplay/android-developer/answer/6112435)) |
| Confirmar tipo de conta **antes de pagar** | Autor | Apps de saúde como os médicos pedem conta de organização; fitness e nutrição não são citados ([ajuda](https://support.google.com/googleplay/android-developer/answer/13634885)) |
| Teste fechado | Autor | Conta pessoal nova: 12 testadores por 14 dias seguidos ([ajuda](https://support.google.com/googleplay/android-developer/answer/14151465)). Chamar 15 ou mais |
| Página web para pedir exclusão | Time escreve, autor publica | Obrigatória mesmo com exclusão no app ([ajuda](https://support.google.com/googleplay/android-developer/answer/13327111)) |
| Política em página pública própria | Time, advogado | Usar a [versão 1.1](politica-1.1-rascunho.md) |
| Arquivo AAB | Time | Hoje o preparo gera só APK |
| Impressão da chave da Play no Google Cloud | Autor | Sem ela o login Google falha na versão da loja ([ajuda](https://support.google.com/googleplay/android-developer/answer/9842756)) |

## Declarações

- **Saúde** ([ajuda](https://support.google.com/googleplay/android-developer/answer/14738291)): atividade física, nutrição e peso. Avaliar reabilitação, por causa das sessões de prevenção de quedas. Vale já no teste fechado.
- **Segurança dos dados** ([ajuda](https://support.google.com/googleplay/android-developer/answer/10787469)): nome, e-mail, identificador, refeições e treinos, fotos de rótulo, diagnóstico do leitor de código. O que fica só no aparelho não entra.
- **Público-alvo** ([ajuda](https://support.google.com/googleplay/android-developer/answer/9867159)): o mais simples é declarar e exigir 18+. Decisão do autor.
- **Ficha:** dizer que não é dispositivo médico e orientar a procurar um profissional.

## Já atende

API alvo 36, tamanho (APK de 157 MB; aviso só acima de 200), permissões essenciais, exclusão dentro do app e login de terceiros. Páginas de 16 KB: conferidas na 0.5.4; repetir no AAB antes de 01/02/2027.

## Ordem sugerida

1. Autor escolhe o pacote e a idade mínima. 2. Time troca o pacote, gera o AAB e escreve as páginas. 3. Autor confirma o tipo de conta e paga. 4. Teste interno com login Google. 5. Teste fechado. 6. Produção.

O link do APK continua funcionando no Brasil hoje. A verificação de desenvolvedor do Android se amplia em 2027 ([Android](https://developer.android.com/developer-verification/guides/faq)); ter a conta da Play resolve.
