import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart'; // 🔥 INDISPENSABLE pour utiliser PieChart
import 'package:my_first_app/features/tasks/application/providers/auth_provider.dart';
import 'package:my_first_app/features/tasks/services/notification_service.dart';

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
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (pickedDate == null) return;

    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (pickedTime == null) return;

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
    final currentUser = ref.watch(firebaseAuthProvider).currentUser;
    final userId = currentUser?.uid ?? '';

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

              // ---------------- 1. INPUT CARD ----------------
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
                        onPressed: () async {
                          if (controller.text.trim().isEmpty) return;

                          final String taskTitle = controller.text.trim();
                          final DateTime? dateToSchedule = _selectedDateTime;
                          final int taskId =
                              DateTime.now().millisecondsSinceEpoch;

                          try {
                            await repo.addTask(
                              Task(
                                id: taskId.toString(),
                                title: taskTitle,
                                userId: userId,
                                dueDate: dateToSchedule,
                              ),
                            );

                            if (dateToSchedule != null) {
                              await NotificationService.scheduleNotification(
                                id: taskId % 100000,
                                title: 'Rappel de tâche',
                                body: taskTitle,
                                scheduledDate: dateToSchedule,
                              );
                            }
                          } catch (e) {
                            print("❌ Erreur: $e");
                            // optionnel : affiche un snackbar
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text("Erreur: $e")),
                              );
                            }
                          } finally {
                            // ✅ finally s'exécute TOUJOURS — même si une exception est levée
                            controller.clear();
                            setState(() {
                              _selectedDateTime = null;
                            });
                          }
                        },
                        child: const Text("Add"),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // ---------------- 2. GRAPHIC PIE CHART ----------------
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildPieChart(active, done), // 🔥 Placé juste ici
              ),

              const SizedBox(height: 12),

              // ---------------- 3. STATS CARDS (CONSERVÉES !) ----------------
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _statCard("Total", total, Colors.black87),
                    _statCard("Active", active, Colors.orange),
                    _statCard("Done", done, Colors.green),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // ---------------- 4. FILTERS ----------------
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

              // ---------------- 5. LIST ----------------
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

  // 🟢 Méthode du PieChart insérée proprement dans la structure de la classe
  Widget _buildPieChart(int activeCount, int doneCount) {
    final int total = activeCount + doneCount;
    print(
      "📊 Construction du PieChart avec $activeCount actifs, $doneCount faits (total: $total)",
    );

    if (total == 0) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: _cardDecoration(),
        child: const Center(
          child: Text(
            "No tasks available to show statistics",
            style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
          ),
        ),
      );
    }

    final double activePercentage = (activeCount / total) * 100;
    final double donePercentage = (doneCount / total) * 100;

    return Container(
      height:
          140, // 💡 Réduit légèrement à 140 pour un rendu combiné super élégant !
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: PieChart(
              PieChartData(
                sectionsSpace: 4,
                centerSpaceRadius:
                    25, // Un peu plus compact pour s'aligner avec les cartes
                sections: [
                  PieChartSectionData(
                    showTitle: activeCount > 0,
                    color: Colors.orange,
                    value: activeCount > 0 ? activeCount.toDouble() : 0.01,
                    title: '${activePercentage.toStringAsFixed(0)}%',
                    radius: 30,
                    titleStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  PieChartSectionData(
                    showTitle: doneCount > 0,
                    color: Colors.green,
                    value: doneCount > 0 ? doneCount.toDouble() : 0.01,
                    title: '${donePercentage.toStringAsFixed(0)}%',
                    radius: 30,
                    titleStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLegendItem(Colors.orange, "Active", activeCount),
                const SizedBox(height: 8),
                _buildLegendItem(Colors.green, "Done", doneCount),
                const SizedBox(height: 8),
                Text(
                  "Total: $total",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String title, int count) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          "$title ($count)",
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
        ),
      ],
    );
  }

  Widget _statCard(String label, int value, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: _cardDecoration(),
        child: Column(
          children: [
            Text(
              "$value",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.black54,
              ),
            ),
          ],
        ),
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
