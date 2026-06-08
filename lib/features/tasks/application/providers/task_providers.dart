import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:my_first_app/features/tasks/application/providers/auth_provider.dart';
import 'package:my_first_app/features/tasks/data/datasources/TaskDataSource.dart';
import 'package:my_first_app/features/tasks/data/repositories/TaskRepository.dart';
import 'package:my_first_app/features/tasks/domain/models/Task.dart';

final firebaseProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  final firestore = ref.watch(firebaseProvider);
  final dataSource = TaskDataSource(firestore);
  return TaskRepository(dataSource);
});

// Stream temps réel — pour l'app normale
final tasksProvider = StreamProvider<List<Task>>((ref) {
  final repo = ref.watch(taskRepositoryProvider);
  final currentUser = ref.watch(firebaseAuthProvider).currentUser;
  final userId = currentUser?.uid ?? '';
  return repo.getTasks(userId);
});

final filterProvider = StateProvider<String>((ref) => "all");

// ✅ PAGINATION — StateNotifier corrigé
class TasksNotifier extends StateNotifier<AsyncValue<List<Task>>> {
  final TaskRepository repo;
  final String userId;

  TasksNotifier(this.repo, this.userId) : super(const AsyncValue.loading()) {
    loadFirstPage();
  }

  DocumentSnapshot? _lastDocument;
  bool _hasMore = true;
  bool _isLoadingMore = false;
  final List<Task> _tasks = [];

  Future<void> loadFirstPage() async {
    try {
      // ✅ Utilise getTasksSnapshot pour garder le DocumentSnapshot
      final snapshot = await repo.getTasksSnapshot(userId);

      _tasks.clear();
      _tasks.addAll(
        snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          data['id'] = doc.id;
          return Task.fromMap(data);
        }),
      );

      _lastDocument = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
      _hasMore = snapshot.docs.length == TaskDataSource.pageSize;

      state = AsyncValue.data(List.from(_tasks));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> loadMore() async {
    if (!_hasMore || _isLoadingMore || _lastDocument == null) return;
    _isLoadingMore = true;

    try {
      final snapshot = await repo.getTasksSnapshot(
        userId,
        lastDocument: _lastDocument,
      );

      final newTasks = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return Task.fromMap(data);
      }).toList();

      _tasks.addAll(newTasks);
      _lastDocument = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
      _hasMore = snapshot.docs.length == TaskDataSource.pageSize;

      state = AsyncValue.data(List.from(_tasks));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    } finally {
      _isLoadingMore = false;
    }
  }

  bool get hasMore => _hasMore;
}

final tasksNotifierProvider =
    StateNotifierProvider<TasksNotifier, AsyncValue<List<Task>>>((ref) {
      final repo = ref.watch(taskRepositoryProvider);
      final userId = ref.watch(firebaseAuthProvider).currentUser?.uid ?? '';
      return TasksNotifier(repo, userId);
    });
