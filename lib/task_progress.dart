import 'package:flutter/material.dart';
import 'complete_task.dart';
import 'view_completed_task.dart';
import 'api_service.dart';
import 'task_model.dart';

class TaskProgress extends StatefulWidget {
  final int sitterId; // cat_sitters.id

  const TaskProgress({super.key, required this.sitterId});

  @override
  State<TaskProgress> createState() => _TaskProgressState();
}

class _TaskProgressState extends State<TaskProgress> {
  // Match ManageCareTask styling
  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);
  // Background requested: purple + yellow
  static const Color _pastelPurple = Color(0xFFD9CCFF);
  static const Color _pastelPink = Color.fromARGB(255, 249, 255, 200);

  String selectedTab = "In Progress";

  List<CareTask> pending = [];
  List<CareTask> inProgress = [];
  List<CareTask> completed = [];

  bool loading = true;

  @override
  void initState() {
    super.initState();
    fetchTasks();
  }

  Future<void> fetchTasks() async {
    setState(() => loading = true);

    try {
      final res = await ApiService.getJson(
        "get_sitter_tasks.php?sitter_id=${widget.sitterId}",
      );

      if (res["status"] == "success") {
        final List data = (res["data"] as List?) ?? [];

        final allTasks = data.map((raw) {
          final Map<String, dynamic> m = Map<String, dynamic>.from(raw);

          if (m["progress"] is List) {
            m["progress"] = {};
          }

          if (m["evidence"] is! List) {
            m["evidence"] = [];
          }

          if (m["tasks"] is! List) {
            m["tasks"] = [];
          }

          return CareTask.fromJson(m);
        }).toList();

        pending = allTasks.where((t) => t.status == "pending").toList();
        inProgress = allTasks.where((t) => t.status == "in_progress").toList();
        completed = allTasks.where((t) => t.status == "completed").toList();
      } else {
        pending = [];
        inProgress = [];
        completed = [];
      }
    } catch (e) {
      debugPrint("Error loading sitter tasks: $e");
      pending = [];
      inProgress = [];
      completed = [];
    }

    setState(() => loading = false);
  }

  // ---------------- UI helpers (dashboard style) ----------------

  Widget _iconSquareButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.95),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Icon(icon, size: 20, color: const Color(0xFF1A1A1A)),
      ),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.55)),
      ),
      child: Text(
        text,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: _font,
          color: color,
          fontWeight: FontWeight.w900,
          fontSize: 12,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  Widget _infoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: _brand),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(
            fontFamily: _font,
            fontWeight: FontWeight.w900,
            color: Colors.black.withOpacity(0.75),
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w800,
              color: Colors.black.withOpacity(0.70),
            ),
          ),
        ),
      ],
    );
  }

  // Supports BOTH progress formats:
  // - progress["0"] == true (index key)
  // - progress["Task text"] == true
  bool _isTaskDone({
    required CareTask task,
    required int index,
    required String taskText,
  }) {
    if (task.progress["$index"] == true) return true;
    if (task.progress[taskText] == true) return true;
    return false;
  }

  int _doneCount(CareTask task) {
    if (task.tasks.isEmpty) return 0;
    int done = 0;
    for (int i = 0; i < task.tasks.length; i++) {
      if (_isTaskDone(task: task, index: i, taskText: task.tasks[i])) done++;
    }
    return done;
  }

  double _progressValue(CareTask task) {
    if (task.tasks.isEmpty) return 0;
    final done = _doneCount(task);
    return done / task.tasks.length;
  }

  /// ✅ FIX: waiting should NOT be green.
  /// Approved = green, Rejected = red, Waiting = blueGrey
  Color _chipColorForTask(CareTask task) {
    if (task.status == "completed") {
      final a = (task.approvalStatus ?? "").toLowerCase().trim();
      if (a == "approved") return Colors.green;
      if (a == "rejected") return Colors.red;
      return Colors.blueGrey; // ✅ WAITING
    }
    if (task.status == "in_progress") return Colors.orange;
    return Colors.grey;
  }

  String _chipLabelForTask(CareTask task) {
    if (task.status == "completed") {
      final a = (task.approvalStatus ?? "").toLowerCase().trim();
      if (a == "approved") return "APPROVED";
      if (a == "rejected") return "REJECTED";
      return "WAITING";
    }
    if (task.status == "in_progress") return "IN PROGRESS";
    return "PENDING";
  }

  IconData _statusIcon(CareTask task) {
    if (task.status == "completed") return Icons.check_circle;
    if (task.status == "in_progress") return Icons.timelapse;
    return Icons.schedule;
  }

  @override
  Widget build(BuildContext context) {
    List<CareTask> currentList;

    if (selectedTab == "Pending") {
      currentList = pending;
    } else if (selectedTab == "Completed") {
      currentList = completed;
    } else {
      currentList = inProgress;
    }

    final tabCount = selectedTab == "Pending"
        ? pending.length
        : selectedTab == "Completed"
            ? completed.length
            : inProgress.length;

    final baseTheme = Theme.of(context);
    final themed = baseTheme.copyWith(
      textTheme: baseTheme.textTheme.apply(fontFamily: _font),
    );

    return Theme(
      data: themed,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color.fromARGB(255, 251, 255, 200), _pastelPurple, Colors.white],
              stops: [0.0, 0.55, 1.0],
            ),
          ),
          child: SafeArea(
            child: RefreshIndicator(
              onRefresh: fetchTasks,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                children: [
                  Row(
                    children: [
                      _iconSquareButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        onTap: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Task Progress',
                              style: TextStyle(
                                fontFamily: _font,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1A1A1A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Track your tasks by status and open details.',
                              style: TextStyle(
                                fontFamily: _font,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.black.withOpacity(0.55),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      _iconSquareButton(
                        icon: Icons.refresh_rounded,
                        onTap: loading ? () {} : fetchTasks,
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // ✅ KEEP SAME TAB DESIGN (layout preserved)
                  _buildTabs(),

                  const SizedBox(height: 14),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            "$selectedTab ($tabCount)",
                            style: const TextStyle(
                              fontFamily: _font,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                        ),
                        if (loading)
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2.2),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  if (loading)
                    Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.94),
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.06),
                                blurRadius: 14,
                                offset: const Offset(0, 10),
                              )
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2.2),
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Loading tasks…',
                                style: TextStyle(
                                  fontFamily: _font,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF1A1A1A),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else if (currentList.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.94),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.06),
                              blurRadius: 14,
                              offset: const Offset(0, 10),
                            )
                          ],
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: const Color.fromARGB(255, 250, 255, 116).withOpacity(0.80),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Icon(Icons.inbox_rounded,
                                  color: Color(0xFF1A1A1A)),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'No tasks in this tab.',
                              style: TextStyle(
                                fontFamily: _font,
                                fontWeight: FontWeight.w900,
                                color: Colors.black.withOpacity(0.75),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Pull down to refresh, or switch tabs to see other tasks.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: _font,
                                fontWeight: FontWeight.w800,
                                color: Colors.black.withOpacity(0.55),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    for (final task in currentList)
                      _buildTaskCard(
                        context,
                        task,
                        onTap: () {
                          // ✅ Completed: view-only page
                          if (task.status == "completed") {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ViewCompletedTaskPage(
                                  task: task,
                                ),
                              ),
                            );
                            return;
                          }

                          // Pending / In progress: same as before
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CompleteTaskPage(
                                task: task.toJson(),
                              ),
                            ),
                          ).then((updated) {
                            if (updated == true) fetchTasks();
                          });
                        },
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ✅ KEEP SAME TAB DESIGN (unchanged)
  Widget _buildTabs() {
    final tabs = ["In Progress", "Completed", "Pending"];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(40),
        ),
        child: Row(
          children: tabs.map((tab) {
            final isSelected = (selectedTab == tab);

            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => selectedTab = tab),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? const LinearGradient(
                            colors: [
                              Color.fromARGB(255, 218, 174, 250),
                              Color.fromARGB(255, 248, 255, 202),
                            ],
                          )
                        : null,
                    color: isSelected ? null : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: Text(
                    tab,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: _font,
                      color: isSelected ? Colors.white : Colors.grey.shade700,
                      fontSize: 15,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildTaskCard(BuildContext context, CareTask task,
      {required VoidCallback onTap}) {
    final done = _doneCount(task);
    final total = task.tasks.length;
    final progressValue = _progressValue(task);

    final chipColor = _chipColorForTask(task);
    final chipLabel = _chipLabelForTask(task);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: Colors.white.withOpacity(0.94),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 14,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _pastelPurple.withOpacity(0.70),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(_statusIcon(task),
                        color: const Color(0xFF1A1A1A)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.catName.isNotEmpty ? task.catName : "Cat",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: _font,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF1A1A1A),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _badge(chipLabel, chipColor),
                            if (task.status == "in_progress")
                              _badge("$done / $total done",
                                  Colors.black.withOpacity(0.55)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right_rounded,
                      color: Colors.black54),
                ],
              ),

              const SizedBox(height: 12),

              _infoRow(
                icon: Icons.schedule_rounded,
                label: 'Schedule',
                value:
                    "${task.date.isNotEmpty ? task.date : '-'} • ${(task.time?.isNotEmpty == true) ? task.time! : '-'}",
              ),
              const SizedBox(height: 8),
              _infoRow(
                icon: Icons.location_on_rounded,
                label: 'Address',
                value: task.address.isNotEmpty ? task.address : '-',
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.checklist_rounded,
                      size: 18, color: _brand),
                  const SizedBox(width: 8),
                  Text(
                    "$total task(s)",
                    style: TextStyle(
                      fontFamily: _font,
                      fontWeight: FontWeight.w900,
                      color: Colors.black.withOpacity(0.70),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(Icons.photo_rounded, size: 18, color: _brand),
                  const SizedBox(width: 8),
                  Text(
                    "${task.evidence.length} photo(s)",
                    style: TextStyle(
                      fontFamily: _font,
                      fontWeight: FontWeight.w900,
                      color: Colors.black.withOpacity(0.70),
                    ),
                  ),
                ],
              ),

              if (task.status == "in_progress") ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 7,
                    value: total == 0 ? 0 : progressValue,
                    backgroundColor: Colors.black.withOpacity(0.08),
                  ),
                ),
              ],

              if (task.status == "pending") ...[
                const SizedBox(height: 10),
                Text(
                  "Tap to start working on this task",
                  style: TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w800,
                    color: Colors.black.withOpacity(0.55),
                  ),
                ),
              ],

              if (task.status == "completed") ...[
                const SizedBox(height: 10),
                Text(
                  "Tap to view details",
                  style: TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w800,
                    color: Colors.black.withOpacity(0.55),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
