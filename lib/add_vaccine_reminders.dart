import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'notification_service.dart';

class AddVaccineReminders extends StatefulWidget {
  final bool editMode;
  final Map<String, dynamic>? existingReminder;

  const AddVaccineReminders({
    super.key,
    this.editMode = false,
    this.existingReminder,
  });

  @override
  State<AddVaccineReminders> createState() => _AddVaccineRemindersState();
}

class _AddVaccineRemindersState extends State<AddVaccineReminders> {
  static const String _baseUrl = 'http://192.168.100.101/pawsome_care/pawsome_php/';

  // Theme
  static const String _font = 'VarelaRound';
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  // Cat dropdown
  List<dynamic> _cats = [];
  int? _selectedCatId;
  String _selectedCatName = '';
  bool _loadingCats = true;

  final TextEditingController _vaccineController = TextEditingController();
  final TextEditingController _veterinaryController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  bool _notificationEnabled = false;
  DateTimeRange? _selectedDateRange;
  final List<TimeOfDay> _notificationTimes = [];

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _fetchCats();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg, style: const TextStyle(fontFamily: _font))) );
  }

  Future<void> _fetchCats() async {
    final url = Uri.parse('${_baseUrl}get_cats.php');

    try {
      final res = await http.get(url);
      final body = res.body.trim();

      if (body.isEmpty) {
        setState(() => _loadingCats = false);
        _showSnack('get_cats.php returned empty response');
        if (widget.editMode) _loadExistingReminder();
        return;
      }

      final decoded = jsonDecode(body);

      if (decoded is List) {
        setState(() {
          _cats = decoded;
          _loadingCats = false;
        });

        if (widget.editMode) {
          _loadExistingReminder();
        } else {
          // Default: first cat
          if (_cats.isNotEmpty) {
            final first = _cats.first;
            setState(() {
              _selectedCatId = int.tryParse(first['id'].toString());
              _selectedCatName = (first['cat_name'] ?? '').toString();
            });
          }
        }
      } else {
        setState(() => _loadingCats = false);
        _showSnack('get_cats.php returned unexpected JSON format');
        if (widget.editMode) _loadExistingReminder();
      }
    } catch (e) {
      setState(() => _loadingCats = false);
      _showSnack('Failed to load cats: $e');
      if (widget.editMode) _loadExistingReminder();
    }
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

  void _loadExistingReminder() {
    final existing = widget.existingReminder;
    if (existing == null) return;

    // Preselect cat from dropdown
    final existingCatName = (existing['cat_name'] ?? '').toString().trim();
    if (existingCatName.isNotEmpty) {
      _selectedCatName = existingCatName;

      // If cats loaded, match id by name
      if (_cats.isNotEmpty) {
        final match = _cats.firstWhere(
          (c) =>
              (c['cat_name'] ?? '').toString().trim().toLowerCase() ==
              existingCatName.toLowerCase(),
          orElse: () => null,
        );
        if (match != null) {
          _selectedCatId = int.tryParse(match['id'].toString());
          _selectedCatName = (match['cat_name'] ?? existingCatName).toString();
        } else if (_selectedCatId == null) {
          // fallback to first cat
          final first = _cats.first;
          _selectedCatId = int.tryParse(first['id'].toString());
          _selectedCatName = (first['cat_name'] ?? existingCatName).toString();
        }
      }
    } else {
      // If empty in reminder, fallback to first cat
      if (_cats.isNotEmpty && _selectedCatId == null) {
        final first = _cats.first;
        _selectedCatId = int.tryParse(first['id'].toString());
        _selectedCatName = (first['cat_name'] ?? '').toString();
      }
    }

    _vaccineController.text = (existing['vaccine_name'] ?? '').toString();
    _veterinaryController.text = (existing['veterinary_name'] ?? '').toString();
    _phoneController.text = (existing['vet_phone_num'] ?? '').toString();

    // Address stored in `details`
    final details = (existing['details'] ?? '').toString();

    // Notes may be "Address: ...\nNote: ..."
    final rawNotes = (existing['notes'] ?? '').toString();
    _addressController.text = details.trim().isNotEmpty ? details : _extractAddressOnly(rawNotes);
    _noteController.text = _extractNoteOnly(rawNotes);

    final dateStr = (existing['reminder_date'] ?? '').toString();
    final d = DateTime.tryParse(dateStr);
    if (d != null) {
      _selectedDateRange = DateTimeRange(start: d, end: d);
    }

    _notificationEnabled = false;
    _notificationTimes.clear();
    setState(() {});
  }

  String _extractNoteOnly(String raw) {
    final idx = raw.toLowerCase().indexOf('note:');
    if (idx == -1) return raw.trim();
    return raw.substring(idx + 5).trim();
  }

  String _extractAddressOnly(String raw) {
    final idx = raw.toLowerCase().indexOf('address:');
    if (idx == -1) return '';
    final after = raw.substring(idx + 8);
    final endOfLine = after.indexOf('\n');
    return (endOfLine == -1 ? after : after.substring(0, endOfLine)).trim();
  }

  Future<void> _saveReminder() async {
    if (_saving) return;
    setState(() => _saving = true);

    if (_selectedCatId == null ||
        _selectedCatName.trim().isEmpty ||
        _vaccineController.text.trim().isEmpty ||
        _selectedDateRange == null) {
      _showSnack("Please fill in all required fields.");
      setState(() => _saving = false);
      return;
    }

    if (_notificationEnabled && _notificationTimes.isEmpty) {
      _showSnack("Please add at least one notification time.");
      setState(() => _saving = false);
      return;
    }

    final startDateOnly = _selectedDateRange!.start.toString().split(' ')[0];

    final reminderData = {
      'cat_id': _selectedCatId,
      'cat_name': _selectedCatName.trim(),
      'vaccine': _vaccineController.text.trim(),
      'veterinary': _veterinaryController.text.trim(),
      'phone': _phoneController.text.trim(),
      'address': _addressController.text.trim(),
      'note': _noteController.text.trim(),
      'receive_date': startDateOnly,
    };

    final String apiUrl =
        widget.editMode ? '${_baseUrl}update_vaccine_reminder.php' : '${_baseUrl}add_vaccine_reminder.php';

    if (widget.editMode) {
      final id = widget.existingReminder?['id'];
      if (id == null) {
        _showSnack("Missing reminder ID for editing.");
        setState(() => _saving = false);
        return;
      }
      reminderData['id'] = id;
    }

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(reminderData),
      );

      final body = response.body.trim();
      if (body.isEmpty) {
        _showSnack("Save failed: server returned empty response (HTTP ${response.statusCode})");
        return;
      }

      final data = jsonDecode(body);
      _showSnack(data['message']?.toString() ?? "Saved");

      if (data['status'] == 'success' && mounted) {
        if (_notificationEnabled && _notificationTimes.isNotEmpty) {
          await NotificationService.scheduleVaccinationNotifications(
            catName: _selectedCatName.trim().isEmpty ? "Your cat" : _selectedCatName.trim(),
            vaccineName: _vaccineController.text.trim(),
            range: _selectedDateRange!,
            times: List<TimeOfDay>.from(_notificationTimes),
          );
          _showSnack("Vaccination notifications scheduled!");
        }

        Navigator.pop(context, true);
      }
    } catch (e) {
      _showSnack('Error: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteReminder() async {
    final reminderIdRaw = widget.existingReminder?['id'];
    final reminderId = int.tryParse(reminderIdRaw?.toString() ?? '') ?? 0;
    if (reminderId <= 0) {
      _showSnack("Missing reminder ID");
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Reminder"),
        content: const Text("Are you sure you want to delete this vaccination reminder?"),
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

    final response = await http.post(
      Uri.parse('${_baseUrl}delete_vaccine_reminder.php'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'id': reminderId}),
    );

    final body = response.body.trim();
    if (body.isEmpty) {
      _showSnack("Delete failed: server returned empty response (HTTP ${response.statusCode})");
      return;
    }

    final data = jsonDecode(body);
    if (data['status'] == 'success') {
      _showSnack('Reminder deleted');
      Navigator.pop(context, true);
    } else {
      _showSnack('Delete failed: ${data['message']}');
    }
  }

  @override
  void dispose() {
    _vaccineController.dispose();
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
    Color iconColor = const Color(0xFF1A1A1A),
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
        child: Icon(icon, size: 20, color: iconColor),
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

  String _rangeLabel(DateTimeRange? r) {
    if (r == null) return 'Not selected';
    final s = r.start.toString().split(' ')[0];
    final e = r.end.toString().split(' ')[0];
    return (s == e) ? s : '$s  →  $e';
  }

  @override
  Widget build(BuildContext context) {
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
                              widget.editMode ? 'Edit Vaccination Reminder' : 'Add Vaccination Reminder',
                              style: const TextStyle(
                                fontFamily: _font,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1A1A1A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Keep vaccine schedules and vet details organised.',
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
                          iconColor: Colors.redAccent,
                          onTap: _deleteReminder,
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
                                  decoration: _inputDec('Select cat'),
                                  initialValue: _selectedCatId,
                                  items: _cats
                                      .map((c) {
                                        final id = int.tryParse(c['id'].toString());
                                        final name = (c['cat_name'] ?? '').toString();
                                        if (id == null) return null;
                                        return DropdownMenuItem<int>(
                                          value: id,
                                          child: Text(
                                            name.isEmpty ? 'Cat #$id' : name,
                                            style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w800),
                                          ),
                                        );
                                      })
                                      .whereType<DropdownMenuItem<int>>()
                                      .toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedCatId = value;
                                      final match = _cats.where((c) => c['id'].toString() == value.toString());
                                      if (match.isNotEmpty) {
                                        _selectedCatName = (match.first['cat_name'] ?? '').toString();
                                      }
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(height: 14),

                              _dashboardCard(
                                title: 'Vaccine details',
                                icon: Icons.vaccines_rounded,
                                accent: _pastelYellow,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Vaccine name *',
                                      style: TextStyle(
                                        fontFamily: _font,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.black.withOpacity(0.75),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    TextField(
                                      controller: _vaccineController,
                                      decoration: _inputDec('E.g. FVRCP, Rabies, FeLV'),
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
                                title: 'Schedule & notifications',
                                icon: Icons.notifications_active_outlined,
                                accent: _pastelYellow,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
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
}
