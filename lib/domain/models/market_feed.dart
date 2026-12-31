import 'package:sofascore_clone/domain/models/market_source.dart';
import 'package:sofascore_clone/domain/services/rss_parser.dart';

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

/// Notícia real do mercado da bola, vinda de uma das [MarketSource].
class MarketFeedItem {
  const MarketFeedItem({
    required this.id,
    required this.headline,
    required this.description,
    required this.kind,
    required this.clubNames,
    this.sourceId = 'espn',
    this.publishedAt,
    this.amountLabel,
    this.linkUrl,
  });

  final String id;
  final String sourceId;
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
    r'justi[çc]a|calote|d[íi]vida|\bnba\b|\bnfl\b|\bufc\b|v[ôo]lei|basquete|'
    r'f[óo]rmula 1|t[êe]nis',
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

  static final RegExp _marketCategory = RegExp(
    r'mercado da bola|transfer[êe]ncia|contrata[çc]',
    caseSensitive: false,
  );

  // Nomes ambíguos (Vitória, Sport, Inter) ficam de fora de propósito.
  static const _knownClubs = [
    'Flamengo', 'Palmeiras', 'Corinthians', 'São Paulo', 'Santos', 'Grêmio',
    'Internacional', 'Atlético-MG', 'Cruzeiro', 'Botafogo', 'Fluminense',
    'Vasco', 'Bahia', 'Fortaleza', 'Ceará', 'Athletico', 'Coritiba',
    'Bragantino', 'Mirassol', 'Juventude', 'Chapecoense', 'Remo', 'Goiás',
    'Real Madrid', 'Barcelona', 'Atlético de Madrid', 'Manchester City',
    'Manchester United', 'Liverpool', 'Arsenal', 'Chelsea', 'Tottenham',
    'Newcastle', 'Aston Villa', 'PSG', 'Bayern', 'Borussia Dortmund',
    'Juventus', 'Milan', 'Inter de Milão', 'Napoli', 'Roma', 'Benfica',
    'Ajax', 'Al-Hilal', 'Al-Nassr', 'Inter Miami',
    'River Plate', 'Boca Juniors',
  ];

  static final Map<String, RegExp> _clubPatterns = {
    for (final club in _knownClubs)
      club: RegExp(
        '(?<![A-Za-zÀ-ÿ])${RegExp.escape(club)}(?![A-Za-zÀ-ÿ])',
      ),
  };

  /// Clubes conhecidos citados no texto, na ordem em que aparecem.
  static List<String> findClubs(String text) {
    final found = <(int, String)>[];
    for (final entry in _clubPatterns.entries) {
      final index = text.indexOf(entry.value);
      if (index >= 0) found.add((index, entry.key));
    }
    found.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final club in found) club.$2];
  }

  static bool isMarketHeadline(String headline) =>
      _market.hasMatch(headline) && !_notMarket.hasMatch(headline);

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
    if (!inMarketSection && !isMarketHeadline(headline)) return null;

    final clubs = <String>{...findClubs(headline)};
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

  /// Converte um item de RSS; devolve `null` se não for sobre mercado.
  static MarketFeedItem? fromRss(RssItem item, MarketSource source) {
    final headline = item.title;
    if (headline.isEmpty) return null;
    final isMarket = source.allItemsAreMarket ||
        item.categories.any(_marketCategory.hasMatch) ||
        isMarketHeadline(headline);
    if (!isMarket) return null;

    final uri = Uri.tryParse(item.link);
    final isHttps = uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
    return MarketFeedItem(
      id: '${source.id}:${isHttps ? item.link : headline}',
      sourceId: source.id,
      headline: headline,
      description: item.summary,
      kind: classify(headline),
      clubNames: List.unmodifiable(findClubs(headline)),
      publishedAt: item.date,
      amountLabel: extractAmount(headline) ?? extractAmount(item.summary),
      linkUrl: isHttps ? item.link : null,
    );
  }

  /// Texto usado na busca, sem acentos e em minúsculas.
  String get searchText =>
      foldText('$headline $description ${clubNames.join(' ')}');

  static String _text(Object? value) => value == null ? '' : '$value'.trim();

  /// Junta as notícias novas às atuais, sem repetir, da mais recente para a
  /// mais antiga.
  static List<MarketFeedItem> merge(
    List<MarketFeedItem> current,
    List<MarketFeedItem> incoming, {
    int limit = 200,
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

const _accented = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
const _plain = 'aaaaaeeeeiiiiooooouuuucn';

/// Minúsculas e sem acentos, para comparar textos de busca.
String foldText(String text) {
  final buffer = StringBuffer();
  for (final char in text.toLowerCase().split('')) {
    final index = _accented.indexOf(char);
    buffer.write(index < 0 ? char : _plain[index]);
  }
  return buffer.toString();
}

/// "Hoje", "Ontem", "Esta semana" ou "Mais antigas".
String dayGroupPtBr(DateTime? time, DateTime now) {
  if (time == null) return 'Mais antigas';
  final local = time.toLocal();
  final days = DateTime.utc(now.year, now.month, now.day)
      .difference(DateTime.utc(local.year, local.month, local.day))
      .inDays;
  if (days <= 0) return 'Hoje';
  if (days == 1) return 'Ontem';
  return days < 7 ? 'Esta semana' : 'Mais antigas';
}
