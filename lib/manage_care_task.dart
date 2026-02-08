import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'assign_care_task.dart';
import 'approve_task.dart';
import 'task_history.dart';
import 'task_model.dart';

class ManageCareTask extends StatefulWidget {
  final int ownerId;
  final int sitterUserId; // users.id

  const ManageCareTask({
    super.key,
    required this.ownerId,
    required this.sitterUserId,
  });

  @override
  State<ManageCareTask> createState() => _ManageCareTaskState();
}

class _ManageCareTaskState extends State<ManageCareTask> {
  // Match Cat Owner Dashboard styling
  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  List<dynamic> tasks = [];
  bool loading = true;

  final String baseUrl = "http://192.168.100.101/pawsome_care/pawsome_php/";

  @override
  void initState() {
    super.initState();
    fetchTasks();
  }

  Future<void> fetchTasks() async {
    setState(() => loading = true);

    try {
      final url = Uri.parse(
        "${baseUrl}get_owner_tasks.php?owner_id=${widget.ownerId}",
      );
      final res = await http.get(url);

      if (res.body.isEmpty) {
        setState(() {
          tasks = [];
          loading = false;
        });
        return;
      }

      final data = jsonDecode(res.body);

      if (data["status"] == "success") {
        final List all = List<dynamic>.from(data["data"] ?? []);

        // ✅ Keep:
        // - pending
        // - in_progress
        // - completed BUT approval_status = waiting (owner must approve/reject)
        // ✅ Hide:
        // - completed AND approved/rejected (those go to history)
        final filtered = all.where((t) {
          final status = (t["status"] ?? "").toString().toLowerCase();
          final approval = (t["approval_status"] ?? "").toString().toLowerCase();

          if (status == "completed" &&
              (approval == "approved" || approval == "rejected")) {
            return false;
          }
          return true;
        }).toList();

        setState(() {
          tasks = filtered;
          loading = false;
        });
      } else {
        setState(() {
          tasks = [];
          loading = false;
        });
      }
    } catch (e) {
      debugPrint("Owner task error: $e");
      setState(() {
        tasks = [];
        loading = false;
      });
    }
  }

  Future<void> deleteTask(int taskId) async {
    try {
      final url = Uri.parse("${baseUrl}delete_task.php");
      final res = await http.post(url, body: {"task_id": taskId.toString()});
      if (res.body.isEmpty) return;

      final data = jsonDecode(res.body);
      if (data["status"] == "success") {
        fetchTasks();
      }
    } catch (_) {}
  }

