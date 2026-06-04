import 'package:cloud_firestore/cloud_firestore.dart';

class TaskDataSource {
  final FirebaseFirestore firestore;
  TaskDataSource(this.firestore);
  Stream<QuerySnapshot> getTasks() {
    return firestore.collection('tasks').snapshots();
  }

  Future<void> addTask(Map<String, dynamic> task) {
    return firestore.collection('tasks').add({
      'title': task['title'],
      'isDone': task['isDone'],
    });
  }

  Future<void> deleteTask(String id) {
    return firestore.collection('tasks').doc(id).delete();
  }

  Future<void> toggleTask(String id, bool isDone) {
    return firestore.collection('tasks').doc(id).update({'isDone': !isDone});
  }
}
