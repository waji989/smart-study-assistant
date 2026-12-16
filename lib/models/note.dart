class Note {
  final String id;
  String title;
  String content;
  String? subjectName; // null means "General"
  DateTime updatedAt;

  Note({
    required this.id,
    required this.title,
    required this.content,
    this.subjectName,
    required this.updatedAt,
  });

  String get dateText =>
      '${updatedAt.day}/${updatedAt.month}/${updatedAt.year}';

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'content': content,
    'subjectName': subjectName,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Note.fromJson(Map<String, dynamic> json) {
    return Note(
      id: json['id'] as String,
      title: json['title'] as String,
      content: json['content'] as String,
      subjectName: json['subjectName'] as String?,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
