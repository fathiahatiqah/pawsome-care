import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class AssignCareTask extends StatefulWidget {
  final int ownerId;
  final int sitterUserId;

  final bool editMode;
  final Map<String, dynamic>? existingTask;

  const AssignCareTask({
    super.key,
    required this.ownerId,
    required this.sitterUserId,
    required this.editMode,
    this.existingTask,
  });

  @override
  State<AssignCareTask> createState() => _AssignCareTaskState();
}

class _AssignCareTaskState extends State<AssignCareTask> {
  // Match Cat Owner Dashboard styling
  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  final String baseUrl = "http://192.168.100.101/pawsome_care/pawsome_php/";

  bool _loadingCats = true;
  bool _saving = false;

  List<dynamic> catList = [];
  int? selectedCatId;

  List<TextEditingController> taskControllers = [TextEditingController()];

  DateTime? selectedDate;
  TimeOfDay? selectedTime;

  final TextEditingController addressCtrl = TextEditingController();
  final TextEditingController noteCtrl = TextEditingController();

  final DateFormat _dateDisplay = DateFormat('EEE, d MMM yyyy');

  @override
  void initState() {
    super.initState();
    loadCats().then((_) {
      if (widget.editMode) {
        loadExistingTask();
      }
    });
  }

  @override
  void dispose() {
    for (final c in taskControllers) {
      c.dispose();
    }
    addressCtrl.dispose();
    noteCtrl.dispose();
    super.dispose();
  }

  Future<void> loadCats() async {
    if (mounted) setState(() => _loadingCats = true);
    try {
      final url =
          Uri.parse("${baseUrl}get_owner_cats.php?owner_id=${widget.ownerId}");
      final res = await http.get(url);

      final parsed = _safeParseJson(res.body);
      if (parsed == null) {
        _showSnack("Server returned non-JSON:\n${_short(res.body)}");
        return;
      }

      if (parsed["status"] == "success") {
        setState(() => catList = parsed["data"] ?? []);
      } else {
        _showSnack((parsed["message"] ?? "Failed to load cats").toString());
      }
    } finally {
      if (mounted) setState(() => _loadingCats = false);
    }
  }

  void loadExistingTask() {
    final t = widget.existingTask!;

    selectedCatId = int.tryParse(t["cat_id"].toString());
    // Prevent DropdownButton "value not in items" crash
    if (selectedCatId != null && !catList.any((c) => int.tryParse(c["id"].toString()) == selectedCatId)) {
      selectedCatId = null;
    }
    addressCtrl.text = (t["address"] ?? "").toString();
    noteCtrl.text = (t["note"] ?? "").toString();

    for (final c in taskControllers) {
      c.dispose();
    }

    final rawTasks = (t["tasks"] is List) ? (t["tasks"] as List) : [];
    taskControllers = rawTasks
        .map((task) => TextEditingController(text: task.toString()))
        .toList();
    if (taskControllers.isEmpty) {
      taskControllers = [TextEditingController()];
    }

    selectedDate = DateTime.tryParse((t["task_date_only"] ?? "").toString());

    try {
      final timeStr = (t["task_time"] ?? "").toString();
      if (timeStr.isNotEmpty) {
        if (timeStr.contains("AM") || timeStr.contains("PM")) {
          selectedTime = TimeOfDay.fromDateTime(DateFormat.jm().parse(timeStr));
        } else {
          final parts = timeStr.split(":");
          if (parts.length >= 2) {
            selectedTime = TimeOfDay(
              hour: int.parse(parts[0]),
              minute: int.parse(parts[1]),
            );
          }
        }
      }
    } catch (_) {}

    setState(() {});
  }

