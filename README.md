# Xandão Score — Clone do SofaScore para Android (Transferências & Valor de Mercado)

Aplicativo Android desenvolvido em **Flutter (Dart)** inspirado no **SofaScore**, focado em **placar ao vivo**, **central de transferências do mercado da bola** e **evolução do valor de mercado de jogadores**, com integração a APIs reais de futebol e fallback offline completo.

## Funcionalidades

- **Mercado em tempo real:** notícias de transferências da ESPN, ge.globo, Gazeta Esportiva e Trivela, com busca, filtros por fonte e situação e link para a matéria. Pausa em segundo plano.
- **Jogos ao Vivo (estilo SofaScore):** filtro `AO VIVO`, seletor de dias (*Ontem / Hoje / Amanhã*), busca por time/competição e avanço de relógio ao vivo.
- **Detalhes da Partida:** gráfico de **Attack Momentum**, estatísticas comparativas (`xG`, posse, finalizações, escanteios), linha do tempo de eventos, **campo tático com escalações e notas SofaScore clicáveis** e H2H de valor dos elencos.
- **Central de Transferências:** resumo da janela em €, filtros (*Confirmada*, *Rumor*, *Empréstimo*, *Livre*), termômetro de probabilidade (%) para rumores, alerta de taxa vs. valor de mercado e simulador de transferências (base de demonstração).
- **Ranking & Evolução de Valor de Mercado:** ranking global e do Brasileirão com *sparklines*, comparador lado a lado com **Pentágono de Atributos SofaScore** (ATA, TEC, TAT, DEF, CRI) e gráfico interativo histórico no perfil do jogador.
- **Ligas & Favoritos:** tabelas de classificação com sequência de forma (`V/E/D`), valor dos elencos e monitoramento de atletas, jogos e clubes favoritos.

## Integração com APIs de Futebol em Tempo Real

O aplicativo integra **APIs gratuitas e atualizadas para o dia atual**, configuráveis pelo botão **API (nuvem)** no topo da tela, com fallback automático para a base offline caso não haja internet:

1. **ESPN Public Soccer API PT-BR (`?lang=pt&region=br` — Grátis, sem API key)**
   - **Jogos mundiais de qualquer data (`Ontem`, `Hoje`, `Amanhã` ou Calendário):** `site.api.espn.com/apis/site/v2/sports/soccer/all/scoreboard?dates=YYYYMMDD&lang=pt&region=br`
   - **Detalhes reais sob demanda (gols, cartões, estatísticas e escalações):** `site.api.espn.com/apis/site/v2/sports/soccer/all/summary?event={id}&lang=pt&region=br`
   - **Classificações reais:** `site.api.espn.com/apis/v2/sports/soccer/{league}/standings?lang=pt&region=br` (`bra.1`, `eng.1`, `esp.1`, `ita.1`, `ger.1`, `uefa.champions`)
   - **Plantão ao vivo do Mercado da Bola em português:** `site.api.espn.com/apis/site/v2/sports/soccer/all/news?lang=pt&region=br`
2. **TheSportsDB Public API (`v1/json/123` — Grátis, sem cadastro)**
   - **Busca global ao vivo de jogadores e histórico real de clubes/transferências:** `thesportsdb.com/api/v1/json/123/searchplayers.php` e `lookupformerteams.php` diretamente na aba **Valores**.
3. **API-Football v3 (`https://v3.football.api-sports.io`) — opcional com chave gratuita (100 req/dia)**
   - Crie sua chave gratuita em [api-football.com](https://www.api-football.com/) e insira no modal **Fonte de Dados** dentro do app ou passe na compilação:
     ```bash
     flutter run --dart-define=API_FOOTBALL_KEY=SUA_CHAVE_AQUI
     ```

> Os valores de mercado dos jogadores e a lista de negócios são uma base local de demonstração, sem atualização. Veja [AUDITORIA.md](AUDITORIA.md).

## Como Rodar e Compilar APK Android

```bash
# Instalar dependências
flutter pub get

# Rodar análise estática e testes
flutter analyze
flutter test

# Rodar em emulador ou celular Android
flutter run

# Gerar APK de produção
flutter build apk --release
```

O APK compilado será gerado em `build/app/outputs/flutter-apk/app-release.apk`.

## Arquitetura

```text
lib/
├── data/
│   ├── repositories/   # FootballRepository (merge API ao vivo + base local)
│   └── services/       # FootballApiService (HTTP) + MockFootballData
├── domain/
│   ├── models/         # Modelos imutáveis (Match, Player, Club...) e MarketFeedItem
│   └── services/       # LivePoller (atualização periódica)
└── ui/
    ├── core/           # Tema escuro SofaScore, badges e gráficos CustomPainter
    └── features/       # Matches, Transfers, MarketValue, Leagues, Favorites, Players, Shell
```
