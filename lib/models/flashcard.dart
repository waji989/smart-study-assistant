class Flashcard {
  final String id;
  final String question;
  final String answer;
  final String? subjectName; // null means "General"

  Flashcard({
    required this.id,
    required this.question,
    required this.answer,
    this.subjectName,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'question': question,
    'answer': answer,
    'subjectName': subjectName,
  };

  factory Flashcard.fromJson(Map<String, dynamic> json) {
    return Flashcard(
      id: json['id'] as String,
      question: json['question'] as String,
      answer: json['answer'] as String,
      subjectName: json['subjectName'] as String?,
    );
  }
}
