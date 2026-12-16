// 304 scoring rules. A card is a label such as "10H": rank "10", suit "H".

const Map<String, int> _points = {
  'J': 30,
  '9': 20,
  'A': 11,
  '10': 10,
  'K': 3,
  'Q': 2,
};

// Display order: scoring ranks first, then the rest from high to low.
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

String rankOf(String card) => card.substring(0, card.length - 1);

String suitOf(String card) => card.substring(card.length - 1);

int pointsOf(String card) => _points[rankOf(card)] ?? 0;

int totalOf(Set<String> cards) =>
    cards.fold(0, (sum, card) => sum + pointsOf(card));

/// Highest scoring cards first, then by [ranks] order, then by [suits] order.
List<String> sortedCards(Set<String> cards) {
  return cards.toList()..sort((a, b) {
    final byPoints = pointsOf(b).compareTo(pointsOf(a));
    if (byPoints != 0) return byPoints;
    final byRank = ranks.indexOf(rankOf(a)).compareTo(ranks.indexOf(rankOf(b)));
    if (byRank != 0) return byRank;
    return suits.indexOf(suitOf(a)).compareTo(suits.indexOf(suitOf(b)));
  });
}
