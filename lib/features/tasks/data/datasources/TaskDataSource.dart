// ==================== TASK DATA SOURCE ====================
import 'package:cloud_firestore/cloud_firestore.dart';

class TaskDataSource {
  final FirebaseFirestore firestore;
  TaskDataSource(this.firestore);
  static const int pageSize = 20;

  Stream<QuerySnapshot> getTasks(String userId) {
    return firestore
        .collection('tasks')
        .where('userId', isEqualTo: userId)
        .snapshots();
  }

  // ✅ Pagination — Future (pas Stream)
  Future<QuerySnapshot> getTasksPage(
    String userId, {
    DocumentSnapshot? lastDocument,
  }) {
    Query query = firestore
        .collection('tasks')
        .where('userId', isEqualTo: userId)
        .limit(TaskDataSource.pageSize);

    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }

    return query.get();
  }

  Future<void> addTask(Map<String, dynamic> task) {
    // 🔥 On passe directement la Map entière (qui inclut 'id', 'title', 'isDone', 'userId' et 'dueDate')
    return firestore.collection('tasks').doc(task['id']).set(task);
  }

  Future<void> deleteTask(String id) {
    return firestore.collection('tasks').doc(id).delete();
  }

  Future<void> toggleTask(String id, bool isDone) {
    return firestore.collection('tasks').doc(id).update({'isDone': !isDone});
  }
}
