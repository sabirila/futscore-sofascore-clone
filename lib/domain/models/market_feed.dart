/// Situação de uma movimentação do mercado, deduzida do texto da manchete.
enum MarketMoveKind { done, negotiating, rumor, renewal, loan, other }

extension MarketMoveKindX on MarketMoveKind {
  String get label => switch (this) {
    MarketMoveKind.done => 'Fechado',
    MarketMoveKind.negotiating => 'Negociação',
    MarketMoveKind.rumor => 'Rumor',
    MarketMoveKind.renewal => 'Renovação',
    MarketMoveKind.loan => 'Empréstimo',
    MarketMoveKind.other => 'Outras',
  };
}

/// Notícia real do mercado da bola, publicada pela ESPN.
class MarketFeedItem {
  const MarketFeedItem({
    required this.id,
    required this.headline,
    required this.description,
    required this.kind,
    required this.clubNames,
    this.publishedAt,
    this.amountLabel,
    this.linkUrl,
  });

  final String id;
  final String headline;
  final String description;
  final MarketMoveKind kind;
  final List<String> clubNames;
  final DateTime? publishedAt;

  /// Valor citado no texto (ex.: "R$ 30 milhões"). Nunca é estimado.
  final String? amountLabel;
  final String? linkUrl;

  static final RegExp _market = RegExp(
    r'transfer[êe]nci|negocia|neg[óo]cio|contrata[çrdn]|contratou|refor[çc]o|'
    r'empr[ée]st(?:imo|ad)|mercado da bola|renova[çrdn]|renovou|renova\b|'
    r'proposta|janela|sondage|sondad|rescis|rescind|'
    r'acerto com|acerta com|acertou com|assina com|assinou com|anuncia a chegada',
    caseSensitive: false,
  );

  // Textos financeiros ou de seleção que usam as mesmas palavras.
  static final RegExp _notMarket = RegExp(
    r'janela fifa|t[ée]cnico|treinador|patroc[íi]n|or[çc]amento|'
    r'justi[çc]a|calote|d[íi]vida',
    caseSensitive: false,
  );

  static final RegExp _renewal =
      RegExp(r'renova|renovou|amplia(?:r)? (?:v[íi]nculo|contrato)',
          caseSensitive: false);
  static final RegExp _loan =
      RegExp(r'empr[ée]st(?:imo|ad)', caseSensitive: false);
  static final RegExp _denied = RegExp(
    r'\b(?:n[ãa]o|nega|negou|recusa|recusou|rejeita|rejeitou|descarta|descartou|desiste|desistiu|esfria|esfriou|esfriar|trava|travou|fracassa|fracassou)\b',
    caseSensitive: false,
  );
  static final RegExp _negotiating = RegExp(
    r'negocia|encaminh|proposta|avan[çc]a|ajusta|conversa|\btenta|perto de|'
    r'pr[óo]ximo de|oferece|quer contratar',
    caseSensitive: false,
  );
  static final RegExp _done = RegExp(
    r'anuncia|oficializa|confirma|apresenta(?:do)?\b|contratou|\bassina|'
    r'assinou|acerta com|acertou com|[ée] o novo refor[çc]o|fechad[oa]',
    caseSensitive: false,
  );
  static final RegExp _rumor = RegExp(
    r'interess|sond|monitora|\bmira\b|cobi[çc]a|especula|rumor|pode |'
    r'cogita|deseja|avalia|planeja|busca',
    caseSensitive: false,
  );
  static final RegExp _amount = RegExp(
    r'(R\$|US\$|€|£)\s?(\d{1,4}(?:[.,]\d{1,3})*)\s?'
    r'(milh(?:ões|ão|oes|ao)|mil|mi|bilh(?:ões|ão|oes|ao)|bi|M)(?![a-zà-ú])',
    caseSensitive: false,
  );

  static MarketMoveKind classify(String headline) {
    // Negativas ("clube nega acerto") nunca contam como negócio em curso.
    if (_denied.hasMatch(headline)) return MarketMoveKind.other;
    if (_renewal.hasMatch(headline)) return MarketMoveKind.renewal;
    if (_loan.hasMatch(headline)) return MarketMoveKind.loan;
    // Em andamento vem antes de "fechado": na dúvida, não confirma o negócio.
    if (_negotiating.hasMatch(headline)) return MarketMoveKind.negotiating;
    if (_rumor.hasMatch(headline)) return MarketMoveKind.rumor;
    if (_done.hasMatch(headline)) return MarketMoveKind.done;
    return MarketMoveKind.other;
  }

  static String? extractAmount(String text) {
    final match = _amount.firstMatch(text);
    if (match == null) return null;
    return '${match[1]!.toUpperCase()} ${match[2]} ${match[3]}';
  }

  /// Converte um artigo da ESPN; devolve `null` se não for sobre mercado.
  static MarketFeedItem? fromEspnArticle(Object? raw) {
    if (raw is! Map) return null;
    final headline = _text(raw['headline']);
    if (headline.isEmpty) return null;
    final description = _text(raw['description']);

    final links = raw['links'];
    final web = links is Map ? links['web'] : null;
    final href = web is Map ? _text(web['href']) : '';
    final uri = Uri.tryParse(href);
    final isHttps = uri != null && uri.scheme == 'https';

    // A seção oficial da ESPN vale mais do que as palavras da manchete.
    final inMarketSection = href.contains('/mercado-da-bola/');
    if (!inMarketSection &&
        (!_market.hasMatch(headline) || _notMarket.hasMatch(headline))) {
      return null;
    }

    final clubs = <String>{};
    final categories = raw['categories'];
    if (categories is List) {
      for (final category in categories) {
        if (category is! Map || category['type'] != 'team') continue;
        final name = _text(category['description']);
        if (name.isNotEmpty) clubs.add(name);
      }
    }

    final rawId = _text(raw['id']);
    return MarketFeedItem(
      id: rawId.isEmpty ? headline : rawId,
      headline: headline,
      description: description,
      kind: classify(headline),
      clubNames: List.unmodifiable(clubs),
      publishedAt: DateTime.tryParse(_text(raw['published'])),
      amountLabel: extractAmount(headline) ?? extractAmount(description),
      linkUrl: isHttps ? href : null,
    );
  }

  static String _text(Object? value) => value == null ? '' : '$value'.trim();

  /// Junta as notícias novas às atuais, sem repetir, da mais recente para a
  /// mais antiga.
  static List<MarketFeedItem> merge(
    List<MarketFeedItem> current,
    List<MarketFeedItem> incoming, {
    int limit = 80,
  }) {
    final byId = {for (final item in current) item.id: item};
    for (final item in incoming) {
      byId[item.id] = item;
    }
    final epoch = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final merged = byId.values.toList()
      ..sort(
        (a, b) =>
            (b.publishedAt ?? epoch).compareTo(a.publishedAt ?? epoch),
      );
    return merged.take(limit).toList();
  }
}

/// "agora", "há 5 min", "há 2 h", "há 3 d".
String relativeTimePtBr(DateTime? time, DateTime now) {
  if (time == null) return 'sem horário';
  final diff = now.difference(time);
  if (diff.inMinutes < 1) return 'agora';
  if (diff.inMinutes < 60) return 'há ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'há ${diff.inHours} h';
  return 'há ${diff.inDays} d';
}