  void _openTaskHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const TaskHistory(),
        settings: RouteSettings(arguments: widget.ownerId),
      ),
    );
  }

  // ---------------- Colors / badges ----------------

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case "completed":
        return Colors.green;
      case "in_progress":
        return Colors.blue;
      default:
        return Colors.orange;
    }
  }

  Color _approvalColor(String approval) {
    switch (approval.toLowerCase()) {
      case "approved":
        return Colors.green;
      case "rejected":
        return Colors.red;
      case "waiting":
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color),
      ),
      child: Text(
        text,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: _font,
          color: color,
          fontWeight: FontWeight.w900,
          fontSize: 12,
        ),
      ),
    );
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

  Widget _ghostAction({
    required String text,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.92),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black.withOpacity(0.07)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: _brand),
            const SizedBox(width: 8),
            Text(
              text,
              style: const TextStyle(
                fontFamily: _font,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1A1A1A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _taskCard({
    required Map<String, dynamic> task,
  }) {
    final String catName = (task["cat_name"] ?? "-").toString();
    final List<String> taskList = (task["tasks"] is List)
        ? (task["tasks"] as List).map((x) => x.toString()).toList()
        : <String>[];

    final status = (task["status"] ?? "pending").toString().toLowerCase();
    final approval = (task["approval_status"] ?? "").toString().toLowerCase();

    final bool canEdit = status == "pending";
    final bool canApprove = status == "completed" && approval == "waiting";

    final statusColor = _statusColor(status);
    final approvalColor =
        _approvalColor(approval.isEmpty ? "waiting" : approval);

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
        borderRadius: BorderRadius.circular(22),
        onTap: canApprove
            ? () async {
                final updated = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ApproveTaskPage(
                      task: CareTask.fromJson(Map<String, dynamic>.from(task)),
                    ),
                  ),
                );
                if (updated == true) fetchTasks();
              }
            : null,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _pastelPurple.withOpacity(0.75),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.task_alt_rounded,
                        color: Color(0xFF1A1A1A)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          catName,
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
                            _badge(status, statusColor),
                            if (status == "completed")
                              _badge(
                                approval.isEmpty ? "waiting" : approval,
                                approvalColor,
                              ),
                            if (canApprove)
                              _badge("tap to approve/reject",
                                  Colors.black.withOpacity(0.55)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Actions
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (canEdit)
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.edit_rounded,
                              color: Colors.blue),
                          onPressed: () async {
                            final updated = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AssignCareTask(
                                  ownerId: widget.ownerId,
                                  sitterUserId: widget.sitterUserId,
                                  editMode: true,
                                  existingTask: task,
                                ),
                              ),
                            );
                            if (updated == true) fetchTasks();
                          },
                        ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.delete_rounded,
                            color: Colors.red),
                        onPressed: () =>
                            deleteTask(int.parse(task["id"].toString())),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              _infoRow(
                icon: Icons.checklist_rounded,
                label: 'Tasks',
                value: taskList.isEmpty ? '-' : taskList.join(', '),
              ),
              const SizedBox(height: 8),
              _infoRow(
                icon: Icons.schedule_rounded,
                label: 'Schedule',
                value:
                    "${(task["task_date_only"] ?? "-")} • ${(task["task_time"] ?? "-")}",
              ),
              const SizedBox(height: 8),
              _infoRow(
                icon: Icons.location_on_rounded,
                label: 'Address',
                value: (task["address"] ?? "-").toString(),
              ),

              if (canApprove) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.touch_app_rounded,
                        size: 18, color: Colors.black.withOpacity(0.45)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Tap this card to approve or reject the completed task.',
                        style: TextStyle(
                          fontFamily: _font,
                          fontWeight: FontWeight.w800,
                          color: Colors.black.withOpacity(0.55),
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded,
                        color: Colors.black54),
                  ],
                ),
              ],
            ],
          ),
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

  @override
  Widget build(BuildContext context) {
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
              colors: [_pastelYellow, _pastelPurple, Colors.white],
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
                              'Manage Care Tasks',
                              style: TextStyle(
                                fontFamily: _font,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1A1A1A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Create tasks, track progress, and approve completed work.',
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
                        icon: Icons.add_rounded,
                        onTap: () async {
                          final updated = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AssignCareTask(
                                ownerId: widget.ownerId,
                                sitterUserId: widget.sitterUserId,
                                editMode: false,
                              ),
                            ),
                          );
                          if (updated == true) fetchTasks();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  Align(
                    alignment: Alignment.centerRight,
                    child: _ghostAction(
                      text: 'Task history',
                      icon: Icons.history_rounded,
                      onTap: _openTaskHistory,
                    ),
                  ),

                  const SizedBox(height: 12),

                  if (loading)
                    const Padding(
                      padding: EdgeInsets.only(top: 26),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (tasks.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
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
                                color: _pastelYellow.withOpacity(0.80),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Icon(Icons.inbox_rounded,
                                  color: Color(0xFF1A1A1A)),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'No tasks available.',
                              style: TextStyle(
                                fontFamily: _font,
                                fontWeight: FontWeight.w900,
                                color: Colors.black.withOpacity(0.75),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Tap + to assign a care task to the sitter.',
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
                    for (final t in tasks)
                      _taskCard(task: Map<String, dynamic>.from(t)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
