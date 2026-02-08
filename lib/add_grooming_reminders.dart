import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'notification_service.dart';

class AddGroomingReminders extends StatefulWidget {
  final bool editMode;
  final Map<String, dynamic>? existingReminder;

  const AddGroomingReminders({
    super.key,
    this.editMode = false,
    this.existingReminder,
  });

  @override
  State<AddGroomingReminders> createState() => _AddGroomingRemindersState();
}

class _AddGroomingRemindersState extends State<AddGroomingReminders> {
  static const String _baseUrl = 'http://192.168.100.101/pawsome_care/pawsome_php/';

  // Dashboard-like styling (match cat owner dashboard)
  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  // Cat dropdown
  List<dynamic> _cats = [];
  bool _loadingCats = true;
  int? _selectedCatId;
  String _selectedCatName = '';

  // Grooming fields
  final List<String> _groomingTypes = const [
    'Bath',
    'Brush',
    'Fur Trim',
    'Nail Trim',
    'Custom',
  ];
  String? _selectedType;
  final TextEditingController _customTypeController = TextEditingController();
  final TextEditingController _toolsController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  DateTime? _groomingDate;

  // Notifications
  bool _notificationEnabled = false;
  DateTimeRange? _notificationDateRange;
  final List<TimeOfDay> _notificationTimes = [];

  bool _saving = false;
  int? _editingId;

