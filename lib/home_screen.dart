import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'card_style.dart';
import 'detector.dart';
import 'photo_overlay.dart';
import 'score.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.detector});

  final Detector detector;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ImagePicker _picker = ImagePicker();
  Uint8List? _photo;
  DetectedHand? _hand;
  bool _busy = false;
  Set<String> _cards = {};
  String? _error;

  Future<void> _pick(ImageSource source) async {
    final file = await _picker.pickImage(source: source);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _photo = bytes;
      _busy = true;
      _error = null;
      _hand = null;
      _cards = {};
    });
    try {
      await for (final hand in widget.detector.detect(bytes)) {
        if (!mounted) return;
        setState(() {
          _hand = hand;
          _cards = hand.cards;
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addCard() async {
    final card = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _AddCardSheet(),
    );
    if (card == null) return;
    setState(() => _cards = {..._cards, card});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final photo = _photo;
    final hand = _hand;
    return Scaffold(
      appBar: AppBar(title: const Text('Card 304')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: Text(
                '${totalOf(_cards)}',
                style: theme.textTheme.displayLarge,
              ),
            ),
            Center(
              child: Text(
                'points · ${_cards.length} cards',
                style: theme.textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _busy ? null : () => _pick(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('Camera'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Gallery'),
                  ),
                ),
              ],
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: LinearProgressIndicator(),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  _error!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            if (photo != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 420),
                      child: hand == null
                          ? Image.memory(photo, fit: BoxFit.contain)
                          : GestureDetector(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => PhotoViewer(
                                    photo: photo,
                                    hand: hand,
                                    cards: _cards,
                                  ),
                                ),
                              ),
                              child: PhotoOverlay(
                                photo: photo,
                                hand: hand,
                                cards: _cards,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final card in sortedCards(_cards))
                  InputChip(
                    label: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: cardText(card),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: cardColor(card),
                            ),
                          ),
                          TextSpan(text: '  ${pointsOf(card)}'),
                        ],
                      ),
                    ),
                    // Not while busy: the next result would bring the card back.
                    onDeleted: _busy
                        ? null
                        : () => setState(
                            () => _cards = {..._cards}..remove(card),
                          ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _busy ? null : _addCard,
                icon: const Icon(Icons.add),
                label: const Text('Add card'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddCardSheet extends StatefulWidget {
  const _AddCardSheet();

  @override
  State<_AddCardSheet> createState() => _AddCardSheetState();
}

class _AddCardSheetState extends State<_AddCardSheet> {
  String? _rank;
  String? _suit;

  @override
  Widget build(BuildContext context) {
    final rank = _rank;
    final suit = _suit;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in ranks)
                  ChoiceChip(
                    label: Text(r),
                    selected: _rank == r,
                    onSelected: (_) => setState(() => _rank = r),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                for (final s in suits)
                  ChoiceChip(
                    label: Text(
                      suitSymbols[s]!,
                      style: TextStyle(
                        color: s == 'H' || s == 'D'
                            ? Colors.red.shade700
                            : null,
                        fontSize: 20,
                      ),
                    ),
                    selected: _suit == s,
                    onSelected: (_) => setState(() => _suit = s),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: rank == null || suit == null
                  ? null
                  : () => Navigator.pop(context, '$rank$suit'),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }
}
