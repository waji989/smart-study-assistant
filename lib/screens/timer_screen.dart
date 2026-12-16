import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/study_session.dart';
import '../state/app_state.dart';

class TimerScreen extends StatefulWidget {
  const TimerScreen({super.key});

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  static const int focusMinutes = 25;
  static const int breakMinutes = 5;
  bool _isFocus = true;
  bool _isRunning = false;
  int _remaining = focusMinutes * 60;
  int _unloggedSeconds = 0;
  String? _subject;
  Timer? _timer;

  int get _total => (_isFocus ? focusMinutes : breakMinutes) * 60;

  String get _timeText {
    final m = (_remaining ~/ 60).toString().padLeft(2, '0');
    final s = (_remaining % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // Save the whole minutes studied so far
  void _logStudy() {
    final minutes = _unloggedSeconds ~/ 60;
    if (minutes > 0) {
      appState.addSession(
        StudySession(
          subjectName: _subject,
          minutes: minutes,
          date: DateTime.now(),
        ),
      );
      _unloggedSeconds -= minutes * 60;
    }
  }

  void _start() {
    if (_isRunning) return;
    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        _remaining--;
        if (_isFocus) _unloggedSeconds++;
      });
      if (_remaining <= 0) {
        _finish();
      }
    });
  }

  void _pause() {
    _timer?.cancel();
    _logStudy();
    setState(() => _isRunning = false);
  }

  void _reset() {
    _timer?.cancel();
    _logStudy();
    setState(() {
      _isRunning = false;
      _unloggedSeconds = 0;
      _remaining = _total;
    });
  }

  void _finish() {
    _timer?.cancel();
    final wasFocus = _isFocus;
    if (wasFocus) _logStudy();
    HapticFeedback.heavyImpact();

    setState(() {
      _isRunning = false;
      _unloggedSeconds = 0;
      _isFocus = !_isFocus;
      _remaining = _total;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasFocus
                ? 'Great work! Time for a $breakMinutes minute break.'
                : 'Break over. Ready to focus again?',
          ),
        ),
      );
    }
  }

  void _switchMode(bool focus) {
    if (focus == _isFocus) return;
    _timer?.cancel();
    _logStudy();
    setState(() {
      _isRunning = false;
      _unloggedSeconds = 0;
      _isFocus = focus;
      _remaining = _total;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _logStudy();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final subjects = appState.subjects;
        final progress = 1 - (_remaining / _total);

        return Scaffold(
          appBar: AppBar(title: const Text('Study Timer')),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: true,
                      label: Text('Focus'),
                      icon: Icon(Icons.school),
                    ),
                    ButtonSegment(
                      value: false,
                      label: Text('Break'),
                      icon: Icon(Icons.coffee),
                    ),
                  ],
                  selected: {_isFocus},
                  onSelectionChanged: (s) => _switchMode(s.first),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: 240,
                  height: 240,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 240,
                        height: 240,
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 10,
                          backgroundColor: Colors.grey.shade300,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _timeText,
                            style: const TextStyle(
                              fontSize: 52,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(_isFocus ? 'Focus time' : 'Break time'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: _isRunning ? _pause : _start,
                      icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
                      label: Text(_isRunning ? 'Pause' : 'Start'),
                    ),
                    const SizedBox(width: 16),
                    OutlinedButton.icon(
                      onPressed: _reset,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reset'),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                if (subjects.isNotEmpty) ...[
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'What are you studying? (optional)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      children: subjects.map((s) {
                        return ChoiceChip(
                          label: Text(s.name),
                          selected: _subject == s.name,
                          onSelected: (selected) {
                            setState(() => _subject = selected ? s.name : null);
                          },
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            Text(
                              '${appState.todayMinutes}',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Text('min today'),
                          ],
                        ),
                        Column(
                          children: [
                            Text(
                              '${appState.totalMinutes}',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Text('min total'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
