import 'package:material_ui/material_ui.dart';

import 'score.dart';

// U+FE0E asks for the text glyph; without it Android draws these suits with the colour emoji font.
const Map<String, String> suitSymbols = {
  'S': '♠︎',
  'H': '♥︎',
  'D': '♦︎',
  'C': '♣︎',
};

String cardText(String card) => '${rankOf(card)}${suitSymbols[suitOf(card)]}';

/// Red for hearts and diamonds; null (the default text colour) for spades and clubs.
Color? cardColor(String card) {
  final suit = suitOf(card);
  return suit == 'H' || suit == 'D' ? Colors.red.shade700 : null;
}
