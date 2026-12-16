import 'package:flutter/material.dart';
import '../models/flashcard.dart';

class FlashcardStudyScreen extends StatefulWidget {
  final List<Flashcard> cards;

  const FlashcardStudyScreen({super.key, required this.cards});

  @override
  State<FlashcardStudyScreen> createState() => _FlashcardStudyScreenState();
}

class _FlashcardStudyScreenState extends State<FlashcardStudyScreen> {
  late List<Flashcard> _deck;
  int _index = 0;
  bool _showAnswer = false;

  @override
  void initState() {
    super.initState();
    _deck = List.of(widget.cards);
  }

  void _next() {
    if (_index < _deck.length - 1) {
      setState(() {
        _index++;
        _showAnswer = false;
      });
    }
  }

  void _previous() {
    if (_index > 0) {
      setState(() {
        _index--;
        _showAnswer = false;
      });
    }
  }

  void _shuffle() {
    setState(() {
      _deck.shuffle();
      _index = 0;
      _showAnswer = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final card = _deck[_index];
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('Card ${_index + 1} of ${_deck.length}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.shuffle),
            tooltip: 'Shuffle',
            onPressed: _shuffle,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            LinearProgressIndicator(value: (_index + 1) / _deck.length),
            const SizedBox(height: 20),
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _showAnswer = !_showAnswer),
                child: Card(
                  color: _showAnswer
                      ? scheme.primaryContainer
                      : scheme.surfaceContainerHighest,
                  child: SizedBox(
                    width: double.infinity,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _showAnswer ? 'ANSWER' : 'QUESTION',
                            style: const TextStyle(
                              fontSize: 12,
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Flexible(
                            child: SingleChildScrollView(
                              child: Text(
                                _showAnswer ? card.answer : card.question,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 22),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Tap the card to flip',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                OutlinedButton.icon(
                  onPressed: _index > 0 ? _previous : null,
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Previous'),
                ),
                FilledButton.icon(
                  onPressed: _index < _deck.length - 1 ? _next : null,
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Next'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
