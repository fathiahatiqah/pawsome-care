import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'notification_service.dart';

class AddVeterinaryReminders extends StatefulWidget {
  final bool editMode;
  final Map<String, dynamic>? existingReminder;

  const AddVeterinaryReminders({
    super.key,
    this.editMode = false,
    this.existingReminder,
  });

  @override
  State<AddVeterinaryReminders> createState() => _AddVeterinaryRemindersState();
}

class _AddVeterinaryRemindersState extends State<AddVeterinaryReminders> {
  List<dynamic> _cats = [];
  bool _loadingCats = true;
  String? _selectedCatName;
  int? _selectedCatId;

  final TextEditingController _typeController = TextEditingController();
  final TextEditingController _veterinaryController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  bool _notificationEnabled = false;
  DateTimeRange? _selectedDateRange;
  final List<TimeOfDay> _notificationTimes = [];

  bool _saving = false;

  final String _baseUrl = "http://192.168.100.101/pawsome_care/pawsome_php/";

  // Theme
  static const String _font = 'VarelaRound';
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  int? get _editingId {
    if (!widget.editMode) return null;
    return int.tryParse(widget.existingReminder?["id"]?.toString() ?? "");
  }

  @override
  void initState() {
    super.initState();
    _loadCats();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontFamily: _font)),
      ),
    );
  }

  Map<String, dynamic>? _safeJsonDecode(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return null;
    try {
      final decoded = jsonDecode(t);
      if (decoded is Map<String, dynamic>) return decoded;
      return {"status": "error", "message": "Non-object JSON response"};
    } catch (_) {
      return null;
    }
  }

  String _previewBody(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return "(empty)";
    if (t.length <= 200) return t;
    return "${t.substring(0, 200)}...";
  }

  Future<void> _loadCats() async {
    try {
      final res = await http.get(Uri.parse("${_baseUrl}get_cats.php"));
      final body = res.body.trim();

      if (body.isEmpty) {
        setState(() => _loadingCats = false);
        _snack("get_cats.php returned empty response");
        return;
      }

      final decoded = jsonDecode(body);

      if (decoded is List) {
        final cleaned = <dynamic>[];
        for (final c in decoded) {
          final name = (c["cat_name"] ?? "").toString().trim();
          if (name.isNotEmpty) cleaned.add(c);
        }

        setState(() {
          _cats = cleaned;
          _loadingCats = false;
        });

        if (widget.editMode && widget.existingReminder != null) {
          _loadExistingAfterCats();
        } else {
          if (_cats.isNotEmpty) {
            final first = _cats.first;
            setState(() {
              _selectedCatName = (first["cat_name"] ?? "").toString();
              _selectedCatId = int.tryParse(first["id"]?.toString() ?? "");
            });
          }
        }
      } else {
        setState(() => _loadingCats = false);
        _snack("get_cats.php returned invalid JSON type");
      }
    } catch (e) {
      setState(() => _loadingCats = false);
      _snack("Failed to load cats: $e");
    }
  }

  void _loadExistingAfterCats() {
    final r = widget.existingReminder!;
    _typeController.text = (r["type"] ?? "").toString();
    _veterinaryController.text = (r["veterinary_name"] ?? "").toString();
    _phoneController.text = (r["vet_phone_num"] ?? "").toString();
    _addressController.text = (r["details"] ?? "").toString();
    _noteController.text = (r["notes"] ?? "").toString();

    final dateStr = (r["reminder_date"] ?? "").toString();
    final d = DateTime.tryParse(dateStr);
    if (d != null) {
      _selectedDateRange = DateTimeRange(start: d, end: d);
    }

    final existingCatName = (r["cat_name"] ?? "").toString().trim();
    if (existingCatName.isNotEmpty &&
        _cats.any((c) => (c["cat_name"] ?? "").toString().trim() == existingCatName)) {
      final found = _cats.firstWhere(
        (c) => (c["cat_name"] ?? "").toString().trim() == existingCatName,
      );
      setState(() {
        _selectedCatName = (found["cat_name"] ?? "").toString();
        _selectedCatId = int.tryParse(found["id"]?.toString() ?? "");
      });
      return;
    }

    if (_cats.isNotEmpty) {
      final first = _cats.first;
      setState(() {
        _selectedCatName = (first["cat_name"] ?? "").toString();
        _selectedCatId = int.tryParse(first["id"]?.toString() ?? "");
      });
    }

    _notificationEnabled = false;
    _notificationTimes.clear();
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023),
      lastDate: DateTime(2035),
      initialDateRange: _selectedDateRange,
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
    if (picked != null) setState(() => _selectedDateRange = picked);
  }

  Future<void> _addNotificationTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            textTheme: Theme.of(context).textTheme.apply(fontFamily: _font),
            colorScheme: Theme.of(context).colorScheme.copyWith(primary: _pastelPurple),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _notificationTimes.add(picked));
  }

  Future<void> _saveReminder() async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      if ((_selectedCatName ?? "").trim().isEmpty || _typeController.text.trim().isEmpty) {
        _snack("Please fill in all required fields.");
        return;
      }

      if (_selectedDateRange == null) {
        _snack("Please pick a date range.");
        return;
      }

      if (_notificationEnabled && _notificationTimes.isEmpty) {
        _snack("Please add at least one notification time.");
        return;
      }

      final dateOnly = _selectedDateRange!.start.toIso8601String().split("T")[0];

      if (widget.editMode) {
        final id = _editingId;
        if (id == null) {
          _snack("Missing reminder id.");
          return;
        }
        if (_selectedCatId == null) {
          _snack("Please select a cat.");
          return;
        }

        final payload = {
          "id": id,
          "cat_id": _selectedCatId,
          "date": dateOnly,
          "type": _typeController.text.trim(),
          "veterinary_name": _veterinaryController.text.trim(),
          "vet_phone_num": _phoneController.text.trim(),
          "details": _addressController.text.trim(),
          "notes": _noteController.text.trim(),
        };

        final res = await http.post(
          Uri.parse("${_baseUrl}update_veterinary_reminder.php"),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode(payload),
        );

        final parsed = _safeJsonDecode(res.body);
        if (parsed == null) {
          _snack(
            "Update failed: server returned non-JSON/empty.\n"
            "HTTP ${res.statusCode}\n"
            "${_previewBody(res.body)}",
          );
          return;
        }

        if (parsed["status"] == "success") {
          if (_notificationEnabled && _notificationTimes.isNotEmpty) {
            await NotificationService.scheduleVeterinaryNotifications(
              catName: (_selectedCatName ?? "").trim().isEmpty ? "Your cat" : _selectedCatName!.trim(),
              type: _typeController.text.trim(),
              range: _selectedDateRange!,
              times: List<TimeOfDay>.from(_notificationTimes),
            );
            _snack("Veterinary notifications scheduled!");
          }

          _snack(parsed["message"]?.toString() ?? "Updated");
          if (!mounted) return;
          Navigator.pop(context, true);
        } else {
          _snack(parsed["message"]?.toString() ?? "Update failed");
        }
      } else {
        final apiUrl = "${_baseUrl}add_veterinary_reminder.php";

        final body = {
          "cat_name": _selectedCatName!.trim(),
          "type": _typeController.text.trim(),
          "veterinary_name": _veterinaryController.text.trim(),
          "vet_phone_num": _phoneController.text.trim(),
          "details": _addressController.text.trim(),
          "notes": _noteController.text.trim(),
          "reminder_type": "veterinary",
          "reminder_date": _selectedDateRange!.start.toIso8601String(),
        };

        final res = await http.post(Uri.parse(apiUrl), body: body);

        final parsed = _safeJsonDecode(res.body);
        if (parsed == null) {
          _snack(
            "Save failed: server returned non-JSON/empty.\n"
            "HTTP ${res.statusCode}\n"
            "${_previewBody(res.body)}",
          );
          return;
        }

        if (parsed["status"] == "success") {
          if (_notificationEnabled && _notificationTimes.isNotEmpty) {
            await NotificationService.scheduleVeterinaryNotifications(
              catName: _selectedCatName!.trim().isEmpty ? "Your cat" : _selectedCatName!.trim(),
              type: _typeController.text.trim(),
              range: _selectedDateRange!,
              times: List<TimeOfDay>.from(_notificationTimes),
            );
            _snack("Veterinary notifications scheduled!");
          }

          _snack("Veterinary reminder saved successfully!");
          if (!mounted) return;
          Navigator.pop(context, true);
        } else {
          _snack("Error: ${parsed["message"]}");
        }
      }
    } catch (e) {
      _snack("Connection error: $e");
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _typeController.dispose();
    _veterinaryController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _noteController.dispose();
    super.dispose();
  }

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
        borderSide: BorderSide(color: _pastelPurple.withOpacity(0.9), width: 1.4),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );
  }

  // ---------------- UI helpers (match Cat Owner Dashboard) ----------------
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);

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
                ? LinearGradient(colors: [Colors.grey.shade300, Colors.grey.shade200])
                : LinearGradient(colors: [_pastelPurple.withOpacity(0.95), _pastelYellow.withOpacity(0.95)]),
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
          color: disabled ? Colors.white.withOpacity(0.50) : Colors.white.withOpacity(0.92),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black.withOpacity(0.07)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: const Color(0xFF1A1A1A)),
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

  String _rangeLabel(DateTimeRange? r) {
    if (r == null) return "No range selected";
    final s = "${r.start.year}-${r.start.month.toString().padLeft(2, '0')}-${r.start.day.toString().padLeft(2, '0')}";
    final e = "${r.end.year}-${r.end.month.toString().padLeft(2, '0')}-${r.end.day.toString().padLeft(2, '0')}";
    return "$s  →  $e";
  }

  @override
  Widget build(BuildContext context) {
    final dropdownValue = (_selectedCatName ?? (_cats.isNotEmpty ? (_cats.first["cat_name"] ?? "").toString() : null));

    final catItems = _cats
        .map(
          (c) => DropdownMenuItem<String>(
            value: (c["cat_name"] ?? "").toString(),
            child: Text(
              (c["cat_name"] ?? "").toString(),
              style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w900),
            ),
          ),
        )
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _pastelPurple.withOpacity(0.35),
                _pastelYellow.withOpacity(0.35),
                Colors.white,
              ],
            ),
          ),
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
                      child: Text(
                        widget.editMode ? "Edit Veterinary Reminder" : "Add Veterinary Reminder",
                        style: const TextStyle(
                          fontFamily: _font,
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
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
                              child: DropdownButtonFormField<String>(
                                initialValue: dropdownValue,
                                decoration: _inputDec('Select cat'),
                                items: catItems,
                                onChanged: (v) {
                                  setState(() {
                                    _selectedCatName = v;
                                    final found = _cats.where((c) => (c["cat_name"] ?? "").toString() == v).toList();
                                    if (found.isNotEmpty) {
                                      _selectedCatId = int.tryParse(found.first["id"]?.toString() ?? "");
                                    }
                                  });
                                },
                              ),
                            ),
                            const SizedBox(height: 14),
                            _dashboardCard(
                              title: 'Appointment details',
                              icon: Icons.event_note_rounded,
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
                                  TextField(
                                    controller: _typeController,
                                    decoration: _inputDec('E.g. Check-up, Surgery, Consultation'),
                                    style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w800),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            _dashboardCard(
                              title: 'Veterinary contact',
                              icon: Icons.local_hospital_rounded,
                              accent: _pastelPurple,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Veterinary name (optional)',
                                    style: TextStyle(
                                      fontFamily: _font,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.black.withOpacity(0.75),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _veterinaryController,
                                    decoration: _inputDec('Enter veterinary name'),
                                    style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Phone number (optional)',
                                    style: TextStyle(
                                      fontFamily: _font,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.black.withOpacity(0.75),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _phoneController,
                                    decoration: _inputDec('Enter phone number'),
                                    keyboardType: TextInputType.phone,
                                    style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Address (optional)',
                                    style: TextStyle(
                                      fontFamily: _font,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.black.withOpacity(0.75),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _addressController,
                                    decoration: _inputDec('Enter address'),
                                    maxLines: 2,
                                    style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w800),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            _dashboardCard(
                              title: 'Notifications',
                              icon: Icons.notifications_active_outlined,
                              accent: _pastelYellow,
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
                                      _rangeLabel(_selectedDateRange),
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
                                    onTap: _pickDateRange,
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    'Notification times',
                                    style: TextStyle(
                                      fontFamily: _font,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.black.withOpacity(0.75),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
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
                                              backgroundColor: _pastelPurple.withOpacity(0.30),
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
                              accent: _pastelPurple,
                              child: TextField(
                                controller: _noteController,
                                maxLines: 3,
                                decoration: _inputDec('Enter additional notes...'),
                                style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w800),
                              ),
                            ),
                            const SizedBox(height: 16),
                            _primaryButton(
                              text: _saving ? 'Saving...' : (widget.editMode ? 'Update Reminder' : 'Save Reminder'),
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
    );
  }
}
