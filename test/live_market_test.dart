import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sofascore_clone/data/repositories/football_repository.dart';
import 'package:sofascore_clone/data/services/football_api_service.dart';
import 'package:sofascore_clone/domain/models/market_feed.dart';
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

void main() {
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
