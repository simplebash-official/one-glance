import 'package:card304/score.dart';
import 'package:flutter_test/flutter_test.dart';

const photo1 = {
  '2C',
  '3H',
  '7H',
  '7S',
  '8S',
  '9C',
  '9S',
  'AH',
  'AS',
  'KC',
  'KH',
  'QC',
  'QS',
};

/// Standard points, but K and Q count 0, as in some villages.
final village = PointRules({...PointRules.standard.points, 'K': 0, 'Q': 0});

void main() {
  final standard = PointRules.standard;

  test('each scoring rank is worth its 304 points in every suit', () {
    for (final suit in suits) {
      expect(standard.pointsOf('J$suit'), 30);
      expect(standard.pointsOf('9$suit'), 20);
      expect(standard.pointsOf('A$suit'), 11);
      expect(standard.pointsOf('10$suit'), 10);
      expect(standard.pointsOf('K$suit'), 3);
      expect(standard.pointsOf('Q$suit'), 2);
    }
  });

  test('every other rank is worth 0', () {
    for (final rank in ['8', '7', '6', '5', '4', '3', '2']) {
      for (final suit in suits) {
        expect(standard.pointsOf('$rank$suit'), 0);
      }
    }
  });

  test('the standard deck is 304 points', () {
    expect(standard.deckTotal, 304);
    expect(standard.isStandard, isTrue);
    expect(standard.changedRanks, isEmpty);
  });

  test(
    'rank and suit are split from the label, including the two digit rank',
    () {
      expect(rankOf('10H'), '10');
      expect(suitOf('10H'), 'H');
      expect(rankOf('KS'), 'K');
      expect(suitOf('KS'), 'S');
    },
  );

  test('sorted by points, then rank order, then suit order', () {
    expect(
      standard.sortedCards({
        '2C',
        'KS',
        'JH',
        'JS',
        '9C',
        'AD',
        '10H',
        'QD',
        '8S',
        'KC',
      }),
      ['JS', 'JH', '9C', 'AD', '10H', 'KS', 'KC', 'QD', '8S', '2C'],
    );
  });

  test('totals of the four photos from the reference run', () {
    expect(standard.totalOf(photo1), 72);
    expect(standard.totalOf({'10D', '2D', '3D', '5D', '5H', '6D', 'JH'}), 40);
    expect(
      standard.totalOf({'2C', '2D', '2S', '6C', 'JC', 'JD', 'JH', 'JS', 'KS'}),
      123,
    );
    expect(
      standard.totalOf({
        '10C',
        '10S',
        '2D',
        '2H',
        '3D',
        '4D',
        '4H',
        '9C',
        '9S',
        'AH',
        'KD',
        'KS',
      }),
      77,
    );
  });

  test('a card set to 0 counts 0', () {
    expect(village.pointsOf('KH'), 0);
    expect(village.pointsOf('QS'), 0);
    expect(village.totalOf(photo1), 62);
    expect(village.deckTotal, 284);
    expect(village.changedRanks, ['K', 'Q']);
    expect(village.isStandard, isFalse);
  });

  test('the other team holds the rest of the deck', () {
    expect(standard.otherTeamOf(photo1), 232);
    expect(standard.otherTeamOf(const <String>{}), 304);
    expect(village.otherTeamOf(photo1), 222);
    final deck = [
      for (final rank in ranks)
        for (final suit in suits) '$rank$suit',
    ];
    expect(standard.otherTeamOf(deck), 0);
    expect(village.otherTeamOf(deck), 0);
  });

  test('custom points change the order', () {
    final rules = PointRules({...PointRules.standard.points, '2': 50});
    expect(rules.sortedCards({'JS', '2C', 'KH'}), ['2C', 'JS', 'KH']);
  });

  test('rules must hold all 13 ranks, each 0 to 999', () {
    final missing = Map.of(PointRules.standard.points)..remove('2');
    expect(() => PointRules(missing), throwsFormatException);
    expect(
      () => PointRules({...PointRules.standard.points, 'X': 1}),
      throwsFormatException,
    );
    expect(
      () => PointRules({...PointRules.standard.points, 'K': -1}),
      throwsFormatException,
    );
    expect(
      () => PointRules({...PointRules.standard.points, 'K': 1000}),
      throwsFormatException,
    );
    expect(
      PointRules({...PointRules.standard.points, 'K': 999}).deckTotal,
      4 * (76 - 3 + 999),
    );
  });

  test('a point field takes 0 to 999 as plain digits', () {
    expect(PointRules.parse('0'), 0);
    expect(PointRules.parse('7'), 7);
    expect(PointRules.parse('999'), 999);
    for (final bad in ['', '-1', '1000', '1.5', ' 3', '3 ', 'a', '+3']) {
      expect(() => PointRules.parse(bad), throwsFormatException, reason: bad);
    }
  });

  test('rules with the same points are equal', () {
    expect(PointRules(Map.of(PointRules.standard.points)), standard);
    expect(village == standard, isFalse);
  });
}
