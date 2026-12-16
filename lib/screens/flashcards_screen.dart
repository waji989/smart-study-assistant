import 'package:flutter/material.dart';
import '../models/flashcard.dart';
import '../state/app_state.dart';
import '../state/flashcard_state.dart';
import 'flashcard_study_screen.dart';
import 'ai_flashcards_screen.dart';

class FlashcardsScreen extends StatefulWidget {
  const FlashcardsScreen({super.key});

  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends State<FlashcardsScreen> {
  String? _filter; // null means "All"

  void _showAddDialog() {
    final questionController = TextEditingController();
    final answerController = TextEditingController();
    String? subject = _filter;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('New Flashcard'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: questionController,
                  autofocus: true,
                  maxLines: null,
                  decoration: const InputDecoration(labelText: 'Question'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: answerController,
                  maxLines: null,
                  decoration: const InputDecoration(labelText: 'Answer'),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Subject',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('General'),
                      selected: subject == null,
                      onSelected: (_) => setDialogState(() => subject = null),
                    ),
                    ...appState.subjects.map(
                      (s) => ChoiceChip(
                        label: Text(s.name),
                        selected: subject == s.name,
                        onSelected: (_) =>
                            setDialogState(() => subject = s.name),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final q = questionController.text.trim();
                final a = answerController.text.trim();
                if (q.isNotEmpty && a.isNotEmpty) {
                  flashcardState.addCard(
                    Flashcard(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      question: q,
                      answer: a,
                      subjectName: subject,
                    ),
                  );
                  Navigator.pop(dialogContext);
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([appState, flashcardState]),
      builder: (context, _) {
        final subjects = appState.subjects;
        final activeFilter = subjects.any((s) => s.name == _filter)
            ? _filter
            : null;

        final cards = flashcardState.cards
            .where((c) => activeFilter == null || c.subjectName == activeFilter)
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Flashcards'),
            actions: [
              IconButton(
                icon: const Icon(Icons.auto_awesome),
                tooltip: 'Create with AI',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AiFlashcardsScreen(),
                    ),
                  );
                },
              ),
              if (cards.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.play_circle_outline),
                  tooltip: 'Study',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FlashcardStudyScreen(cards: cards),
                      ),
                    );
                  },
                ),
            ],
          ),
          body: Column(
            children: [
              if (subjects.isNotEmpty)
                SizedBox(
                  height: 56,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: const Text('All'),
                          selected: activeFilter == null,
                          onSelected: (_) => setState(() => _filter = null),
                        ),
                      ),
                      ...subjects.map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(s.name),
                            selected: activeFilter == s.name,
                            onSelected: (_) => setState(() => _filter = s.name),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: cards.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.style_outlined,
                              size: 64,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 12),
                            Text('No flashcards yet. Tap + to add one.'),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: cards.length,
                        itemBuilder: (context, index) {
                          final card = cards[index];
                          return Card(
                            child: ListTile(
                              title: Text(card.question),
                              subtitle: Text(
                                '${card.answer}\n${card.subjectName ?? 'General'}',
                              ),
                              isThreeLine: true,
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () =>
                                    flashcardState.deleteCard(card),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: _showAddDialog,
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}