  Map<String, dynamic>? _safeParseJson(String body) {
    final trimmed = body.trimLeft();
    if (trimmed.startsWith("<")) return null;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return decoded.cast<String, dynamic>();
      return {"status": "error", "message": "Unexpected JSON format"};
    } catch (_) {
      return null;
    }
  }

  String _short(String s, {int max = 350}) {
    final t = s.trim();
    if (t.length <= max) return t;
    return "${t.substring(0, max)}...";
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg, style: const TextStyle(fontFamily: _font))),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            textTheme: Theme.of(context).textTheme.apply(fontFamily: _font),
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: _pastelPurple,
                  secondary: _pastelYellow,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() => selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: selectedTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            textTheme: Theme.of(context).textTheme.apply(fontFamily: _font),
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: _pastelPurple,
                  secondary: _pastelYellow,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() => selectedTime = picked);
    }
  }

  Future<void> saveTask() async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      final tasks = taskControllers
          .map((c) => c.text.trim())
          .where((t) => t.isNotEmpty)
          .toList();

      if (selectedCatId == null || tasks.isEmpty) {
        _showSnack("Please select a cat and add tasks.");
        return;
      }

      // ✅ REQUIRED for BOTH assign and edit
      if (selectedDate == null) {
        _showSnack("Date is required.");
        return;
      }
      if (selectedTime == null) {
        _showSnack("Time is required.");
        return;
      }

      if (addressCtrl.text.trim().isEmpty) {
        _showSnack("Address is required.");
        return;
      }

      final url = Uri.parse(
        widget.editMode ? "${baseUrl}update_task.php" : "${baseUrl}add_task.php",
      );

      final Map<String, String> body = {
        "owner_id": widget.ownerId.toString(),
        "cat_id": selectedCatId.toString(),
        "tasks": jsonEncode(tasks),
        "address": addressCtrl.text.trim(),
        "note": noteCtrl.text.trim(),
        "date": selectedDate!.toIso8601String().split("T")[0],
        "time": selectedTime!.format(context),
      };

      if (widget.editMode) {
        body["task_id"] = widget.existingTask!["id"].toString();

        // update_task.php expects sitter_id (cat_sitters.id)
        final sitterId = widget.existingTask!["sitter_id"]?.toString();
        if (sitterId == null || sitterId.isEmpty) {
          _showSnack("Missing sitter_id for editing task.");
          return;
        }
        body["sitter_id"] = sitterId;
      } else {
        // add_task.php expects sitter_user_id (users.id)
        body["sitter_user_id"] = widget.sitterUserId.toString();
      }

      final res = await http.post(url, body: body);

      final parsed = _safeParseJson(res.body);
      if (parsed == null) {
        _showSnack(
          "Server error (non-JSON):\n${_short(res.body)}",
        );
        return;
      }

      if (parsed["status"] == "success") {
        if (!mounted) return;
        Navigator.pop(context, true);
      } else {
        _showSnack(parsed["message"]?.toString() ?? "Error saving task");
      }
    } catch (e) {
      _showSnack("Save failed: $e");
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ---------------- UI helpers (dashboard style) ----------------

  InputDecoration _inputDec(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white.withOpacity(0.95),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide:
            BorderSide(color: _pastelPurple.withOpacity(0.9), width: 1.4),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );
  }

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

  Widget _dashboardCard({
    required String title,
    required IconData icon,
    required Color accent,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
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
      child: Stack(
        children: [
          Positioned(
            right: -18,
            top: -18,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: accent.withOpacity(0.60),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: accent.withOpacity(0.75),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(icon, color: const Color(0xFF1A1A1A)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontFamily: _font,
                          fontWeight: FontWeight.w900,
                          fontSize: 15.5,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _primaryButton({
    required String text,
    required VoidCallback? onTap,
  }) {
    final disabled = onTap == null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          height: 54,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: disabled
                ? LinearGradient(
                    colors: [Colors.grey.shade300, Colors.grey.shade200],
                  )
                : LinearGradient(
                    colors: [
                      _pastelPurple.withOpacity(0.95),
                      _pastelYellow.withOpacity(0.95)
                    ],
                  ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.10),
                blurRadius: 14,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Center(
            child: Text(
              text,
              style: const TextStyle(
                fontFamily: _font,
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: Colors.black87,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ghostAction({
    required String text,
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    final disabled = onTap == null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: disabled
              ? Colors.white.withOpacity(0.50)
              : Colors.white.withOpacity(0.92),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black.withOpacity(0.07)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: disabled ? Colors.black26 : _brand),
            const SizedBox(width: 8),
            Text(
              text,
              style: TextStyle(
                fontFamily: _font,
                fontWeight: FontWeight.w900,
                color: disabled ? Colors.black26 : const Color(0xFF1A1A1A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _dateLabel(DateTime? d) {
    if (d == null) return 'Not selected';
    return _dateDisplay.format(d);
  }

  String _timeLabel(TimeOfDay? t) {
    if (t == null) return 'Not selected';
    return t.format(context);
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.editMode ? "Edit Task" : "Assign Care Task";
    final subtitle = widget.editMode
        ? "Update schedule, tasks, and location details."
        : "Set a schedule so the sitter knows when to work.";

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
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Row(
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
                            Text(
                              title,
                              style: const TextStyle(
                                fontFamily: _font,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1A1A1A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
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
                    ],
                  ),
                ),
                Expanded(
                  child: _loadingCats
                      ? const Center(child: CircularProgressIndicator())
                      : catList.isEmpty
                          ? Center(
                              child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 10, 16, 16),
                                child: _dashboardCard(
                                  title: 'No cats found',
                                  icon: Icons.pets_rounded,
                                  accent: _pastelPurple,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        'No cats found for this owner.',
                                        style: TextStyle(
                                          fontFamily: _font,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.black.withOpacity(0.60),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      _ghostAction(
                                        text: 'Refresh',
                                        icon: Icons.refresh_rounded,
                                        onTap: loadCats,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          : SingleChildScrollView(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 6, 16, 18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _dashboardCard(
                                    title: 'Cat',
                                    icon: Icons.pets_rounded,
                                    accent: _pastelPurple,
                                    child: DropdownButtonFormField<int?>(
                                      initialValue: selectedCatId,
                                      isExpanded: true,
                                      decoration: _inputDec('Select cat'),
                                      items: catList.map((c) {
                                        final id =
                                            int.tryParse(c["id"].toString()) ??
                                                0;
                                        return DropdownMenuItem<int?>(
                                          value: id == 0 ? null : id,
                                          enabled: id != 0,
                                          child: Text(
                                            (c["cat_name"] ?? "-").toString(),
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontFamily: _font,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                      onChanged: (v) =>
                                          setState(() => selectedCatId = v),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  _dashboardCard(
                                    title: 'Schedule',
                                    icon: Icons.schedule_rounded,
                                    accent: _pastelYellow,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Date *',
                                          style: TextStyle(
                                            fontFamily: _font,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.black
                                                .withOpacity(0.75),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 14, vertical: 12),
                                          decoration: BoxDecoration(
                                            color:
                                                Colors.white.withOpacity(0.95),
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            border: Border.all(
                                              color:
                                                  Colors.black.withOpacity(0.07),
                                            ),
                                          ),
                                          child: Text(
                                            _dateLabel(selectedDate),
                                            style: const TextStyle(
                                              fontFamily: _font,
                                              fontWeight: FontWeight.w900,
                                              color: Color(0xFF1A1A1A),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        _ghostAction(
                                          text: 'Pick date',
                                          icon: Icons.date_range_rounded,
                                          onTap: _pickDate,
                                        ),
                                        const SizedBox(height: 14),
                                        Text(
                                          'Time *',
                                          style: TextStyle(
                                            fontFamily: _font,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.black
                                                .withOpacity(0.75),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 14, vertical: 12),
                                          decoration: BoxDecoration(
                                            color:
                                                Colors.white.withOpacity(0.95),
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            border: Border.all(
                                              color:
                                                  Colors.black.withOpacity(0.07),
                                            ),
                                          ),
                                          child: Text(
                                            _timeLabel(selectedTime),
                                            style: const TextStyle(
                                              fontFamily: _font,
                                              fontWeight: FontWeight.w900,
                                              color: Color(0xFF1A1A1A),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        _ghostAction(
                                          text: 'Pick time',
                                          icon: Icons.access_time_rounded,
                                          onTap: _pickTime,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  _dashboardCard(
                                    title: 'Tasks',
                                    icon: Icons.checklist_rounded,
                                    accent: _pastelPurple,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        ...List.generate(taskControllers.length,
                                            (i) {
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                                bottom: 10),
                                            child: Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  child: TextField(
                                                    controller:
                                                        taskControllers[i],
                                                    decoration: _inputDec(
                                                        'Task ${i + 1}'),
                                                    style: const TextStyle(
                                                      fontFamily: _font,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                InkWell(
                                                  onTap: () {
                                                    if (taskControllers.length >
                                                        1) {
                                                      setState(() {
                                                        taskControllers[i]
                                                            .dispose();
                                                        taskControllers
                                                            .removeAt(i);
                                                      });
                                                    }
                                                  },
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  child: Container(
                                                    width: 40,
                                                    height: 48,
                                                    decoration: BoxDecoration(
                                                      color: Colors.red
                                                          .withOpacity(0.10),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              12),
                                                    ),
                                                    child: const Icon(
                                                      Icons.remove_circle,
                                                      color: Colors.red,
                                                      size: 22,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }),
                                        _ghostAction(
                                          text: 'Add task',
                                          icon: Icons.add_rounded,
                                          onTap: () {
                                            setState(() {
                                              taskControllers.add(
                                                  TextEditingController());
                                            });
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  _dashboardCard(
                                    title: 'Location & Notes',
                                    icon: Icons.location_on_rounded,
                                    accent: _pastelYellow,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Address *',
                                          style: TextStyle(
                                            fontFamily: _font,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.black
                                                .withOpacity(0.75),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        TextField(
                                          controller: addressCtrl,
                                          decoration:
                                              _inputDec('Enter address'),
                                          style: const TextStyle(
                                            fontFamily: _font,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          'Note (optional)',
                                          style: TextStyle(
                                            fontFamily: _font,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.black
                                                .withOpacity(0.75),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        TextField(
                                          controller: noteCtrl,
                                          maxLines: 3,
                                          decoration:
                                              _inputDec('Enter extra note...'),
                                          style: const TextStyle(
                                            fontFamily: _font,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  _primaryButton(
                                    text: _saving
                                        ? 'Saving...'
                                        : (widget.editMode
                                            ? 'Update Task'
                                            : 'Save Task'),
                                    onTap: _saving ? null : saveTask,
                                  ),
                                  const SizedBox(height: 10),
                                ],
                              ),
                            ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
