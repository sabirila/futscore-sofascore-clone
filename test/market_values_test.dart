import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sofascore_clone/data/repositories/football_repository.dart';
import 'package:sofascore_clone/data/services/media_lookup.dart';

void main() {
  group('Base de valores (data/valores.json)', () {
    final file = File('data/valores.json');

    test('é válida: datas, valores positivos e referência https', () {
      final data = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      expect(DateTime.tryParse('${data['atualizadoEm']}'), isNotNull);
      final ids = <String>{};
      for (final raw in data['jogadores']! as List) {
        final player = raw as Map<String, Object?>;
        expect(ids.add('${player['id']}'), isTrue, reason: 'id repetido');
        if (!player.containsKey('valor')) continue;
        final name = '${player['nome']}';
        expect(player['valor']! as num, greaterThan(0), reason: name);
        expect(
          DateTime.tryParse('${player['conferidoEm']}'),
          isNotNull,
          reason: name,
        );
        expect('${player['referencia']}', startsWith('https://'), reason: name);
      }
    });

    test('aplica valores conferidos e mantém os demais marcados', () {
      final repository = FootballRepository();
      final demoWirtz = repository.getPlayerById('wirtz')!.marketValueMillions;

      final verified = repository.applyMarketValues(file.readAsStringSync());
      expect(verified, greaterThanOrEqualTo(8));

      final yamal = repository.getPlayerById('yamal')!;
      expect(yamal.hasVerifiedValue, isTrue);
      expect(yamal.marketValueMillions, 250);
      // Sem valor anterior conferido, não há variação inventada.
      expect(yamal.valueDeltaMillions, 0);

      final wirtz = repository.getPlayerById('wirtz')!;
      expect(wirtz.hasVerifiedValue, isFalse);
      expect(wirtz.marketValueMillions, demoWirtz);
    });

    test('ignora base mais antiga e recusa formato inválido', () {
      final repository = FootballRepository();
      String base(String date, num value) => jsonEncode({
        'atualizadoEm': date,
        'jogadores': [
          {'id': 'yamal', 'valor': value, 'conferidoEm': date, 'anterior': 200},
          {'id': 'desconhecido', 'valor': 5, 'conferidoEm': date},
        ],
      });
      expect(repository.applyMarketValues(base('2027-01-07', 260)), 1);
      expect(repository.applyMarketValues(base('2026-12-01', 100)), 0);
      final yamal = repository.getPlayerById('yamal')!;
      expect(yamal.marketValueMillions, 260);
      expect(yamal.valueDeltaMillions, 60);
      expect(() => repository.applyMarketValues('[]'), throwsFormatException);
    });
  });

  group('MediaLookup', () {
    test('acha o escudo apesar de variações no nome do clube', () {
      final media = MediaLookup();
      const logo = 'https://a.espncdn.com/i/teamlogos/soccer/500/83.png';
      media.registerClubLogo('Barcelona', logo);
      media.registerClubLogo('Newcastle United', '${logo}n');
      media.registerClubLogo('Sem https', 'http://exemplo.com/x.png');

      expect(media.clubLogo('FC Barcelona'), logo);
      expect(media.clubLogo('Newcastle'), '${logo}n');
      expect(media.clubLogo('Real Madrid'), isNull);
      expect(media.clubLogo('Sem https'), isNull);
    });

    test('só aceita foto quando esporte, nome e clube conferem', () {
      Map<String, Object?> answer(String sport, String name, String team) => {
        'player': [
          {
            'strSport': sport,
            'strPlayer': name,
            'strTeam': team,
            'strCutout': 'https://exemplo.com/foto.png',
          },
        ],
      };
      String? pick(Map<String, Object?> data) => MediaLookup.pickPlayerPhoto(
        data,
        query: 'Pedro Guilherme',
        team: 'Flamengo',
      );

      expect(pick(answer('Soccer', 'Pedro', 'Flamengo')), isNotNull);
      expect(pick(answer('Soccer', 'Pedro', 'Chelsea')), isNull);
      expect(pick(answer('Basketball', 'Pedro', 'Flamengo')), isNull);
      expect(pick(answer('Soccer', 'João Silva', 'Flamengo')), isNull);
      expect(pick({'player': null}), isNull);
    });

    test('desligado, não agenda buscas', () {
      final media = MediaLookup();
      expect(
        media.playerPhoto(playerId: 'x', name: 'Fulano', team: 'Clube'),
        isNull,
      );
    });
  });
}
