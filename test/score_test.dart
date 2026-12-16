import 'package:card304/score.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('each scoring rank is worth its 304 points in every suit', () {
    for (final suit in suits) {
      expect(pointsOf('J$suit'), 30);
      expect(pointsOf('9$suit'), 20);
      expect(pointsOf('A$suit'), 11);
      expect(pointsOf('10$suit'), 10);
      expect(pointsOf('K$suit'), 3);
      expect(pointsOf('Q$suit'), 2);
    }
  });

  test('every other rank is worth 0', () {
    for (final rank in ['8', '7', '6', '5', '4', '3', '2']) {
      for (final suit in suits) {
        expect(pointsOf('$rank$suit'), 0);
      }
    }
  });

  test('a full suit is 76 points and the whole 32 card deck is 304', () {
    const deckRanks = ['J', '9', 'A', '10', 'K', 'Q', '8', '7'];
    final deck = {
      for (final s in suits)
        for (final r in deckRanks) '$r$s',
    };
    expect(deck.length, 32);
    expect(totalOf(deck), 304);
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
      sortedCards({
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

  test('total of the four photos hands from the reference run', () {
    expect(
      totalOf({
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
      }),
      72,
    );
    expect(totalOf({'10D', '2D', '3D', '5D', '5H', '6D', 'JH'}), 40);
    expect(
      totalOf({'2C', '2D', '2S', '6C', 'JC', 'JD', 'JH', 'JS', 'KS'}),
      123,
    );
    expect(
      totalOf({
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
}
