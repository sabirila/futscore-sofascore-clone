enum MarketSourceFormat { espnJson, rss }

/// Site de onde o app lê notícias do mercado da bola.
class MarketSource {
  const MarketSource({
    required this.id,
    required this.name,
    required this.format,
    required this.urls,
    this.fallbackUrls = const [],
    this.allItemsAreMarket = false,
    this.minInterval = Duration.zero,
  });

  final String id;
  final String name;
  final MarketSourceFormat format;
  final List<String> urls;

  /// Usadas somente se todas as [urls] falharem.
  final List<String> fallbackUrls;

  /// O endereço já é uma seção só de mercado: dispensa o filtro por palavras.
  final bool allItemsAreMarket;

  /// Intervalo mínimo entre consultas automáticas. Os feeds RSS são grandes
  /// (centenas de KB), então não são baixados a cada minuto.
  final Duration minInterval;

  static const _espnBase =
      'https://site.api.espn.com/apis/site/v2/sports/soccer';

  static const espn = MarketSource(
    id: 'espn',
    name: 'ESPN',
    format: MarketSourceFormat.espnJson,
    urls: [
      '$_espnBase/all/news?lang=pt&region=br&limit=50',
      '$_espnBase/bra.1/news?lang=pt&region=br&limit=30',
    ],
  );

  static const ge = MarketSource(
    id: 'ge',
    name: 'ge.globo',
    format: MarketSourceFormat.rss,
    urls: ['https://pox.globo.com/rss/ge/futebol/'],
    fallbackUrls: ['https://pox.globo.com/rss/ge/'],
    minInterval: Duration(minutes: 5),
  );

  static const gazeta = MarketSource(
    id: 'gazeta',
    name: 'Gazeta Esportiva',
    format: MarketSourceFormat.rss,
    urls: ['https://www.gazetaesportiva.com/tag/mercado-da-bola/feed/'],
    allItemsAreMarket: true,
    minInterval: Duration(minutes: 5),
  );

  static const trivela = MarketSource(
    id: 'trivela',
    name: 'Trivela',
    format: MarketSourceFormat.rss,
    urls: ['https://trivela.com.br/feed/'],
    minInterval: Duration(minutes: 5),
  );

  /// Para incluir outro site, basta acrescentá-lo aqui.
  static const all = [espn, ge, gazeta, trivela];

  static MarketSource? byId(String id) {
    for (final source in all) {
      if (source.id == id) return source;
    }
    return null;
  }
}

/// Resultado da última consulta a uma fonte.
class MarketSourceStatus {
  const MarketSourceStatus({required this.failed, required this.checkedAt});

  final bool failed;
  final DateTime checkedAt;
}
