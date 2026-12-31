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
- Notícias da ESPN Brasil a cada 60 s, com clubes citados, valor citado e situação.
- Placar a cada 30 s com jogo ao vivo, ou a cada 5 min sem jogo. Na API-Football, a cada 15 min, pelo limite de 100 consultas por dia.
- Detalhes da partida aberta a cada 30 s, se estiver ao vivo.
- Pausa em segundo plano. Em caso de falha, a espera dobra a cada tentativa, até 10 min.
- Selo de novidades na aba Mercado, filtros, pausar/retomar e atualização manual.

### Limites
- É consulta periódica, não envio instantâneo: a ESPN não oferece esse recurso publicamente.
- A situação (Fechado, Rumor...) é deduzida da manchete por palavras-chave e pode errar.
- **Valores de mercado dos jogadores e a lista de negócios continuam sendo base local.** Não há API gratuita e oficial para isso. As telas agora avisam.

## Pendente, em ordem de prioridade
1. **Assinatura do APK.** A versão release usa a chave de debug. Cada build no GitHub gera uma chave nova, então o celular recusa atualizar por cima. Crie uma keystore e guarde nos Secrets do repositório.
2. **Fonte de valores e transferências.** API-Football (transferências, com chave) ou um provedor pago como Sportmonks ou Sportradar.
3. **Marca e termos de uso.** "SofaScore" aparece em telas, código e README, inclusive em notas que não vêm do SofaScore. A API da ESPN não é documentada nem tem garantia de continuidade. Revise antes de publicar em loja.
4. **Favoritos e chave de API se perdem ao fechar o app.** Usar `shared_preferences` e `flutter_secure_storage`.
5. **Chave via `--dart-define` fica dentro do APK** e pode ser extraída. Para distribuir, use um servidor intermediário.
6. **Notificações com o app fechado** exigem servidor e Firebase.
7. **Desempenho:** um único ViewModel redesenha todas as abas a cada atualização. Separar por aba.
8. **Pontos perdidos em tribunal** não são descontados: a tabela calcula vitórias x 3 + empates.

## Verificação
- Compilado e executado no DartPad (Flutter 3.50.3, Dart 3.14.3): leitura das notícias, agendador e painel, com notícias reais e 17 de 17 verificações aprovadas. Depois disso, foram feitos dois ajustes pequenos: largura do cartão e negociações que "esfriaram".
- **Não executado:** `flutter analyze`, `flutter test` e a geração do APK do projeto completo, porque o SDK do Flutter não estava disponível no ambiente. O workflow do GitHub executa os três a cada push na `main`.
