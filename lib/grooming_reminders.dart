import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'add_grooming_reminders.dart';

class GroomingReminders extends StatefulWidget {
  const GroomingReminders({super.key});

  @override
  State<GroomingReminders> createState() => _GroomingRemindersState();
}

class _GroomingRemindersState extends State<GroomingReminders> {
  List<dynamic> reminders = [];

  final String _baseUrl = "http://192.168.100.101/pawsome_care/pawsome_php/";
  late final String _getUrl = "${_baseUrl}get_grooming_reminders.php";

  // Dashboard-like styling
  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  @override
  void initState() {
    super.initState();
    fetchReminders();
  }

  Future<void> fetchReminders() async {
    try {
      final response = await http.get(Uri.parse(_getUrl));
      final data = jsonDecode(response.body);

      if (data is Map && data['status'] == 'success') {
        setState(() {
          reminders = (data['data'] as List?) ?? [];
        });
      }
    } catch (e) {
      debugPrint("Error fetching grooming reminders: $e");
    }
  }

  Future<void> _openAddReminder() async {
    final changed = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddGroomingReminders()),
    );
    if (changed == true) fetchReminders();
  }

  Future<void> _openEditReminder(Map<String, dynamic> reminder) async {
    final changed = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddGroomingReminders(
          editMode: true,
          existingReminder: reminder,
        ),
      ),
    );
    if (changed == true) fetchReminders();
  }

  Future<void> _deleteReminder(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Reminder"),
        content:
            const Text("Are you sure you want to delete this grooming reminder?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Delete"),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      final res = await http.post(
        Uri.parse("${_baseUrl}delete_grooming_reminder.php"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"id": id}),
      );

      final data = jsonDecode(res.body);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(data["message"]?.toString() ?? "Done")),
      );
      if (data is Map && data["status"] == "success") {
        fetchReminders();
      }
    } catch (e) {
      debugPrint("Delete error: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Delete error: $e")),
      );
    }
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
              onRefresh: fetchReminders,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                children: [
                  _TopBar(
                    title: 'Grooming Reminders',
                    onBack: () => Navigator.pop(context),
                    onAdd: _openAddReminder,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Plan grooming sessions and keep notes in one place.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.black.withOpacity(0.55),
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (reminders.isEmpty)
                    _EmptyState(
                      icon: Icons.content_cut_rounded,
                      title: 'No grooming reminders yet',
                      subtitle: 'Tap the + button to add one.',
                    )
                  else
                    ...reminders.map((item) {
                      final r = Map<String, dynamic>.from(item);
                      final id = int.tryParse(r["id"]?.toString() ?? "") ?? 0;

                      final type = (r["type"] ?? "Grooming").toString().trim();
                      final catName = (r["cat_name"] ?? "-").toString().trim();
                      final date = (r["reminder_date"] ?? "-").toString().trim();
                      final tools = (r["details"] ?? "").toString().trim();
                      final notes = (r["notes"] ?? "").toString().trim();

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _ReminderCard(
                          leadingIcon: Icons.content_cut_rounded,
                          title: type,
                          onTap: () => _openEditReminder(r),
                          onEdit: () => _openEditReminder(r),
                          onDelete: id == 0 ? null : () => _deleteReminder(id),
                          rows: [
                            _InfoRow(label: 'Cat', value: catName),
                            _InfoRow(label: 'Date', value: date),
                            if (tools.isNotEmpty)
                              _InfoRow(label: 'Tools / Product', value: tools),
                            if (notes.isNotEmpty)
                              _InfoRow(label: 'Notes', value: notes),
                          ],
                        ),
                      );
                    }),

                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  final VoidCallback onAdd;

  const _TopBar({
    required this.title,
    required this.onBack,
    required this.onAdd,
  });

  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _iconSquareButton(
          icon: Icons.arrow_back_ios_new_rounded,
          onTap: onBack,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: _font,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1A1A1A),
            ),
          ),
        ),
        const SizedBox(width: 12),
        _iconSquareButton(
          icon: Icons.add_rounded,
          onTap: onAdd,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.fromARGB(255, 238, 230, 162), Color.fromARGB(255, 219, 157, 255)],
          ),
          iconColor: Colors.white,
        ),
      ],
    );
  }

  static Widget _iconSquareButton({
    required IconData icon,
    required VoidCallback onTap,
    LinearGradient? gradient,
    Color iconColor = const Color(0xFF1A1A1A),
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: gradient == null ? Colors.white.withOpacity(0.9) : null,
          gradient: gradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 14,
              offset: const Offset(0, 8),
            ),
          ],
          border: Border.all(color: Colors.black.withOpacity(0.06)),
        ),
        child: Icon(icon, color: iconColor),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  static const String _font = 'VarelaRound';
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: _pastelPurple.withOpacity(0.40),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, size: 28, color: const Color(0xFF1A1A1A)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w900,
                    fontSize: 14.5,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w800,
                    color: Colors.black.withOpacity(0.55),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final IconData leadingIcon;
  final String title;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final List<_InfoRow> rows;

  const _ReminderCard({
    required this.leadingIcon,
    required this.title,
    required this.rows,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  static const String _font = 'VarelaRound';
  static const Color _pastelPurple = Color(0xFFD9CCFF);
  static const Color _pastelYellow = Color(0xFFFFF3B0);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.92),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 18,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: _pastelYellow.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(leadingIcon, color: const Color(0xFF1A1A1A), size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: _font,
                      fontWeight: FontWeight.w900,
                      fontSize: 15.5,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                ),
                if (onEdit != null)
                  _miniIconButton(
                    icon: Icons.edit_rounded,
                    bg: _pastelPurple.withOpacity(0.45),
                    onTap: onEdit!,
                  ),
                if (onDelete != null) ...[
                  const SizedBox(width: 8),
                  _miniIconButton(
                    icon: Icons.delete_rounded,
                    bg: Colors.red.withOpacity(0.12),
                    fg: Colors.red.shade700,
                    onTap: onDelete!,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            ...rows.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: r,
                )),
          ],
        ),
      ),
    );
  }

  static Widget _miniIconButton({
    required IconData icon,
    required Color bg,
    required VoidCallback onTap,
    Color fg = const Color(0xFF1A1A1A),
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
        ),
        child: Icon(icon, color: fg, size: 20),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  static const String _font = 'VarelaRound';

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 108,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w900,
              color: Colors.black.withOpacity(0.65),
              fontSize: 12.5,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w900,
              fontSize: 12.5,
              color: Color(0xFF1A1A1A),
            ),
          ),
        ),
      ],
    );
  }
}
