import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_first_app/features/tasks/application/providers/auth_provider.dart';

import '../../application/providers/task_providers.dart';
import '../../domain/models/Task.dart';

class TaskScreen extends ConsumerStatefulWidget {
  const TaskScreen({super.key});

  @override
  ConsumerState<TaskScreen> createState() => _TaskScreenState();
}

class _TaskScreenState extends ConsumerState<TaskScreen> {
  final TextEditingController controller = TextEditingController();
  DateTime? _selectedDateTime;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    // 1. Sélection de la date (Année, Mois, Jour)
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (pickedDate == null) return; // L'utilisateur a annulé

    // 2. Sélection de l'heure (Heures, Minutes)
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (pickedTime == null) return; // L'utilisateur a annulé

    // 3. Combinaison parfaite des deux sélections
    setState(() {
      _selectedDateTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    // 1. DÉCLARATION DES VARIABLES EN PREMIER
    final currentUser = ref.watch(firebaseAuthProvider).currentUser;
    final userId = currentUser?.uid ?? '';

    // 2. UTILISATION DES PROVIDERS (Pas besoin d'argument ici car géré dans le provider)
    final tasksAsync = ref.watch(tasksProvider);
    final repo = ref.read(taskRepositoryProvider);
    final filter = ref.watch(filterProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        title: const Text(
          "Task Manager",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_outlined, color: Colors.black54),
            onPressed: () {
              ref.read(authRepositoryProvider).signOut();
            },
          ),
        ],
      ),
      body: tasksAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text("Error: $e")),
        data: (tasks) {
          final total = tasks.length;
          final done = tasks.where((t) => t.isDone).length;
          final active = tasks.where((t) => !t.isDone).length;

          List<Task> filtered = switch (filter) {
            "done" => tasks.where((t) => t.isDone).toList(),
            "active" => tasks.where((t) => !t.isDone).toList(),
            _ => tasks,
          };

          return Column(
            children: [
              const SizedBox(height: 12),

              // ---------------- INPUT CARD ----------------
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: _cardDecoration(),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          decoration: const InputDecoration(
                            hintText: "Add a new task...",
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: Icon(
                          Icons.calendar_month,
                          color: _selectedDateTime != null
                              ? Colors.green
                              : Colors.black54,
                        ),
                        onPressed: _pickDateTime,
                      ),
                      const SizedBox(width: 8),

                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () {
                          if (controller.text.trim().isEmpty) return;

                          // Plus d'erreur ici, on utilise la variable "userId" validée en haut !
                          repo.addTask(
                            Task(
                              id: DateTime.now().millisecondsSinceEpoch
                                  .toString(),
                              title: controller.text.trim(),
                              userId: userId,
                              dueDate: _selectedDateTime,
                            ),
                          );

                          controller.clear();
                        },
                        child: const Text("Add"),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // ---------------- STATS ----------------
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _statCard("Total", total, Colors.black),
                    _statCard("Active", active, Colors.orange),
                    _statCard("Done", done, Colors.green),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // ---------------- FILTERS ----------------
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _filterChip("All", "all", filter),
                    _filterChip("Active", "active", filter),
                    _filterChip("Done", "done", filter),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // ---------------- LIST ----------------
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final task = filtered[index];

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: _cardDecoration(),
                      child: ListTile(
                        leading: Checkbox(
                          value: task.isDone,
                          onChanged: (_) {
                            repo.toggleTask(task.id, task.isDone);
                          },
                        ),
                        title: Text(
                          task.title,
                          style: TextStyle(
                            fontSize: 16,
                            decoration: task.isDone
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        subtitle: task.dueDate != null
                            ? Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.access_time,
                                      size: 14,
                                      color: task.isDone
                                          ? Colors.grey
                                          : Colors.blueGrey,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      // Format simple : JJ/MM/AAAA à HH:mm
                                      "${task.dueDate!.day.toString().padLeft(2, '0')}/"
                                      "${task.dueDate!.month.toString().padLeft(2, '0')}/"
                                      "${task.dueDate!.year} à "
                                      "${task.dueDate!.hour.toString().padLeft(2, '0')}:"
                                      "${task.dueDate!.minute.toString().padLeft(2, '0')}",
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: task.isDone
                                            ? Colors.grey
                                            : Colors.black54,
                                        decoration: task.isDone
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : null,
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () {
                            repo.deleteTask(task.id);
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ---------------- UI HELPERS ----------------

  Widget _statCard(String label, int value, Color color) {
    return Container(
      width: 110,
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Text(
            "$value",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _filterChip(String label, String value, String current) {
    final selected = value == current;

    return GestureDetector(
      onTap: () {
        ref.read(filterProvider.notifier).state = value;
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? Colors.black : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.black12),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.black,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: const [
        BoxShadow(
          color: Color(0x11000000),
          blurRadius: 10,
          offset: Offset(0, 4),
        ),
      ],
    );
  }
}
