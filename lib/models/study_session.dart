class StudySession {
  final String? subjectName;
  final int minutes;
  final DateTime date;

  StudySession({this.subjectName, required this.minutes, required this.date});

  Map<String, dynamic> toJson() => {
    'subjectName': subjectName,
    'minutes': minutes,
    'date': date.toIso8601String(),
  };

  factory StudySession.fromJson(Map<String, dynamic> json) {
    return StudySession(
      subjectName: json['subjectName'] as String?,
      minutes: json['minutes'] as int,
      date: DateTime.parse(json['date'] as String),
    );
  }
}
