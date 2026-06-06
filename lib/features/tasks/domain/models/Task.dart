class Task {
  final String id;
  final String title;
  final bool isDone;
  final String userId;

  Task({
    required this.id,
    required this.title,
    this.isDone = false,
    required this.userId,
  });
  Map<String, dynamic> toMap() {
    return {'id': id, 'title': title, 'isDone': isDone, 'userId': userId};
  }
}
