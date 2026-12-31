# Auditoria do Xandão Score — 30/12/2026

## Corrigido

### Graves
| Problema | Correção |
|---|---|
| Sem internet, o app se dizia "API Conectada" e mostrava lista vazia: as falhas de rede eram engolidas. | A falha é propagada; o app mostra "Sem conexão" e mantém os jogos do mesmo dia ou volta à base local. |
| Dados inventados em jogos reais: pressão de ataque fixa, notas calculadas pelo número da camisa, forma "V E V V D" igual para todos os times e valor de elenco fixo (€ 480M/145M). | Removidos. O que a API não informa deixa de aparecer. |
| Atualizar o placar apagava gols, estatísticas e escalações da partida aberta. | Os detalhes já carregados são preservados. |
| O botão "+1 minuto" alterava o relógio de jogos reais. | Só existe na demonstração. |
| Champions aparecia como "League phase"; ligas eram trocadas por trechos do nome (ex.: Championship virava Premier League). | Liga identificada pelo ID da ESPN. |

### Médios
- Trocar de dia durante uma sincronização era ignorado e deixava o dia errado na tela.
- Só os 40 primeiros jogos do dia eram lidos (20 na API-Football), e a tabela parava no 20º time.
- Jogos adiados ou cancelados apareciam como "Encerrado 0 x 0".
- Um único jogo com formato inesperado derrubava a lista inteira.
- Clube ou liga desconhecidos recebiam o nome do primeiro da lista.
- Na API-Football, toda liga fora do mapa virava "Champions".
- Depois da meia-noite, "Hoje" continuava no dia anterior.
- O formulário de simulação podia estourar a tela em celulares pequenos.
- O CI tinha permissão de escrita sem precisar; agora tem só leitura e também roda em pull requests.

## Mercado em tempo real
A aba Mercado mostra só notícias reais de transferências, de quatro fontes:

| Fonte | Como é lida | Frequência |
|---|---|---|
| ESPN Brasil | API pública de notícias | 60 s |
| ge.globo | RSS de futebol (`pox.globo.com/rss/ge/futebol/`) | 5 min |
| Gazeta Esportiva | RSS da seção Mercado da bola | 5 min |
| Trivela | RSS geral, filtrado por categoria e palavras | 5 min |

- Busca por jogador, clube ou assunto, sem diferenciar acentos.
- Filtros por fonte e por situação, com contagem. Clubes mais citados em "Em alta".
- Notícias agrupadas por dia. Ao tocar, abre a matéria no site de origem.
- Cada fonte é independente: se uma cair, aparece um aviso no filtro dela e as outras continuam.
- O app guarda só manchete, resumo curto e link. O texto da matéria fica no site.
- Pausa em segundo plano. Em caso de falha, a espera dobra a cada tentativa, até 10 min.
- O simulador e os negócios da base local foram para uma tela separada, marcada como demonstração.

Para incluir outro site com RSS, acrescente-o em `lib/domain/models/market_source.dart`.

### Limites
- É consulta periódica, não envio instantâneo.
- A busca procura nas notícias já carregadas (as mais recentes de cada fonte), não no arquivo dos sites.
- A situação (Fechado, Rumor...) é deduzida da manchete por palavras-chave e pode errar.
- Feeds RSS podem mudar de endereço ou sair do ar sem aviso. O do ge.globo não pôde ser lido no ambiente de desenvolvimento; confira no celular se o filtro "ge.globo" traz notícias.
- A mesma negociação pode aparecer mais de uma vez, noticiada por sites diferentes.
- A base de jogadores (20 atletas e seus clubes) continua local. Os valores conferidos vêm de `data/valores.json`.

## Valores, fotos e escudos
- **Valores:** `data/valores.json` guarda valores conferidos em publicações datadas, com link. O app baixa a versão da `main` ao abrir. Jogadores sem valor conferido aparecem como "não conferido".
- **Escudos oficiais:** carregados da ESPN; o escudo desenhado fica como reserva.
- **Fotos:** cadastro do TheSportsDB, aceitas só quando nome e clube conferem.
- Detalhes e regras da atualização semanal em [docs/VALORES.md](docs/VALORES.md).

## Pendente, em ordem de prioridade
1. **Assinatura do APK.** O projeto e o CI estão prontos. Falta criar a chave e cadastrar os Secrets, conforme [docs/ASSINATURA.md](docs/ASSINATURA.md). Até lá, o CI usa uma chave de teste.
2. **Fonte de valores e transferências.** API-Football (transferências, com chave) ou um provedor pago como Sportmonks ou Sportradar.
3. **Marca e termos de uso.** "SofaScore" aparece em telas, código e README, inclusive em notas que não vêm do SofaScore. A API da ESPN não é documentada nem tem garantia de continuidade. Revise antes de publicar em loja.
4. **Favoritos e chave de API se perdem ao fechar o app.** Usar `shared_preferences` e `flutter_secure_storage`.
5. **Chave via `--dart-define` fica dentro do APK** e pode ser extraída. Para distribuir, use um servidor intermediário.
6. **Notificações com o app fechado** exigem servidor e Firebase.
7. **Desempenho:** um único ViewModel redesenha todas as abas a cada atualização. Separar por aba.
8. **Pontos perdidos em tribunal** não são descontados: a tabela calcula vitórias x 3 + empates.

## Verificação
- O workflow do GitHub executou `flutter analyze`, `flutter test` e a geração do APK no pull request #1, sem falhas.
- O painel do mercado foi executado no DartPad com notícias reais da ESPN.
- Falta testar em um celular Android.
