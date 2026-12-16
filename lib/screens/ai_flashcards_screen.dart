import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/flashcard.dart';
import '../models/note.dart';
import '../services/ai_service.dart';
import '../state/app_state.dart';
import '../state/flashcard_state.dart';

class _Draft {
  final String question;
  final String answer;
  bool selected = true;

  _Draft(this.question, this.answer);
}

class AiFlashcardsScreen extends StatefulWidget {
  const AiFlashcardsScreen({super.key});

  @override
  State<AiFlashcardsScreen> createState() => _AiFlashcardsScreenState();
}

class _AiFlashcardsScreenState extends State<AiFlashcardsScreen> {
  static const int _minLength = 100;
  static const int _maxLength = 12000;

  Note? _selectedNote;
  int _count = 5;
  bool _isLoading = false;
  List<_Draft> _drafts = [];

  int get _selectedCount => _drafts.where((d) => d.selected).length;

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  List<_Draft> _parse(String raw) {
    try {
      final start = raw.indexOf('[');
      final end = raw.lastIndexOf(']');
      if (start == -1 || end <= start) throw const FormatException();

      final list = jsonDecode(raw.substring(start, end + 1)) as List;
      final drafts = <_Draft>[];
      for (final item in list) {
        if (item is Map &&
            item['question'] is String &&
            item['answer'] is String) {
          final q = (item['question'] as String).trim();
          final a = (item['answer'] as String).trim();
          if (q.isNotEmpty && a.isNotEmpty) drafts.add(_Draft(q, a));
        }
      }
      if (drafts.isEmpty) throw const FormatException();
      return drafts;
    } catch (_) {
      throw Exception('The AI answer could not be read. Please try again.');
    }
  }

  Future<void> _generate() async {
    final note = _selectedNote;
    if (note == null) return;

    var text = note.content.trim();
    if (text.length < _minLength) {
      _showMessage('This note is too short. Pick a longer note.');
      return;
    }
    if (text.length > _maxLength) text = text.substring(0, _maxLength);

    setState(() => _isLoading = true);

    final prompt =
        'Create $_count flashcards from the study notes below. '
        'Use ONLY information from the notes. '
        'Each card has a short question and a short, clear answer of one or two sentences. '
        'Return ONLY a JSON array and nothing else, with no markdown and no code fences. '
        'Each item must look exactly like this: {"question": "text", "answer": "text"}. '
        'Use plain text only.\n\nNotes:\n$text';

    try {
      final raw = await AiService.ask(prompt);
      final drafts = _parse(raw);
      if (!mounted) return;
      setState(() => _drafts = drafts);
    } catch (e) {
      if (!mounted) return;
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _save() {
    final chosen = _drafts.where((d) => d.selected).toList();
    if (chosen.isEmpty) return;

    final base = DateTime.now().millisecondsSinceEpoch;
    flashcardState.addCards([
      for (var i = 0; i < chosen.length; i++)
        Flashcard(
          id: '$base-$i',
          question: chosen[i].question,
          answer: chosen[i].answer,
          subjectName: _selectedNote?.subjectName,
        ),
    ]);

    _showMessage('${chosen.length} flashcards saved');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final reviewing = _drafts.isNotEmpty && !_isLoading;

    return Scaffold(
      appBar: AppBar(title: Text(reviewing ? 'Review cards' : 'AI Flashcards')),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Creating your flashcards...'),
                ],
              ),
            )
          : reviewing
          ? _buildReview()
          : _buildSetup(),
      bottomNavigationBar: reviewing
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _drafts = []),
                        child: const Text('Start over'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _selectedCount == 0 ? null : _save,
                        child: Text('Save $_selectedCount cards'),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildSetup() {
    final notes = appState.notes;
    final scheme = Theme.of(context).colorScheme;

    if (notes.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'You need a note first. Write one in the Notes tab, or save an AI explanation as a note.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Choose a note to make flashcards from',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...notes.map((note) {
          final selected = identical(_selectedNote, note);
          final longEnough = note.content.trim().length >= _minLength;
          return Card(
            color: selected ? scheme.primaryContainer : null,
            child: ListTile(
              enabled: longEnough,
              title: Text(
                note.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                longEnough
                    ? '${note.subjectName ?? 'General'} • ${note.dateText}'
                    : 'Too short for flashcards',
              ),
              trailing: selected ? const Icon(Icons.check_circle) : null,
              onTap: () => setState(() => _selectedNote = note),
            ),
          );
        }),
        const SizedBox(height: 16),
        const Text(
          'Number of cards',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 5, label: Text('5')),
            ButtonSegment(value: 10, label: Text('10')),
          ],
          selected: {_count},
          onSelectionChanged: (s) => setState(() => _count = s.first),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _selectedNote == null ? null : _generate,
          icon: const Icon(Icons.auto_awesome),
          label: const Text('Generate flashcards'),
        ),
      ],
    );
  }

  Widget _buildReview() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _drafts.length,
      itemBuilder: (context, index) {
        final d = _drafts[index];
        return Card(
          child: CheckboxListTile(
            value: d.selected,
            controlAffinity: ListTileControlAffinity.leading,
            onChanged: (v) => setState(() => d.selected = v ?? false),
            title: Text(
              d.question,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(d.answer),
            ),
          ),
        );
      },
    );
  }
}
