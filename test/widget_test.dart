import 'dart:convert';

import 'package:flutter/widgets.dart' show Navigator, Scrollable;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sofascore_clone/data/repositories/football_repository.dart';
import 'package:sofascore_clone/data/services/football_api_service.dart';
import 'package:sofascore_clone/domain/models/football_models.dart';
import 'package:sofascore_clone/main.dart';
import 'package:sofascore_clone/ui/features/shell/view_models/app_view_model.dart';

void main() {
  AppViewModel createVm({FootballApiService? apiService}) => AppViewModel(
    repository: FootballRepository(apiService: apiService),
  );

  testWidgets('Navega pelas 5 abas principais estilo SofaScore', (tester) async {
    await tester.pumpWidget(
      XandaoScoreApp(viewModel: createVm(), autoSyncOnStart: false),
    );

    // Aba 1: Jogos
    expect(find.text('Xandão Score'), findsOneWidget);
    expect(find.text('Real Madrid'), findsOneWidget);

    // Aba 2: Transferências (Mercado)
    await tester.tap(find.text('Mercado'));
    await tester.pumpAndSettle();
    expect(find.text('MERCADO DA BOLA'), findsOneWidget);
    expect(find.text('Todas as fontes'), findsOneWidget);
    expect(find.text('ge.globo 0'), findsOneWidget);

    // O simulador (base de demonstração) abre em tela própria.
    await tester.ensureVisible(find.text('Simulador de transferências'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simulador de transferências'));
    await tester.pumpAndSettle();
    expect(find.text('CENTRAL DE TRANSFERÊNCIAS'), findsOneWidget);
    Navigator.of(
      tester.element(find.text('CENTRAL DE TRANSFERÊNCIAS')),
    ).pop();
    await tester.pumpAndSettle();

    // Aba 3: Valor de Mercado (Valores)
    await tester.tap(find.text('Valores'));
    await tester.pumpAndSettle();
    expect(find.text('VALOR DE MERCADO • RANKING'), findsOneWidget);
    expect(find.text('Lamine Yamal'), findsOneWidget);

    // Aba 4: Ligas
    await tester.tap(find.text('Ligas'));
    await tester.pumpAndSettle();
    expect(find.text('CLUBE'), findsOneWidget);

    // Aba 5: Favoritos
    await tester.tap(find.text('Favoritos'));
    await tester.pumpAndSettle();
    expect(find.text('JOGADORES MONITORADOS (VALOR & MERCADO)'), findsOneWidget);
  });

  testWidgets('Abre detalhes da partida com estatísticas e escalações', (
    tester,
  ) async {
    await tester.pumpWidget(
      XandaoScoreApp(viewModel: createVm(), autoSyncOnStart: false),
    );

    await tester.tap(find.text('Real Madrid').first);
    await tester.pumpAndSettle();

    expect(find.text('PRESSÃO DE ATAQUE (SOFASCORE)'), findsOneWidget);

    await tester.tap(find.text('Estatísticas'));
    await tester.pumpAndSettle();
    expect(find.text('Posse de bola'), findsOneWidget);

    await tester.tap(find.text('Escalações'));
    await tester.pumpAndSettle();
    expect(find.text('Toque nos craques destacados'), findsOneWidget);
  });

  testWidgets('Abre perfil do jogador com evolução do valor de mercado', (
    tester,
  ) async {
    await tester.pumpWidget(
      XandaoScoreApp(viewModel: createVm(), autoSyncOnStart: false),
    );

    await tester.tap(find.text('Valores'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lamine Yamal'));
    await tester.pumpAndSettle();

    expect(find.text('EVOLUÇÃO DO VALOR DE MERCADO'), findsOneWidget);
    expect(
      find.text('Valor e histórico de demonstração, não conferidos.'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('ATRIBUTOS SOFASCORE'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('ATRIBUTOS SOFASCORE'), findsOneWidget);
  });

  test('AppViewModel filtra transferências e simula nova negociação', () {
    final vm = createVm();
    final initialCount = vm.allTransfers.length;

    vm.setTransferFilter(TransferStatus.rumor);
    expect(
      vm.filteredTransfers.every((t) => t.status == TransferStatus.rumor),
      isTrue,
    );

    vm.addTransferSimulation(
      playerId: 'yamal',
      toClubId: 'mci',
      feeMillions: 220,
      status: TransferStatus.rumor,
      probabilityPercent: 60,
    );

    expect(vm.allTransfers.length, initialCount + 1);
    expect(vm.allTransfers.first.playerId, 'yamal');
  });

  test('FootballApiService sincroniza jogos, tabela e notícias da ESPN API', () async {
    final mockClient = MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/scoreboard')) {
        return http.Response(
          jsonEncode({
            'events': [
              {
                'id': '999001',
                'date': DateTime.now().toUtc().toIso8601String(),
                'status': {
                  'clock': 3600,
                  'type': {'state': 'in', 'shortDetail': "60'"},
                },
                'competitions': [
                  {
                    'venue': {'fullName': 'Anfield'},
                    'competitors': [
                      {
                        'homeAway': 'home',
                        'score': '2',
                        'team': {
                          'id': '364',
                          'displayName': 'Liverpool API',
                          'abbreviation': 'LIV',
                          'color': 'c8102e',
                        },
                      },
                      {
                        'homeAway': 'away',
                        'score': '1',
                        'team': {
                          'id': '359',
                          'displayName': 'Arsenal API',
                          'abbreviation': 'ARS',
                          'color': 'ef0107',
                        },
                      },
                    ],
                  },
                ],
              },
            ],
          }),
          200,
        );
      }
      if (path.endsWith('/standings')) {
        return http.Response(
          jsonEncode({
            'children': [
              {
                'standings': {
                  'entries': [
                    {
                      'team': {
                        'id': '359',
                        'displayName': 'Arsenal API',
                        'abbreviation': 'ARS',
                        'color': 'ef0107',
                      },
                      'stats': [
                        {'name': 'rank', 'value': 1},
                        {'name': 'gamesPlayed', 'value': 20},
                        {'name': 'wins', 'value': 15},
                        {'name': 'ties', 'value': 3},
                        {'name': 'losses', 'value': 2},
                        {'name': 'pointsFor', 'value': 44},
                        {'name': 'pointsAgainst', 'value': 16},
                      ],
                    },
                  ],
                },
              },
            ],
          }),
          200,
        );
      }
      if (path.endsWith('/news')) {
        return http.Response(
          jsonEncode({
            'articles': [
              {
                'headline': 'Janela europeia movimenta craques brasileiros',
                'description': 'Clubes da Premier League monitoram atacantes.',
                'published': '2026-12-30T12:00:00Z',
              },
            ],
          }),
          200,
        );
      }
      if (path.endsWith('/summary')) {
        return http.Response(
          jsonEncode({
            'header': {
              'competitions': [
                {
                  'competitors': [
                    {'homeAway': 'home', 'team': {'id': '364'}},
                    {'homeAway': 'away', 'team': {'id': '359'}},
                  ],
                },
              ],
            },
            'keyEvents': [
              {
                'scoringPlay': true,
                'clock': {'displayValue': "18'"},
                'type': {'text': 'Gol'},
                'team': {'id': '364'},
                'participants': [
                  {'athlete': {'displayName': 'Mohamed Salah'}},
                ],
              },
            ],
            'boxscore': {
              'teams': [
                {
                  'team': {'id': '364'},
                  'statistics': [
                    {'name': 'possessionPct', 'displayValue': '58'},
                    {'name': 'totalShots', 'displayValue': '15'},
                  ],
                },
                {
                  'team': {'id': '359'},
                  'statistics': [
                    {'name': 'possessionPct', 'displayValue': '42'},
                    {'name': 'totalShots', 'displayValue': '9'},
                  ],
                },
              ],
            },
            'rosters': [
              {
                'team': {'id': '364'},
                'formation': '4-3-3',
                'roster': [
                  {
                    'starter': true,
                    'jersey': '1',
                    'formationPlace': '1',
                    'athlete': {'shortName': 'Alisson'},
                  },
                ],
              },
            ],
          }),
          200,
        );
      }
      if (path.endsWith('/searchplayers.php')) {
        return http.Response(
          jsonEncode({
            'player': [
              {
                'idPlayer': '34161324',
                'strSport': 'Soccer',
                'strPlayer': 'Vinícius Júnior',
                'strTeam': 'Real Madrid',
                'strNationality': 'Brazil',
                'strPosition': 'Left Wing',
                'strSigning': 'EUR 45M',
                'strWage': '',
                'dateBorn': '2000-07-12',
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (path.endsWith('/lookupformerteams.php')) {
        return http.Response(
          jsonEncode({
            'formerteams': [
              {
                'strFormerTeam': 'Flamengo',
                'strJoined': '2017',
                'strDeparted': '2018',
                'strMoveType': 'Permanent',
              },
            ],
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    final vm = createVm(apiService: FootballApiService(client: mockClient));
    await vm.syncFromApi();

    expect(vm.isApiConnected, isTrue);
    expect(vm.allMatches.any((m) => m.id == 'espn_999001'), isTrue);
    expect(vm.allMatches.first.momentum, isEmpty);

    await vm.refreshMarket();
    expect(vm.marketFeed.length, 1);
    expect(vm.marketFeed.first.headline, contains('Janela europeia'));
    expect(vm.marketFailed, isFalse);

    await vm.loadMatchDetails('espn_999001');
    final enriched = vm.allMatches.firstWhere((m) => m.id == 'espn_999001');
    expect(enriched.events.length, 1);
    expect(enriched.events.first.playerName, 'Mohamed Salah');
    expect(enriched.homeLineup.length, 1);
    expect(enriched.homeLineup.first.rating, 0);

    // A atualização automática do placar não apaga os detalhes carregados.
    await vm.syncFromApi(includeStandings: false);
    final resynced = vm.matchById('espn_999001')!;
    expect(resynced.events.length, 1);
    expect(resynced.homeLineup.length, 1);

    // "+1 minuto" só vale para a demonstração.
    vm.advanceLiveClock();
    expect(vm.matchById('espn_999001')!.minute, resynced.minute);

    await vm.searchGlobalPlayers('Vinicius');
    expect(vm.globalPlayerResults.length, 1);
    expect(vm.globalPlayerResults.first.transferHistory.first.fromClubName, 'Flamengo');

    // Favorite matches from previous dates remain accessible via archive
    vm.toggleFavoriteMatch('espn_999001');
    expect(vm.favoriteMatches.any((m) => m.id == 'espn_999001'), isTrue);
    expect(vm.matchById('m1'), isNotNull);
  });
}
