import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sofascore_clone/data/repositories/football_repository.dart';
import 'package:sofascore_clone/data/services/football_api_service.dart';
import 'package:sofascore_clone/domain/models/market_feed.dart';
import 'package:sofascore_clone/domain/models/market_source.dart';
import 'package:sofascore_clone/domain/services/rss_parser.dart';
import 'package:sofascore_clone/main.dart';
import 'package:sofascore_clone/domain/services/live_poller.dart';
import 'package:sofascore_clone/ui/features/shell/view_models/app_view_model.dart';

Map<String, Object?> article(
  String id,
  String headline, {
  String published = '2026-12-31T00:42:46Z',
  String section = 'mercado-da-bola',
}) => {
  'id': id,
  'headline': headline,
  'published': published,
  'links': {
    'web': {'href': 'https://www.espn.com.br/futebol/$section/artigo/_/id/$id'},
  },
  'categories': [
    {'type': 'league', 'description': 'Futebol'},
    {'type': 'team', 'description': 'Bahia', 'teamId': 9967},
  ],
};

http.Response json(Object body) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  200,
);

AppViewModel vmWith(MockClientHandler handler) => AppViewModel(
  repository: FootballRepository(
    apiService: FootballApiService(client: MockClient(handler)),
  ),
);

// Mesmo formato dos feeds reais: título com e sem CDATA, datas RFC 822.
const sampleRss = '''<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0"><channel><title>Feed</title>
<item>
  <title>Grêmio anuncia contratação de Melk &amp; renova com zagueiro</title>
  <link>https://exemplo.com/gremio-melk/</link>
  <pubDate>Thu, 31 Dec 2026 14:19:45 +0000</pubDate>
  <category><![CDATA[Mercado da bola]]></category>
  <description><![CDATA[<p>Atacante chega por <b>R\$ 12 milhões</b>.</p>]]></description>
  <content:encoded><![CDATA[<title>falso</title> texto completo]]></content:encoded>
</item>
<item>
  <guid>https://exemplo.com/psg/</guid>
  <link>https://exemplo.com/psg/</link>
  <pubDate>Thu, 31 Dec 2026 11:00:00 -0300</pubDate>
  <title><![CDATA[PSG busca reforço ofensivo na janela de inverno]]></title>
  <category><![CDATA[Futebol francês]]></category>
</item>
<item>
  <title>Time vence clássico por 2 a 0</title>
  <link>https://exemplo.com/classico/</link>
  <pubDate>Wed, 30 Dec 2026 22:00:00 GMT</pubDate>
  <category>Futebol</category>
</item>
</channel></rss>''';

