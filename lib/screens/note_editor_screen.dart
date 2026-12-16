import 'package:flutter/material.dart';
import '../models/note.dart';
import '../state/app_state.dart';
import '../services/ai_service.dart';

class NoteEditorScreen extends StatefulWidget {
  final Note? note; // null means a new note

  const NoteEditorScreen({super.key, this.note});

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  String? _subject;

  bool get _isEditing => widget.note != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note?.title ?? '');
    _contentController = TextEditingController(
      text: widget.note?.content ?? '',
    );
    _subject = widget.note?.subjectName;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _save() {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    // Nothing written, so nothing to save
    if (title.isEmpty && content.isEmpty) {
      Navigator.pop(context);
      return;
    }

    final finalTitle = title.isEmpty ? 'Untitled' : title;

    if (_isEditing) {
      appState.updateNote(
        widget.note!,
        title: finalTitle,
        content: content,
        subjectName: _subject,
      );
    } else {
      appState.addNote(
        Note(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: finalTitle,
          content: content,
          subjectName: _subject,
          updatedAt: DateTime.now(),
        ),
      );
    }
    Navigator.pop(context);
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete note?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      appState.deleteNote(widget.note!);
      if (mounted) Navigator.pop(context);
    }
  }

  bool _isSummarizing = false;

  Future<void> _summarize() async {
    final text = _contentController.text.trim();
    if (text.length < 40) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Write a longer note first.')),
      );
      return;
    }

    setState(() => _isSummarizing = true);
    try {
      final result = await AiService.ask(
        'Summarize the following study notes in short, clear bullet points. '
        'Keep the key terms and facts. Do not add information that is not in the notes. '
        'Use plain text only, with "-" for bullets and no markdown symbols like ** or #.\n\n'
        'Notes:\n$text',
      );
      if (!mounted) return;
      _showSummary(result);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isSummarizing = false);
    }
  }

  void _showSummary(String summary) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (context, scrollController) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'AI Summary',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  child: SelectableText(
                    summary,
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      child: const Text('Close'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        _contentController.text =
                            '${_contentController.text.trimRight()}\n\nSummary:\n$summary';
                        Navigator.pop(sheetContext);
                      },
                      child: const Text('Add to note'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subjects = appState.subjects;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Note' : 'New Note'),
        actions: [
          if (_isEditing)
            _isSummarizing
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton(
                    icon: const Icon(Icons.auto_awesome),
                    tooltip: 'Summarize with AI',
                    onPressed: _summarize,
                  ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _confirmDelete,
          ),
          IconButton(
            icon: const Icon(Icons.check),
            tooltip: 'Save',
            onPressed: _save,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _titleController,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            decoration: const InputDecoration(
              hintText: 'Title',
              border: InputBorder.none,
            ),
          ),
          const Divider(),
          const SizedBox(height: 8),
          const Text('Subject', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('General'),
                selected: _subject == null,
                onSelected: (_) => setState(() => _subject = null),
              ),
              ...subjects.map((s) {
                return ChoiceChip(
                  label: Text(s.name),
                  selected: _subject == s.name,
                  onSelected: (_) => setState(() => _subject = s.name),
                );
              }),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _contentController,
            textCapitalization: TextCapitalization.sentences,
            minLines: 10,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            decoration: const InputDecoration(
              hintText: 'Write your note here...',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }
}
