import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'add_vaccine_reminders.dart';

class VaccinationReminders extends StatefulWidget {
  const VaccinationReminders({super.key});

  @override
  State<VaccinationReminders> createState() => _VaccinationRemindersState();
}

class _VaccinationRemindersState extends State<VaccinationReminders> {
  final List<Map<String, dynamic>> _reminders = [];

  static const String _baseUrl = 'http://192.168.100.101/pawsome_care/pawsome_php/';
  static const String _getUrl = '${_baseUrl}get_vaccine_reminders.php';

  // Dashboard-like styling
  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  @override
  void initState() {
    super.initState();
    _fetchReminders();
  }

  Future<void> _fetchReminders() async {
    try {
      final response = await http.get(Uri.parse(_getUrl));
      final data = jsonDecode(response.body);

      if (data['status'] == 'success') {
        setState(() {
          _reminders
            ..clear()
            ..addAll(List<Map<String, dynamic>>.from(data['data']));
        });
      }
    } catch (e) {
      debugPrint('Error fetching vaccination reminders: $e');
    }
  }

  Future<void> _openAddVaccination() async {
    final changed = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddVaccineReminders()),
    );
    if (changed == true) _fetchReminders();
  }

  Future<void> _openEditVaccination(Map<String, dynamic> reminder) async {
    final changed = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddVaccineReminders(
          editMode: true,
          existingReminder: reminder,
        ),
      ),
    );
    if (changed == true) _fetchReminders();
  }

  Future<void> _deleteReminder(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Reminder"),
        content: const Text(
          "Are you sure you want to delete this vaccination reminder?",
        ),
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
      final url = Uri.parse('${_baseUrl}delete_vaccine_reminder.php');
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"id": id}),
      );

      final data = jsonDecode(res.body);
      if (data['status'] == 'success') {
        _fetchReminders();
      }
    } catch (e) {
      debugPrint("Delete error: $e");
    }
  }

  // ✅ Extract only the "Note:" part (so address won’t repeat)
  String _extractNoteOnly(String raw) {
    final lower = raw.toLowerCase();
    final idx = lower.indexOf('note:');
    if (idx == -1) return raw.trim();
    return raw.substring(idx + 5).trim();
  }

  // ✅ Extract address line from notes if needed
  String _extractAddressOnly(String raw) {
    final lower = raw.toLowerCase();
    final idx = lower.indexOf('address:');
    if (idx == -1) return '';
    final after = raw.substring(idx + 8);
    final endOfLine = after.indexOf('\n');
    return (endOfLine == -1 ? after : after.substring(0, endOfLine)).trim();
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
              onRefresh: _fetchReminders,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                children: [
                  _TopBar(
                    title: 'Vaccination Reminders',
                    onBack: () => Navigator.pop(context),
                    onAdd: _openAddVaccination,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Keep track of vaccine schedules and veterinary details.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.black.withOpacity(0.55),
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (_reminders.isEmpty)
                    _EmptyState(
                      icon: Icons.vaccines_rounded,
                      title: 'No vaccination reminders yet',
                      subtitle: 'Tap the + button to add one.',
                    )
                  else
                    ..._reminders.map((reminder) {
                      final id =
                          int.tryParse(reminder['id']?.toString() ?? '') ?? 0;

                      // ✅ Clean address + note output (existing behavior kept)
                      final rawNotes = (reminder['notes'] ?? '').toString();
                      final details = (reminder['details'] ?? '').toString();
                      final address = details.trim().isNotEmpty
                          ? details.trim()
                          : _extractAddressOnly(rawNotes);
                      final noteOnly = _extractNoteOnly(rawNotes);

                      final vaccineName =
                          (reminder['vaccine_name'] ?? 'Vaccine').toString();
                      final catName =
                          (reminder['cat_name'] ?? 'N/A').toString();
                      final vetName =
                          (reminder['veterinary_name'] ?? 'N/A').toString();
                      final phone =
                          (reminder['vet_phone_num'] ?? '-').toString();
                      final date =
                          (reminder['reminder_date'] ?? '-').toString();

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _ReminderCard(
                          leadingIcon: Icons.vaccines_rounded,
                          title: vaccineName,
                          onTap: () => _openEditVaccination(reminder),
                          onEdit: () => _openEditVaccination(reminder),
                          onDelete: id == 0 ? null : () => _deleteReminder(id),
                          rows: [
                            _InfoRow(label: 'Cat', value: catName),
                            _InfoRow(label: 'Veterinary', value: vetName),
                            _InfoRow(label: 'Phone', value: phone),
                            _InfoRow(label: 'Receive date', value: date),
                            if (address.trim().isNotEmpty)
                              _InfoRow(label: 'Address', value: address.trim()),
                            if (noteOnly.trim().isNotEmpty)
                              _InfoRow(label: 'Note', value: noteOnly.trim()),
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
        InkWell(
          onTap: onBack,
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
            child: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: Colors.black87,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: _font,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Colors.black87,
            ),
          ),
        ),
        InkWell(
          onTap: onAdd,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFD9CCFF), Color(0xFFFFF3B0)],
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: _brand.withOpacity(0.18),
                  blurRadius: 14,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: const Icon(Icons.add_rounded, color: Colors.black87),
          ),
        ),
      ],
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

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withOpacity(0.06),
            ),
            child: Icon(icon, color: Colors.black87),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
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
  final List<_InfoRow> rows;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _ReminderCard({
    required this.leadingIcon,
    required this.title,
    required this.rows,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  static const Color _brand = Color.fromARGB(255, 169, 17, 157);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.94),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 16,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: _brand.withOpacity(0.10),
                  ),
                  child: Icon(leadingIcon, color: const Color(0xFF1A1A1A)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _ActionIcon(icon: Icons.edit_rounded, onTap: onEdit),
                const SizedBox(width: 6),
                _ActionIcon(
                  icon: Icons.delete_rounded,
                  danger: true,
                  onTap: onDelete,
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...rows.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: r,
                )),
          ],
        ),
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final bool danger;

  const _ActionIcon({
    required this.icon,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = danger
        ? Colors.red.withOpacity(0.10)
        : Colors.black.withOpacity(0.06);
    final fg = danger ? Colors.red : const Color(0xFF1A1A1A);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: fg),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            '$label:',
            style: TextStyle(
              fontSize: 12.8,
              fontWeight: FontWeight.w900,
              color: Colors.black.withOpacity(0.70),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12.8,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1A1A1A),
            ),
          ),
        ),
      ],
    );
  }
}

class _GradientFab extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;

  const _GradientFab({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFD9CCFF), Color(0xFFFFF3B0)],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.14),
                blurRadius: 16,
                offset: const Offset(0, 10),
              )
            ],
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}