import 'dart:typed_data';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../models/note.dart';
import '../services/ai_service.dart';
import '../state/app_state.dart';

class ExplainScreen extends StatefulWidget {
  const ExplainScreen({super.key});

  @override
  State<ExplainScreen> createState() => _ExplainScreenState();
}

class _ExplainScreenState extends State<ExplainScreen> {
  static const int _maxBytes = 10 * 1024 * 1024; // 10 MB

  final ImagePicker _imagePicker = ImagePicker();
  final TextEditingController _questionController = TextEditingController();

  Uint8List? _bytes;
  String? _mimeType;
  String? _fileName;
  bool _isImage = true;

  String _mode = 'explain'; // explain, summary or points
  bool _isLoading = false;
  String? _result;
  String? _saveSubject;

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String _imageMime(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > _maxBytes) {
        _showMessage('This image is too large. Please choose a smaller one.');
        return;
      }
      setState(() {
        _bytes = bytes;
        _mimeType = _imageMime(picked.name);
        _fileName = picked.name;
        _isImage = true;
        _result = null;
      });
    } catch (_) {
      _showMessage('Could not open the camera or gallery.');
    }
  }

  Future<void> _pickPdf() async {
    try {
      const typeGroup = XTypeGroup(
        label: 'PDF',
        extensions: ['pdf'],
        mimeTypes: ['application/pdf'],
        uniformTypeIdentifiers: ['com.adobe.pdf'],
      );
      final file = await openFile(acceptedTypeGroups: [typeGroup]);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > _maxBytes) {
        _showMessage(
          'This PDF is larger than 10 MB. Please choose a smaller file.',
        );
        return;
      }
      setState(() {
        _bytes = bytes;
        _mimeType = 'application/pdf';
        _fileName = file.name;
        _isImage = false;
        _result = null;
      });
    } catch (_) {
      _showMessage('Could not open the PDF.');
    }
  }

  void _clearFile() {
    setState(() {
      _bytes = null;
      _mimeType = null;
      _fileName = null;
      _result = null;
    });
  }

  String _buildPrompt() {
    final buffer = StringBuffer(
      'You are a friendly tutor helping a student. The attached file is their study material. ',
    );

    switch (_mode) {
      case 'summary':
        buffer.write(
          'Summarize the content in short, clear bullet points. Keep the key terms and facts. ',
        );
        break;
      case 'points':
        buffer.write(
          'List the most important points, definitions and formulas the student must remember, '
          'as short bullet points. ',
        );
        break;
      default:
        buffer.write(
          'Explain the content step by step in simple language, as if teaching it to a student '
          'seeing it for the first time. Define key terms and give a short example where helpful. '
          'If it contains a problem or exercise, solve it with clear steps. ',
        );
    }

    buffer.write(
      'If part of the file is unclear or unreadable, say so instead of guessing. '
      'Use plain text only, with "-" for bullets and no markdown symbols like ** or #. ',
    );

    final question = _questionController.text.trim();
    if (question.isNotEmpty) {
      buffer.write('The student also asks: $question');
    }
    return buffer.toString();
  }

  Future<void> _askAi() async {
    if (_bytes == null || _mimeType == null) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _result = null;
    });

    try {
      final answer = await AiService.askWithFile(
        prompt: _buildPrompt(),
        bytes: _bytes!,
        mimeType: _mimeType!,
      );
      if (!mounted) return;
      setState(() => _result = answer);
    } catch (e) {
      if (!mounted) return;
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _saveAsNote() {
    if (_result == null) return;
    final name = _fileName ?? 'Material';
    appState.addNote(
      Note(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: 'AI: $name',
        content: _result!,
        subjectName: _saveSubject,
        updatedAt: DateTime.now(),
      ),
    );
    _showMessage('Saved to Notes');
  }

  @override
  Widget build(BuildContext context) {
    final subjects = appState.subjects;

    return Scaffold(
      appBar: AppBar(title: const Text('Explain Material')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Take a photo of your notes or textbook, or upload a PDF, and the AI will explain it.',
          ),
          const SizedBox(height: 16),

          // ----- Pick buttons -----
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera),
                  label: const Text('Camera'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Gallery'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickPdf,
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('PDF'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ----- Preview -----
          if (_bytes != null)
            Card(
              clipBehavior: Clip.antiAlias,
              child: _isImage
                  ? Stack(
                      children: [
                        Container(
                          width: double.infinity,
                          color: Colors.black12,
                          child: Image.memory(
                            _bytes!,
                            height: 240,
                            fit: BoxFit.contain,
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: IconButton.filledTonal(
                            icon: const Icon(Icons.close),
                            onPressed: _clearFile,
                          ),
                        ),
                      ],
                    )
                  : ListTile(
                      leading: const Icon(Icons.picture_as_pdf, size: 36),
                      title: Text(
                        _fileName ?? 'PDF',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text('${(_bytes!.length / 1024).round()} KB'),
                      trailing: IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: _clearFile,
                      ),
                    ),
            ),

          if (_bytes != null) ...[
            const SizedBox(height: 16),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'explain', label: Text('Explain')),
                ButtonSegment(value: 'summary', label: Text('Summarize')),
                ButtonSegment(value: 'points', label: Text('Key points')),
              ],
              selected: {_mode},
              onSelectionChanged: (s) => setState(() => _mode = s.first),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _questionController,
              maxLines: null,
              decoration: const InputDecoration(
                labelText: 'Ask something specific (optional)',
                hintText: 'e.g. Why is step 3 done this way?',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _isLoading ? null : _askAi,
              icon: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(_isLoading ? 'Thinking...' : 'Ask AI'),
            ),
          ],

          // ----- Result -----
          if (_result != null) ...[
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'AI Answer',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SelectableText(
                      _result!,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Save to subject',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('General'),
                  selected: _saveSubject == null,
                  onSelected: (_) => setState(() => _saveSubject = null),
                ),
                ...subjects.map(
                  (s) => ChoiceChip(
                    label: Text(s.name),
                    selected: _saveSubject == s.name,
                    onSelected: (_) => setState(() => _saveSubject = s.name),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: _result!));
                      _showMessage('Copied');
                    },
                    icon: const Icon(Icons.copy),
                    label: const Text('Copy'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _saveAsNote,
                    icon: const Icon(Icons.note_add),
                    label: const Text('Save as note'),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
