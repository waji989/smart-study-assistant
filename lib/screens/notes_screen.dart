import 'package:flutter/material.dart';
import '../state/app_state.dart';
import 'note_editor_screen.dart';
import 'flashcards_screen.dart';
import 'explain_screen.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  String? _filter; // null means "All"

  void _openEditor([note]) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => NoteEditorScreen(note: note)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final subjects = appState.subjects;

        // If the filtered subject was deleted, go back to "All"
        final activeFilter = subjects.any((s) => s.name == _filter)
            ? _filter
            : null;

        final notes = appState.notes
            .where((n) => activeFilter == null || n.subjectName == activeFilter)
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Notes'),
            actions: [
              IconButton(
                icon: const Icon(Icons.document_scanner_outlined),
                tooltip: 'Explain material',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ExplainScreen()),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.style_outlined),
                tooltip: 'Flashcards',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const FlashcardsScreen()),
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
                      ...subjects.map((s) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(s.name),
                            selected: activeFilter == s.name,
                            onSelected: (_) => setState(() => _filter = s.name),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              Expanded(
                child: notes.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.note_outlined,
                              size: 64,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 12),
                            Text('No notes yet. Tap + to write one.'),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: notes.length,
                        itemBuilder: (context, index) {
                          final note = notes[index];
                          return Card(
                            child: ListTile(
                              title: Text(
                                note.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (note.content.isNotEmpty)
                                    Text(
                                      note.content,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${note.subjectName ?? 'General'} • ${note.dateText}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                              isThreeLine: note.content.isNotEmpty,
                              onTap: () => _openEditor(note),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _openEditor(),
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}
