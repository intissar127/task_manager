import 'dart:convert';

import 'package:my_first_app/features/tasks/data/datasources/TaskDataSource.dart';
import 'package:my_first_app/features/tasks/domain/models/Task.dart';

class TaskRepository {
  final TaskDataSource dataSource;
  TaskRepository(this.dataSource);
  Stream<List<Task>> getTasks(String userId) {
    return dataSource.getTasks(userId).map((snapshot) {
      // return snapshot.docs
      //     .map(
      //       (doc) => Task(
      //         id: doc.id,
      //         title: doc['title'],
      //         isDone: doc['isDone'],
      //         userId: doc['userId'],
      //       ),
      //     )
      //     .where((element) => element.userId == userId)
      //     .toList();
      print("🔥 Nombre de docs reçus de Firestore : ${snapshot.docs.length}");
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        print("➡️ Données brutes d'un doc : $data");
        data['id'] = doc.id;
        return Task.fromMap(data);
      }).toList();
    });
  }

  Future<void> addTask(Task task) {
    return dataSource.addTask(task.toMap());
  }

  Future<void> deleteTask(String id) {
    return dataSource.deleteTask(id);
  }

  Future<void> toggleTask(String id, bool isDone) {
    return dataSource.toggleTask(id, isDone);
  }
}
