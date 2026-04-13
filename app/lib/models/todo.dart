class Todo {
  final String id;
  final String text;
  final bool done;
  final String createdBy;
  final String? doneBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Todo({
    required this.id,
    required this.text,
    required this.done,
    required this.createdBy,
    this.doneBy,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Todo.fromJson(Map<String, dynamic> json) => Todo(
        id: json['id'] as String,
        text: json['text'] as String,
        done: json['done'] as bool,
        createdBy: json['created_by'] as String,
        doneBy: json['done_by'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
      );

  Todo copyWith({bool? done, String? text, String? doneBy}) => Todo(
        id: id,
        text: text ?? this.text,
        done: done ?? this.done,
        createdBy: createdBy,
        doneBy: doneBy ?? this.doneBy,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );
}