  @override
  void initState() {
    super.initState();
    _fetchCats();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg, style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w800))),
    );
  }

  Future<void> _fetchCats() async {
    setState(() => _loadingCats = true);
    try {
      final res = await http.get(Uri.parse('${_baseUrl}get_cats.php'));
      final decoded = jsonDecode(res.body);
      _cats = decoded is List ? decoded : [];

      // Default selection
      if (_cats.isNotEmpty && _selectedCatId == null) {
        _selectedCatId = int.tryParse(_cats.first['id']?.toString() ?? '');
        _selectedCatName = (_cats.first['cat_name'] ?? '').toString();
      }

      if (widget.editMode) {
        _loadExistingReminder();
      }
    } catch (e) {
      _showSnack('Failed to load cats: $e');
    } finally {
      if (mounted) setState(() => _loadingCats = false);
    }
  }

  void _loadExistingReminder() {
    final r = widget.existingReminder;
    if (r == null) return;

    _editingId = int.tryParse(r['id']?.toString() ?? '');

    // Cat selection (prefer cat_id, fallback cat_name)
    final exCatId = int.tryParse(r['cat_id']?.toString() ?? '');
    final exCatName = (r['cat_name'] ?? '').toString();

    if (exCatId != null) {
      _selectedCatId = exCatId;
      final match = _cats.where((c) => c['id']?.toString() == exCatId.toString()).toList();
      if (match.isNotEmpty) {
        _selectedCatName = (match.first['cat_name'] ?? exCatName).toString();
      } else {
        _selectedCatName = exCatName;
      }
    } else if (exCatName.isNotEmpty) {
      _selectedCatName = exCatName;
      final match = _cats.where((c) => (c['cat_name'] ?? '').toString().toLowerCase() == exCatName.toLowerCase()).toList();
      if (match.isNotEmpty) {
        _selectedCatId = int.tryParse(match.first['id']?.toString() ?? '');
      }
    }

    // Grooming type
    final type = (r['type'] ?? '').toString().trim();
    if (_groomingTypes.contains(type)) {
      _selectedType = type;
      _customTypeController.text = '';
    } else if (type.isNotEmpty) {
      _selectedType = 'Custom';
      _customTypeController.text = type;
    }

    // Date
    final d = DateTime.tryParse((r['reminder_date'] ?? '').toString());
    if (d != null) {
      _groomingDate = d;
      _notificationDateRange = DateTimeRange(start: d, end: d);
    }

    _toolsController.text = (r['details'] ?? '').toString();
    _noteController.text = (r['notes'] ?? '').toString();

    // Times are not stored in DB; user chooses again
    _notificationEnabled = false;
    _notificationTimes.clear();
  }

  String _formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _rangeLabel(DateTimeRange? r) {
    if (r == null) return 'No range selected';
    final s = _formatDate(r.start);
    final e = _formatDate(r.end);
    return s == e ? s : '$s  →  $e';
  }

  Future<void> _pickGroomingDate() async {
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(2023),
      lastDate: DateTime(2035),
      initialDate: _groomingDate ?? DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _groomingDate = picked;
        _notificationDateRange ??= DateTimeRange(start: picked, end: picked);
      });
    }
  }

  Future<void> _pickNotificationRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023),
      lastDate: DateTime(2035),
      initialDateRange: _notificationDateRange,
    );
    if (picked != null) {
      setState(() {
        _notificationDateRange = picked;
        _groomingDate = picked.start; // keep DB reminder_date aligned to range start
      });
    }
  }

  Future<void> _addNotificationTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) setState(() => _notificationTimes.add(picked));
  }

  Future<void> _saveReminder() async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      if (_selectedCatId == null || _selectedCatName.trim().isEmpty) {
        _showSnack('Please select a cat.');
        return;
      }

      if (_selectedType == null) {
        _showSnack('Please select grooming type.');
        return;
      }

      final groomingType = _selectedType == 'Custom'
          ? _customTypeController.text.trim()
          : _selectedType!.trim();

      if (groomingType.isEmpty) {
        _showSnack('Please enter custom grooming type.');
        return;
      }

      if (_notificationDateRange == null) {
        _showSnack('Please pick date range.');
        return;
      }
      if (_notificationEnabled) {
        if (_notificationTimes.isEmpty) {
          _showSnack('Please add at least one notification time.');
          return;
        }
      }

      final payload = <String, dynamic>{
        'cat_id': _selectedCatId,
        'cat_name': _selectedCatName.trim(),
        'reminder_type': 'grooming',
        'type': groomingType,
        'reminder_date': _formatDate(_notificationDateRange!.start),
        'details': _toolsController.text.trim(),
        'notes': _noteController.text.trim(),
      };

      late Uri url;
      if (widget.editMode) {
        if (_editingId == null) {
          _showSnack('Missing reminder ID for editing.');
          return;
        }
        payload['id'] = _editingId;
        url = Uri.parse('${_baseUrl}update_grooming_reminder.php');
      } else {
        url = Uri.parse('${_baseUrl}add_grooming_reminder.php');
      }

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      final body = response.body.trim();
      if (body.isEmpty) {
        _showSnack('Save failed: server returned empty response.');
        return;
      }

      final data = jsonDecode(body);
      _showSnack(data['message']?.toString() ?? 'Saved');

      if (data['status'] == 'success') {
        // Schedule notifications locally AFTER server save success
        if (_notificationEnabled) {
          final range = _notificationDateRange!;

          await NotificationService.scheduleGroomingNotifications(
            catName: _selectedCatName.isEmpty ? 'Your cat' : _selectedCatName,
            groomingType: groomingType,
            range: range,
            times: List<TimeOfDay>.from(_notificationTimes),
          );

          _showSnack('Grooming notifications scheduled!');
        }

        if (!mounted) return;
        Navigator.pop(context, true);
      }
    } catch (e) {
      _showSnack('Error: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteReminder() async {
    final id = _editingId;
    if (id == null) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Reminder'),
        content: const Text('Are you sure you want to delete this grooming reminder?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      final res = await http.post(
        Uri.parse('${_baseUrl}delete_grooming_reminder.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'id': id}),
      );
      final data = jsonDecode(res.body);
      _showSnack(data['message']?.toString() ?? 'Done');
      if (data['status'] == 'success' && mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      _showSnack('Delete error: $e');
    }
  }

  @override
  void dispose() {
    _customTypeController.dispose();
    _toolsController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catItems = _cats
        .map<DropdownMenuItem<int>?>((c) {
          final id = int.tryParse(c['id']?.toString() ?? '');
          if (id == null) return null;
          final name = (c['cat_name'] ?? '').toString();
          return DropdownMenuItem<int>(
            value: id,
            child: Text(
              name.isEmpty ? 'Cat #$id' : name,
              style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w800),
            ),
          );
        })
        .whereType<DropdownMenuItem<int>>()
        .toList();

    final dropdownCatValue = (catItems.any((it) => it.value == _selectedCatId)) ? _selectedCatId : null;
    final subtitle = widget.editMode
        ? 'Update your grooming reminder details.'
        : 'Set a grooming schedule so nothing is missed.';

    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme.apply(fontFamily: _font),
      ),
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
                              widget.editMode ? 'Edit Grooming Reminder' : 'Add Grooming Reminder',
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
                      if (widget.editMode)
                        _iconSquareButton(
                          icon: Icons.delete_outline_rounded,
                          onTap: _deleteReminder,
                          background: Colors.red.withOpacity(0.12),
                          iconColor: Colors.red.shade700,
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: _loadingCats
                      ? const Center(child: CircularProgressIndicator())
                      : SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _dashboardCard(
                                title: 'Cat',
                                icon: Icons.pets_rounded,
                                accent: _pastelPurple,
                                child: DropdownButtonFormField<int>(
                                  initialValue: dropdownCatValue,
                                  decoration: _inputDec('Select cat'),
                                  items: catItems,
                                  onChanged: (val) {
                                    if (val == null) return;
                                    final match = _cats.where((c) => c['id']?.toString() == val.toString()).toList();
                                    setState(() {
                                      _selectedCatId = val;
                                      _selectedCatName = match.isNotEmpty
                                          ? (match.first['cat_name'] ?? '').toString()
                                          : _selectedCatName;
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(height: 14),

                              _dashboardCard(
                                title: 'Grooming details',
                                icon: Icons.content_cut_rounded,
                                accent: _pastelYellow,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Type *',
                                      style: TextStyle(
                                        fontFamily: _font,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.black.withOpacity(0.75),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    DropdownButtonFormField<String>(
                                      initialValue: _selectedType,
                                      decoration: _inputDec('Select grooming type'),
                                      items: _groomingTypes
                                          .map((t) => DropdownMenuItem<String>(
                                                value: t,
                                                child: Text(t, style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w900)),
                                              ))
                                          .toList(),
                                      onChanged: (val) {
                                        setState(() {
                                          _selectedType = val;
                                          if (_selectedType != 'Custom') {
                                            _customTypeController.clear();
                                          }
                                        });
                                      },
                                    ),
                                    if (_selectedType == 'Custom') ...[
                                      const SizedBox(height: 12),
                                      Text(
                                        'Custom type *',
                                        style: TextStyle(
                                          fontFamily: _font,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.black.withOpacity(0.75),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      TextField(
                                        controller: _customTypeController,
                                        decoration: _inputDec('E.g. Ear cleaning, Teeth brushing'),
                                        style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w800),
                                      ),
                                    ],
                                    const SizedBox(height: 12),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Tools / product (optional)',
                                      style: TextStyle(
                                        fontFamily: _font,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.black.withOpacity(0.75),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    TextField(
                                      controller: _toolsController,
                                      decoration: _inputDec('E.g. Shampoo, Brush, Clippers'),
                                      style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w800),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),

                              _dashboardCard(
                                title: 'Notifications',
                                icon: Icons.notifications_active_outlined,
                                accent: _pastelPurple,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'Enable notifications',
                                            style: TextStyle(
                                              fontFamily: _font,
                                              fontWeight: FontWeight.w900,
                                              color: Colors.black.withOpacity(0.80),
                                            ),
                                          ),
                                        ),
                                        Switch.adaptive(
                                          value: _notificationEnabled,
                                          activeColor: _brand,
                                          onChanged: (v) => setState(() => _notificationEnabled = v),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Date range *',
                                      style: TextStyle(
                                        fontFamily: _font,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.black.withOpacity(0.75),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.95),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(color: Colors.black.withOpacity(0.07)),
                                      ),
                                      child: Text(
                                        _rangeLabel(_notificationDateRange),
                                        style: const TextStyle(
                                          fontFamily: _font,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF1A1A1A),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    _ghostAction(
                                      text: 'Pick date range',
                                      icon: Icons.date_range_rounded,
                                      onTap: _pickNotificationRange,
                                    ),
                                    const SizedBox(height: 10),
                                    _ghostAction(
                                      text: 'Add time',
                                      icon: Icons.access_time_rounded,
                                      onTap: _notificationEnabled ? _addNotificationTime : null,
                                    ),
                                    if (_notificationTimes.isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: _notificationTimes
                                            .map(
                                              (time) => Chip(
                                                backgroundColor: _pastelYellow.withOpacity(0.35),
                                                label: Text(
                                                  time.format(context),
                                                  style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w900),
                                                ),
                                                deleteIcon: const Icon(Icons.close, size: 18),
                                                onDeleted: () => setState(() => _notificationTimes.remove(time)),
                                              ),
                                            )
                                            .toList(),
                                      ),
                                    ] else ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        _notificationEnabled
                                            ? 'Add at least 1 time to receive alerts.'
                                            : 'Turn on notifications if reminders are needed.',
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
                              const SizedBox(height: 14),

                              _dashboardCard(
                                title: 'Notes',
                                icon: Icons.notes_rounded,
                                accent: _pastelYellow,
                                child: TextField(
                                  controller: _noteController,
                                  maxLines: 3,
                                  decoration: _inputDec('Enter additional notes...'),
                                  style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w800),
                                ),
                              ),
                              const SizedBox(height: 16),

                              _primaryButton(
                                text: _saving
                                    ? 'Saving...'
                                    : (widget.editMode ? 'Update Reminder' : 'Save Reminder'),
                                onTap: _saving ? null : _saveReminder,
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

  // --- UI helpers (match other dashboard-styled pages) ---

  static InputDecoration _inputDec(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        fontFamily: _font,
        fontWeight: FontWeight.w800,
        color: Colors.black.withOpacity(0.35),
      ),
      filled: true,
      fillColor: Colors.white.withOpacity(0.95),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _brand, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );
  }

  static Widget _dashboardCard({
    required String title,
    required IconData icon,
    required Color accent,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(color: Colors.black.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: Colors.black.withOpacity(0.75), size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w900,
                    fontSize: 14.5,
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
    );
  }

  static Widget _primaryButton({
    required String text,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: onTap == null ? 0.55 : 1,
        child: Container(
          height: 52,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              colors: [_pastelPurple, _pastelYellow],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Center(
            child: Text(
              text,
              style: const TextStyle(
                fontFamily: _font,
                fontWeight: FontWeight.w900,
                fontSize: 15.5,
                color: Color(0xFF1A1A1A),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Widget _ghostAction({
    required String text,
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 160),
        opacity: onTap == null ? 0.35 : 1,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.88),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.black.withOpacity(0.06)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: Colors.black.withOpacity(0.7)),
              const SizedBox(width: 8),
              Text(
                text,
                style: const TextStyle(
                  fontFamily: _font,
                  fontWeight: FontWeight.w900,
                  fontSize: 13.5,
                  color: Color(0xFF1A1A1A),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _iconSquareButton({
    required IconData icon,
    required VoidCallback onTap,
    Color? background,
    Color? iconColor,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: (background ?? Colors.white).withOpacity(0.90),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 14,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Icon(icon, size: 20, color: iconColor ?? Colors.black.withOpacity(0.75)),
      ),
    );
  }
}