void main() {
  group('RSS', () {
    test('lê título, link, data, categorias e resumo sem HTML', () {
      final items = parseRss(sampleRss)!;
      expect(items.length, 3);
      expect(
        items[0].title,
        'Grêmio anuncia contratação de Melk & renova com zagueiro',
      );
      expect(items[0].link, 'https://exemplo.com/gremio-melk/');
      expect(items[0].date, DateTime.utc(2026, 12, 31, 14, 19, 45));
      expect(items[0].categories, ['Mercado da bola']);
      expect(items[0].summary, 'Atacante chega por R\$ 12 milhões .');
      expect(items[1].title, 'PSG busca reforço ofensivo na janela de inverno');
      // 11h em -03:00 equivale a 14h UTC.
      expect(items[1].date, DateTime.utc(2026, 12, 31, 14));
      expect(items[2].date, DateTime.utc(2026, 12, 30, 22));
    });

    test('recusa o que não é feed e respeita latin1', () {
      expect(parseRss('{"articles": []}'), isNull);
      expect(parseRss('<html><body>erro</body></html>'), isNull);
      final latin = [
        ...'<?xml version="1.0" encoding="ISO-8859-1"?><rss><channel><item>'
            '<title>Contrata'.codeUnits,
        0xE7, 0xE3, // "çã" em latin1
        ...'o</title></item></channel></rss>'.codeUnits,
      ];
      expect(parseRss(decodeFeedBytes(latin))!.single.title, 'Contratação');
    });

    test('filtra só notícias de mercado e identifica clube e valor', () {
      final items = parseRss(sampleRss)!;
      final news = [
        for (final item in items)
          ?MarketFeedItem.fromRss(item, MarketSource.trivela),
      ];
      expect(news.length, 2);
      expect(news[0].sourceId, 'trivela');
      expect(news[0].id, 'trivela:https://exemplo.com/gremio-melk/');
      expect(news[0].clubNames, ['Grêmio']);
      expect(news[0].amountLabel, 'R\$ 12 milhões');
      expect(news[0].kind, MarketMoveKind.renewal);
      expect(news[1].clubNames, ['PSG']);
      // Em seção só de mercado, tudo entra.
      expect(
        items.map((i) => MarketFeedItem.fromRss(i, MarketSource.gazeta)).nonNulls,
        hasLength(3),
      );
    });

    test('nomes de clube não casam dentro de outras palavras', () {
      expect(MarketFeedItem.findClubs('Romarinho chega ao Ceará'), ['Ceará']);
      expect(
        MarketFeedItem.findClubs('São Paulo vende ao Real Madrid'),
        ['São Paulo', 'Real Madrid'],
      );
    });
  });

  group('MarketFeedItem', () {
    test('lê artigo real da ESPN: valor, clubes e situação', () {
      final item = MarketFeedItem.fromEspnArticle(
        article(
          '1',
          'Bahia e Inter ajustam pagamento e encaminham negócio envolvendo '
              'Bruno Gomes por R\$ 30 milhões; veja detalhes',
        ),
      )!;
      expect(item.kind, MarketMoveKind.negotiating);
      expect(item.amountLabel, 'R\$ 30 milhões');
      expect(item.clubNames, ['Bahia']);
      expect(item.publishedAt, DateTime.utc(2026, 12, 31, 0, 42, 46));
    });

    test('ignora jogos e finanças fora da seção de mercado', () {
      for (final headline in [
        'Chiesa desencanta, Liverpool vira e goleia o Aston Villa',
        'Clube diz à Justiça que fez empréstimos após levar calote',
        'Yuri Alberto desfalca o Corinthians contra Botafogo',
      ]) {
        expect(
          MarketFeedItem.fromEspnArticle(
            article('2', headline, section: 'brasileirao'),
          ),
          isNull,
          reason: headline,
        );
      }
    });

    test('não marca como fechado o que foi negado ou está em andamento', () {
      expect(
        MarketFeedItem.classify('Santos nega acerto com atacante'),
        MarketMoveKind.other,
      );
      expect(
        MarketFeedItem.classify('Atacante volta após negociação esfriar'),
        MarketMoveKind.other,
      );
      expect(
        MarketFeedItem.classify('Vasco confirma proposta por volante'),
        MarketMoveKind.negotiating,
      );
      expect(
        MarketFeedItem.classify('Destaque confirma acerto com o Grêmio'),
        MarketMoveKind.done,
      );
      expect(
        MarketFeedItem.classify('Palmeiras e Giay têm acordo por renovação'),
        MarketMoveKind.renewal,
      );
    });

    test('merge não repete e ordena da mais recente para a mais antiga', () {
      final old = MarketFeedItem.fromEspnArticle(
        article('1', 'Proposta A', published: '2026-12-30T10:00:00Z'),
      )!;
      final recent = MarketFeedItem.fromEspnArticle(
        article('2', 'Proposta B', published: '2026-12-31T10:00:00Z'),
      )!;
      final merged = MarketFeedItem.merge([old], [recent, old]);
      expect(merged.map((i) => i.id), ['2', '1']);
    });
  });

  group('LivePoller', () {
    test('não sobrepõe execuções e aumenta a espera após falhas', () async {
      var calls = 0;
      var succeed = false;
      final gate = Completer<void>();
      final poller = LivePoller(
        interval: () => const Duration(seconds: 60),
        task: () async {
          calls++;
          if (calls == 1) await gate.future;
          return succeed;
        },
      );
      final first = poller.runNow();
      final second = poller.runNow();
      gate.complete();
      await Future.wait([first, second]);
      expect(calls, 1);
      expect(poller.nextDelay, const Duration(seconds: 120));
      await poller.runNow();
      expect(poller.nextDelay, const Duration(seconds: 240));
      succeed = true;
      await poller.runNow();
      expect(poller.nextDelay, const Duration(seconds: 60));
    });

    testWidgets('repete no intervalo e para quando solicitado', (tester) async {
      var calls = 0;
      final poller = LivePoller(
        interval: () => const Duration(seconds: 60),
        task: () async {
          calls++;
          return true;
        },
      )..start();
      await tester.pump();
      expect(calls, 1);
      await tester.pump(const Duration(seconds: 60));
      expect(calls, 2);
      poller.stop();
      await tester.pump(const Duration(minutes: 5));
      expect(calls, 2);
    });
  });

  group('AppViewModel em tempo real', () {
    test('junta várias fontes; busca e filtros funcionam', () async {
      final vm = vmWith((request) async {
        if (request.url.host == 'site.api.espn.com') {
          return json({
            'articles': [article('1', 'Proposta do Flamengo por meia')],
          });
        }
        if (request.url.host == 'trivela.com.br') {
          return http.Response.bytes(utf8.encode(sampleRss), 200);
        }
        return http.Response('fora do ar', 503);
      });
      await vm.refreshMarket();

      expect(vm.marketFailed, isFalse);
      expect(vm.marketFeed.length, 3);
      expect(vm.marketSourceCount('trivela'), 2);
      expect(vm.marketSourceStatus('espn')!.failed, isFalse);
      expect(vm.marketSourceStatus('ge')!.failed, isTrue);
      expect(vm.trendingMarketClubs, containsAll(['Flamengo', 'Grêmio', 'PSG']));

      vm.setMarketNewsQuery('gremio CONTRATACAO');
      expect(vm.filteredMarketFeed.single.clubNames, ['Grêmio']);
      vm.setMarketNewsQuery('');

      vm.setMarketSourceFilter('espn');
      expect(vm.filteredMarketFeed.single.id, '1');
      expect(vm.marketKindCounts, {MarketMoveKind.negotiating: 1});
      vm.setMarketSourceFilter(null);

      vm.setMarketKindFilter(MarketMoveKind.rumor);
      expect(vm.filteredMarketFeed.single.clubNames, ['PSG']);
    });

    testWidgets('aba Mercado lista as notícias e abre os detalhes', (
      tester,
    ) async {
      final vm = vmWith((request) async {
        if (request.url.host == 'trivela.com.br') {
          return http.Response.bytes(utf8.encode(sampleRss), 200);
        }
        return json({
          'articles': [article('1', 'Proposta do Flamengo por meia')],
        });
      });
      await tester.runAsync(vm.refreshMarket);
      await tester.pumpWidget(
        XandaoScoreApp(viewModel: vm, autoSyncOnStart: false),
      );
      await tester.tap(find.text('Mercado'));
      await tester.pumpAndSettle();

      const headline = 'Grêmio anuncia contratação de Melk & renova com zagueiro';
      expect(find.text('Trivela 2'), findsOneWidget);
      expect(find.text('ESPN 1'), findsOneWidget);
      expect(find.text(headline), findsOneWidget);

      await tester.tap(find.text(headline));
      await tester.pumpAndSettle();
      expect(find.text('Abrir em Trivela'), findsOneWidget);
      expect(find.text('Copiar link'), findsOneWidget);
    });

    test('feed que não mudou (304) mantém as notícias', () async {
      var calls = 0;
      final vm = vmWith((request) async {
        if (request.url.host != 'trivela.com.br') {
          return http.Response('', 503);
        }
        calls++;
        if (request.headers['If-None-Match'] == '"v1"') {
          return http.Response('', 304);
        }
        return http.Response.bytes(
          utf8.encode(sampleRss),
          200,
          headers: {'etag': '"v1"'},
        );
      });
      await vm.refreshMarket();
      await vm.refreshMarket();
      expect(calls, 2);
      expect(vm.marketFeed.length, 2);
      expect(vm.marketSourceStatus('trivela')!.failed, isFalse);
    });

    test('conta só as novidades e zera ao abrir o Mercado', () async {
      var articles = [article('1', 'Proposta A')];
      final vm = vmWith((_) async => json({'articles': articles}));
      await vm.refreshMarket();
      expect(vm.unseenMarketCount, 0);

      articles = [...articles, article('2', 'Proposta B')];
      await vm.refreshMarket();
      expect(vm.marketFeed.length, 2);
      expect(vm.unseenMarketCount, 1);

      vm.setTab(1);
      expect(vm.unseenMarketCount, 0);
    });

    test('sem internet: mantém as notícias e não se diz conectado', () async {
      var online = true;
      final vm = vmWith((_) async {
        if (!online) throw http.ClientException('offline');
        return json({
          'articles': [article('1', 'Proposta A')],
        });
      });
      await vm.refreshMarket();
      online = false;
      await vm.refreshMarket();
      expect(vm.marketFailed, isTrue);
      expect(vm.marketFeed.length, 1);

      await vm.syncFromApi();
      expect(vm.isApiConnected, isFalse);
      expect(vm.hasRemoteMatches, isFalse);
      expect(vm.allMatches, isNotEmpty);
    });

    test('trocar de dia durante a sincronização busca o novo dia', () async {
      final dates = <String?>[];
      final gate = Completer<void>();
      final vm = vmWith((request) async {
        dates.add(request.url.queryParameters['dates']);
        if (dates.length == 1) await gate.future;
        return json({'events': <Object?>[]});
      });
      final sync = vm.syncFromApi(includeStandings: false);
      vm.setDayOffset(1);
      gate.complete();
      await sync;
      final now = DateTime.now();
      expect(dates, [
        FootballApiService.formatEspnDate(now),
        FootballApiService.formatEspnDate(
          DateTime(now.year, now.month, now.day + 1),
        ),
      ]);
    });
  });
}
