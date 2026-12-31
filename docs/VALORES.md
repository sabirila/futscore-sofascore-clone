# Valores de mercado, fotos e escudos

## Valores (`data/valores.json`)

O app lê esta base de duas formas: a cópia que vai dentro do APK e a versão mais recente da `main`, baixada ao abrir (no máximo a cada 12 h). Atualizar o arquivo na `main` atualiza todos os aparelhos, sem novo APK.

```json
{
  "atualizadoEm": "2026-12-31",
  "fonte": "Transfermarkt, conforme divulgado pela imprensa",
  "jogadores": [
    {
      "id": "yamal",
      "nome": "Lamine Yamal",
      "busca": "Lamine Yamal",
      "valor": 250,
      "anterior": 200,
      "conferidoEm": "2026-12-23",
      "referencia": "https://..."
    }
  ]
}
```

| Campo | Significado |
|---|---|
| `id` | Identificador do jogador na base do app. |
| `busca` | Nome usado para procurar a foto. |
| `valor` | Valor em milhões de euros. Sem ele, o app mostra "não conferido". |
| `anterior` | Opcional. Valor conferido anterior; só com ele o app mostra variação. |
| `conferidoEm` | Data da publicação que informou o valor. |
| `referencia` | Link `https` da publicação. |

### Regras da atualização semanal
1. Só registrar valor encontrado em publicação datada que cite a fonte (Transfermarkt ou equivalente). Na dúvida, deixar sem `valor`.
2. Quando o valor mudar, mover o antigo para `anterior`.
3. Atualizar `atualizadoEm` sempre, mesmo sem mudanças.
4. Rodar `flutter test test/market_values_test.dart`, que valida o arquivo.

O SofaScore e o Transfermarkt não oferecem API pública, e o app não extrai dados das páginas deles. Os valores vêm do que a imprensa publica citando essas fontes.

## Escudos
Vêm da ESPN, junto com jogos e tabelas, e são carregados da internet. Clubes da base local recebem o escudo pelo nome depois da primeira sincronização. Sem conexão, aparece o escudo desenhado.

## Fotos
Vêm do cadastro de jogadores do TheSportsDB, consultado pelo nome (plano gratuito, 30 consultas por minuto). A foto só é aceita quando esporte, nome e clube conferem; caso contrário, ficam as iniciais. As imagens pertencem aos respectivos autores; para publicar o app em loja, confira os termos do TheSportsDB.
