import 'dart:convert';

/// Item de um feed RSS 2.0, já sem HTML.
class RssItem {
  const RssItem({
    required this.title,
    required this.link,
    required this.summary,
    required this.categories,
    this.date,
  });

  final String title;
  final String link;

  /// Resumo curto. O texto completo da matéria nunca é guardado.
  final String summary;
  final List<String> categories;
  final DateTime? date;
}

const _summaryLimit = 180;

final _itemPattern = RegExp(r'<item[\s>][\s\S]*?</item>', caseSensitive: false);
final _fullContent = RegExp(
  r'<content:encoded[\s\S]*?</content:encoded>',
  caseSensitive: false,
);
final _title = _tag('title');
final _link = _tag('link');
final _description = _tag('description');
final _pubDate = _tag('pubDate');
final _dcDate = _tag('dc:date');
final _category = _tag('category');
final _cdata = RegExp(r'<!\[CDATA\[([\s\S]*?)\]\]>');
final _htmlTag = RegExp(r'<[^>]+>');
final _spaces = RegExp(r'\s+');
final _entity = RegExp(r'&(#x?[0-9a-fA-F]+|[a-zA-Z]+);');
final _rfc822 = RegExp(
  r'(\d{1,2})\s+([A-Za-z]{3})[a-z]*\s+(\d{4})\s+(\d{1,2}):(\d{2})(?::(\d{2}))?'
  r'\s*([+-]\d{2}:?\d{2}|[A-Z]{1,4})?',
);

RegExp _tag(String name) => RegExp(
  '<$name(?:\\s[^>]*)?>([\\s\\S]*?)</$name>',
  caseSensitive: false,
);

const _months = {
  'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
  'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
};

const _namedEntities = {
  'amp': '&', 'lt': '<', 'gt': '>', 'quot': '"', 'apos': "'", 'nbsp': ' ',
  'aacute': 'á', 'eacute': 'é', 'iacute': 'í', 'oacute': 'ó', 'uacute': 'ú',
  'Aacute': 'Á', 'Eacute': 'É', 'Iacute': 'Í', 'Oacute': 'Ó', 'Uacute': 'Ú',
  'atilde': 'ã', 'otilde': 'õ', 'Atilde': 'Ã', 'Otilde': 'Õ',
  'acirc': 'â', 'ecirc': 'ê', 'ocirc': 'ô', 'Acirc': 'Â', 'Ecirc': 'Ê',
  'Ocirc': 'Ô', 'agrave': 'à', 'Agrave': 'À', 'ccedil': 'ç', 'Ccedil': 'Ç',
  'ndash': '–', 'mdash': '—', 'hellip': '…', 'lsquo': '‘', 'rsquo': '’',
  'ldquo': '“', 'rdquo': '”',
};

/// Converte os bytes do feed em texto, respeitando a codificação declarada.
String decodeFeedBytes(List<int> bytes) {
  final head = latin1.decode(bytes.take(200).toList()).toLowerCase();
  final isLatin = RegExp(
    r'encoding=.(iso-8859-1|latin-?1|windows-1252)',
  ).hasMatch(head);
  return isLatin ? latin1.decode(bytes) : utf8.decode(bytes, allowMalformed: true);
}

/// Lê um feed RSS 2.0. Devolve `null` se o texto não for um feed.
List<RssItem>? parseRss(String xml) {
  if (!xml.contains('<rss') && !xml.contains('<channel')) return null;
  final items = <RssItem>[];
  for (final match in _itemPattern.allMatches(xml)) {
    final block = match.group(0)!.replaceAll(_fullContent, '');
    final title = cleanFeedText(_title.firstMatch(block)?.group(1));
    if (title.isEmpty) continue;
    final summary = cleanFeedText(_description.firstMatch(block)?.group(1));
    final date = _pubDate.firstMatch(block)?.group(1) ??
        _dcDate.firstMatch(block)?.group(1);
    items.add(
      RssItem(
        title: title,
        link: cleanFeedText(_link.firstMatch(block)?.group(1)),
        summary: _shorten(summary),
        categories: [
          for (final c in _category.allMatches(block))
            cleanFeedText(c.group(1)),
        ],
        date: parseFeedDate(date),
      ),
    );
  }
  return items;
}

/// Remove CDATA, marcações HTML e entidades.
String cleanFeedText(String? raw) {
  if (raw == null) return '';
  var text = raw.replaceAllMapped(_cdata, (m) => m.group(1)!);
  text = _decodeEntities(text).replaceAll(_htmlTag, ' ');
  return _decodeEntities(text).replaceAll(_spaces, ' ').trim();
}

String _decodeEntities(String text) => text.replaceAllMapped(_entity, (m) {
  final code = m.group(1)!;
  if (!code.startsWith('#')) return _namedEntities[code] ?? m.group(0)!;
  final isHex = code.length > 1 && (code[1] == 'x' || code[1] == 'X');
  final value = int.tryParse(
    code.substring(isHex ? 2 : 1),
    radix: isHex ? 16 : 10,
  );
  if (value == null || value <= 0 || value > 0x10FFFF) return m.group(0)!;
  return String.fromCharCode(value);
});

String _shorten(String text) {
  if (text.length <= _summaryLimit) return text;
  final cut = text.substring(0, _summaryLimit);
  final lastSpace = cut.lastIndexOf(' ');
  return '${cut.substring(0, lastSpace > 100 ? lastSpace : _summaryLimit)}…';
}

/// Aceita datas RFC 822 ("Thu, 31 Dec 2026 14:19:45 +0000") e ISO 8601.
DateTime? parseFeedDate(String? raw) {
  if (raw == null) return null;
  final text = raw.trim();
  final m = _rfc822.firstMatch(text);
  if (m == null) return DateTime.tryParse(text)?.toUtc();
  final month = _months[m.group(2)!.toLowerCase()];
  if (month == null) return null;
  var date = DateTime.utc(
    int.parse(m.group(3)!),
    month,
    int.parse(m.group(1)!),
    int.parse(m.group(4)!),
    int.parse(m.group(5)!),
    int.parse(m.group(6) ?? '0'),
  );
  final zone = m.group(7);
  if (zone != null && (zone.startsWith('+') || zone.startsWith('-'))) {
    final digits = zone.substring(1).replaceAll(':', '');
    final offset = Duration(
      hours: int.parse(digits.substring(0, 2)),
      minutes: int.parse(digits.substring(2)),
    );
    date = zone.startsWith('+') ? date.subtract(offset) : date.add(offset);
  }
  return date;
}
