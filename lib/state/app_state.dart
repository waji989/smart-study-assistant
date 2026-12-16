import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/note.dart';
import '../models/study_session.dart';
import '../models/subject.dart';
import '../models/task.dart';

class AppState extends ChangeNotifier {
  final List<Subject> subjects = [];
  final List<Task> tasks = [];
  final List<StudySession> sessions = [];
  final List<Note> notes = [];

  // Total minutes studied today
  int get todayMinutes {
    final now = DateTime.now();
    return sessions
        .where(
          (s) =>
              s.date.year == now.year &&
              s.date.month == now.month &&
              s.date.day == now.day,
        )
        .fold(0, (sum, s) => sum + s.minutes);
  }

  // Total minutes studied ever
  int get totalMinutes => sessions.fold(0, (sum, s) => sum + s.minutes);

  // Load saved data when the app starts
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    final subjectsJson = prefs.getString('subjects');
    if (subjectsJson != null) {
      final list = jsonDecode(subjectsJson) as List;
      subjects
        ..clear()
        ..addAll(list.map((e) => Subject.fromJson(e as Map<String, dynamic>)));
    }

    final tasksJson = prefs.getString('tasks');
    if (tasksJson != null) {
      final list = jsonDecode(tasksJson) as List;
      tasks
        ..clear()
        ..addAll(list.map((e) => Task.fromJson(e as Map<String, dynamic>)));
    }

    final sessionsJson = prefs.getString('sessions');
    if (sessionsJson != null) {
      final list = jsonDecode(sessionsJson) as List;
      sessions
        ..clear()
        ..addAll(
          list.map((e) => StudySession.fromJson(e as Map<String, dynamic>)),
        );
    }

    final notesJson = prefs.getString('notes');
    if (notesJson != null) {
      final list = jsonDecode(notesJson) as List;
      notes
        ..clear()
        ..addAll(list.map((e) => Note.fromJson(e as Map<String, dynamic>)));
    }

    notifyListeners();
  }

  // Save everything to the phone
  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'subjects',
      jsonEncode(subjects.map((s) => s.toJson()).toList()),
    );
    await prefs.setString(
      'tasks',
      jsonEncode(tasks.map((t) => t.toJson()).toList()),
    );
    await prefs.setString(
      'sessions',
      jsonEncode(sessions.map((s) => s.toJson()).toList()),
    );
    await prefs.setString(
      'notes',
      jsonEncode(notes.map((n) => n.toJson()).toList()),
    );
  }

  void _update() {
    notifyListeners();
    _save();
  }

  // ---------- Subjects ----------
  void addSubject(String name) {
    final exists = subjects.any(
      (s) => s.name.toLowerCase() == name.toLowerCase(),
    );
    if (exists) return;
    subjects.add(Subject(name: name));
    _update();
  }

  void deleteSubject(Subject subject) {
    subjects.remove(subject);
    tasks.removeWhere((t) => t.subjectName == subject.name);
    // Notes are kept, they just become "General"
    for (final note in notes) {
      if (note.subjectName == subject.name) {
        note.subjectName = null;
      }
    }
    _update();
  }

  // ---------- Tasks ----------
  void addTask(Task task) {
    tasks.add(task);
    tasks.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    _update();
  }

  void toggleTask(Task task) {
    task.isDone = !task.isDone;
    _update();
  }

  void deleteTask(Task task) {
    tasks.remove(task);
    _update();
  }

  // ---------- Study sessions ----------
  void addSession(StudySession session) {
    sessions.add(session);
    _update();
  }

  // ---------- Notes ----------
  void addNote(Note note) {
    notes.add(note);
    notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    _update();
  }

  void updateNote(
    Note note, {
    required String title,
    required String content,
    String? subjectName,
  }) {
    note.title = title;
    note.content = content;
    note.subjectName = subjectName;
    note.updatedAt = DateTime.now();
    notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    _update();
  }

  void deleteNote(Note note) {
    notes.remove(note);
    _update();
  }
}

// One shared copy used by all screens
final appState = AppState();
