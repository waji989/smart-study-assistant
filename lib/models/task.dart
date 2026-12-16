class Task {
  final String id;
  final String title;
  final String subjectName;
  final String type; // Assignment, Quiz or Exam
  final DateTime dueDate;
  bool isDone;

  Task({
    required this.id,
    required this.title,
    required this.subjectName,
    required this.type,
    required this.dueDate,
    this.isDone = false,
  });

  String get dueText => '${dueDate.day}/${dueDate.month}/${dueDate.year}';

  bool get isOverdue {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return !isDone && dueDate.isBefore(today);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'subjectName': subjectName,
    'type': type,
    'dueDate': dueDate.toIso8601String(),
    'isDone': isDone,
  };

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'] as String,
      title: json['title'] as String,
      subjectName: json['subjectName'] as String,
      type: json['type'] as String,
      dueDate: DateTime.parse(json['dueDate'] as String),
      isDone: json['isDone'] as bool,
    );
  }
}
