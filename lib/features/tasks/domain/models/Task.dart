class Task {
  final String id;
  final String title;
  final bool isDone;
  Task({required this.id, required this.title, this.isDone = false});
  Map<String, dynamic> toMap() {
    return {'id': id, 'title': title, 'isDone': isDone};
  }
}
