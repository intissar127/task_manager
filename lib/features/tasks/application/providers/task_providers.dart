import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:my_first_app/features/tasks/application/providers/auth_provider.dart';
import 'package:my_first_app/features/tasks/data/datasources/TaskDataSource.dart';
import 'package:my_first_app/features/tasks/data/repositories/TaskRepository.dart';
import 'package:my_first_app/features/tasks/domain/models/Task.dart';

/// Firebase instance
final firebaseProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

/// Repository
final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  final firestore = ref.watch(firebaseProvider);
  final dataSource = TaskDataSource(firestore);
  return TaskRepository(dataSource);
});

/// Stream tasks
final tasksProvider = StreamProvider<List<Task>>((ref) {
  final repo = ref.watch(taskRepositoryProvider);
  final currentUser = ref.watch(firebaseAuthProvider).currentUser;
  final userId = currentUser?.uid ?? '';
  return repo.getTasks(userId);
});

/// FILTER STATE
final filterProvider = StateProvider<String>((ref) => "all");

/// FILTERED TASKS (IMPORTANT)
final filteredTasksProvider = Provider<List<Task>>((ref) {
  final filter = ref.watch(filterProvider);
  final tasksAsync = ref.watch(tasksProvider);

  return tasksAsync.maybeWhen(
    data: (tasks) {
      switch (filter) {
        case "done":
          return tasks.where((t) => t.isDone).toList();
        case "active":
          return tasks.where((t) => !t.isDone).toList();
        default:
          return tasks;
      }
    },
    orElse: () => [],
  );
});
