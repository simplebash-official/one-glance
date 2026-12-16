// 304 scoring. A card is a label such as "10H": rank "10", suit "H". What each rank is worth comes
// from [PointRules]: the standard 304 table, or the player's own (some villages count K and Q as 0).

// Display order: the standard scoring ranks first, then the rest from high to low.
const List<String> ranks = [
  'J',
  '9',
  'A',
  '10',
  'K',
  'Q',
  '8',
  '7',
  '6',
  '5',
  '4',
  '3',
  '2',
];
const List<String> suits = ['S', 'H', 'D', 'C'];

/// The most a card can be worth; point fields take up to three digits.
const int maxPoints = 999;

String rankOf(String card) => card.substring(0, card.length - 1);

String suitOf(String card) => card.substring(card.length - 1);

/// Points for every one of the 13 ranks. A card is worth the same in every suit.
class PointRules {
  /// [points] must hold exactly the 13 [ranks], each 0 to [maxPoints].
  PointRules(Map<String, int> points) : points = Map.unmodifiable(points) {
    if (points.length != ranks.length || !ranks.every(points.containsKey)) {
      throw FormatException('Points need exactly the ranks $ranks', points);
    }
    for (final entry in points.entries) {
      if (entry.value < 0 || entry.value > maxPoints) {
        throw FormatException(
          '${entry.key} must be 0 to $maxPoints',
          entry.value,
        );
      }
    }
  }

  /// The game's own table: J 30, 9 20, A 11, 10 10, K 3, Q 2, every other rank 0.
  static final PointRules standard = PointRules({
    'J': 30,
    '9': 20,
    'A': 11,
    '10': 10,
    'K': 3,
    'Q': 2,
    '8': 0,
    '7': 0,
    '6': 0,
    '5': 0,
    '4': 0,
    '3': 0,
    '2': 0,
  });

  /// Rank -> points, for all 13 ranks.
  final Map<String, int> points;

  /// One typed point field: digits only, 0 to [maxPoints].
  static int parse(String input) {
    if (!RegExp(r'^[0-9]{1,3}$').hasMatch(input)) {
      throw FormatException('Enter 0 to $maxPoints', input);
    }
    return int.parse(input);
  }

  int pointsOf(String card) => points[rankOf(card)]!;

  int totalOf(Iterable<String> cards) =>
      cards.fold(0, (sum, card) => sum + pointsOf(card));

  /// What a full 52 card pack is worth: four suits of every rank.
  int get deckTotal => 4 * points.values.fold(0, (sum, p) => sum + p);

  /// The other team's score: it holds every card of the deck that is not in [cards].
  int otherTeamOf(Iterable<String> cards) => deckTotal - totalOf(cards);

  /// Ranks whose points differ from [standard], in [ranks] order.
  List<String> get changedRanks => [
    for (final rank in ranks)
      if (points[rank] != standard.points[rank]) rank,
  ];

  bool get isStandard => changedRanks.isEmpty;

  /// Highest scoring cards first, then by [ranks] order, then by [suits] order.
  List<String> sortedCards(Iterable<String> cards) {
    return cards.toList()..sort((a, b) {
      final byPoints = pointsOf(b).compareTo(pointsOf(a));
      if (byPoints != 0) return byPoints;
      final byRank = ranks
          .indexOf(rankOf(a))
          .compareTo(ranks.indexOf(rankOf(b)));
      if (byRank != 0) return byRank;
      return suits.indexOf(suitOf(a)).compareTo(suits.indexOf(suitOf(b)));
    });
  }

  @override
  bool operator ==(Object other) =>
      other is PointRules &&
      ranks.every((rank) => points[rank] == other.points[rank]);

  @override
  int get hashCode => Object.hashAll([for (final rank in ranks) points[rank]]);
}
