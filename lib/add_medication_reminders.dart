import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'notification_service.dart';

class AddMedicationReminders extends StatefulWidget {
  final bool editMode;
  final Map<String, dynamic>? existingReminder;

  const AddMedicationReminders({
    super.key,
    this.editMode = false,
    this.existingReminder,
  });

  @override
  State<AddMedicationReminders> createState() => _AddMedicationRemindersState();
}

class _AddMedicationRemindersState extends State<AddMedicationReminders> {
  final TextEditingController _drugNameController = TextEditingController();
  final TextEditingController _dosageController = TextEditingController();
  final TextEditingController _sideEffectsController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  // Cat dropdown
  List<dynamic> _cats = [];
  int? _selectedCatId;
  String _selectedCatName = "";
  bool _loadingCats = true;

  // Drug dropdown
  final List<String> _drugOptions = const [
    'Amoxicillin (antibiotic)',
    'Gabapentin (pain/anxiety)',
    'Frontline (flea/tick)',
    'Cerenia (anti-vomiting)',
    'Prednisolone (inflammation)',
    'Fluoxetine (anxiety)',
    'Other...',
  ];
  String? _selectedDrugOption;
  bool get _isOtherDrug => _selectedDrugOption == 'Other...';

  // Fields
  String? _selectedUnit;
  String? _selectedFrequency;

  // Notification section (date range + times + toggle)
  bool _notificationEnabled = false;
  DateTimeRange? _notificationDateRange;
  final List<TimeOfDay> _notificationTimes = [];

  final List<String> _units = [
    'grams (g)',
    'milligrams (mg)',
    'mcg',
    'milliliter (ml)',
    'drop',
    'oz',
    'tablet',
  ];

  final List<String> _frequencies = [
    'As needed',
    'Once per day',
    'Twice per day',
    '3 times per day',
    '4 times per day',
    'Add custom...',
  ];

  static const String _baseUrl = 'http://192.168.100.101/pawsome_care/pawsome_php/';
  bool _saving = false;

  // UI theme (match dashboard/login)
  static const String _font = 'VarelaRound';
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  int? get _editingId {
    if (!widget.editMode) return null;
    final raw = widget.existingReminder?['id'];
    return int.tryParse(raw?.toString() ?? '');
  }

  @override
  void initState() {
    super.initState();
    _fetchCats();
  }

  Future<void> _fetchCats() async {
    final url = Uri.parse('${_baseUrl}get_cats.php');
    try {
      final res = await http.get(url);
      final decoded = jsonDecode(res.body);

      if (decoded is List) {
        // Defensive: de-duplicate cats by id to avoid DropdownButton value collisions
        final uniqueCats = <dynamic>[];
        final seenIds = <String>{};
        for (final c in decoded) {
          if (c is Map) {
            final id = (c['id'] ?? '').toString();
            if (id.isEmpty) continue;
            if (seenIds.add(id)) uniqueCats.add(c);
          }
        }

        setState(() {
          _cats = uniqueCats;
          _loadingCats = false;
        });

if (widget.editMode) {
          _loadExistingIntoForm();
        } else {
          // Default first cat if available
          if (_cats.isNotEmpty) {
            final first = _cats.first;
            setState(() {
              _selectedCatId ??= int.tryParse(first['id'].toString());
              _selectedCatName = (first['cat_name'] ?? '').toString();
            });
          }
        }
      } else {
        setState(() => _loadingCats = false);
        _showSnack('Failed to load cats (unexpected response).');
      }
    } catch (e) {
      setState(() => _loadingCats = false);
      _showSnack('Failed to load cats: $e');
    }
  }

  void _loadExistingIntoForm() {
    final r = widget.existingReminder;
    if (r == null) return;

    // cat_id
    final catId = int.tryParse(r['cat_id']?.toString() ?? '');
    if (catId != null) {
      _selectedCatId = catId;
      final match = _cats.where((c) => c['id'].toString() == catId.toString());
      if (match.isNotEmpty) {
        _selectedCatName = (match.first['cat_name'] ?? '').toString();
      }
    }

    // DB uses: details = drug name
    final details = (r['details'] ?? '').toString().trim();
    _drugNameController.text = details;

    // Try match dropdown
    final matchedOption = _drugOptions.firstWhere(
      (o) => o != 'Other...' && o.trim() == details,
      orElse: () => 'Other...',
    );
    _selectedDrugOption = matchedOption;

    _dosageController.text = (r['dosage'] ?? '').toString();
    _selectedUnit =
        (r['unit'] ?? '').toString().isEmpty ? null : (r['unit'] ?? '').toString();
    _selectedFrequency = (r['frequency'] ?? '').toString().isEmpty
        ? null
        : (r['frequency'] ?? '').toString();
    _sideEffectsController.text = (r['side_effects'] ?? '').toString();
    _noteController.text = (r['notes'] ?? '').toString();

    // reminder_date is a single date in your DB; we set range start=end
    final dateStr = (r['reminder_date'] ?? '').toString();
    final parsedDate = DateTime.tryParse(dateStr);
    if (parsedDate != null) {
      _notificationDateRange = DateTimeRange(start: parsedDate, end: parsedDate);
    }

    // Notification settings are not stored in DB yet, so default off.
    _notificationEnabled = false;
    _notificationTimes.clear();

    setState(() {});
  }

  Future<void> _pickNotificationDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023),
      lastDate: DateTime(2035),
      initialDateRange: _notificationDateRange,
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
    if (picked != null) setState(() => _notificationDateRange = picked);
  }

  Future<void> _addNotificationTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            textTheme: Theme.of(context).textTheme.apply(fontFamily: _font),
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: _pastelPurple,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _notificationTimes.add(picked));
    }
  }

  Future<void> _handleCustomFrequency(BuildContext dialogContext) async {
    final controller = TextEditingController();
    final custom = await showDialog<String>(
      context: dialogContext,
      builder: (ctx) => AlertDialog(
        title: const Text("Add Custom Frequency"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: "Enter custom frequency"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text("Add"),
          ),
        ],
      ),
    );

    if (!mounted) return;

    if (custom != null && custom.isNotEmpty) {
      setState(() {
        // Avoid duplicates; keep "Add custom..." as the last item.
        if (!_frequencies.contains(custom)) {
          final insertIndex = (_frequencies.length - 1).clamp(0, _frequencies.length);
          _frequencies.insert(insertIndex, custom);
        }
        _selectedFrequency = custom;
      });
    } else {
      // User cancelled or left empty — reset to "no selection" so validation works.
      if (_selectedFrequency == 'Add custom...') {
        setState(() => _selectedFrequency = null);
      }
    }
  }

  void _onDrugChanged(String? value) {
    setState(() {
      _selectedDrugOption = value;
      if (value == null) return;

      if (value == 'Other...') {
        _drugNameController.clear();
      } else {
        _drugNameController.text = value;
      }
    });
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg, style: const TextStyle(fontFamily: _font))) );
  }

  Future<void> _deleteReminder() async {
    final id = _editingId;
    if (id == null) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Reminder"),
        content: const Text("Are you sure you want to delete this medication reminder?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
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
      final url = Uri.parse('${_baseUrl}delete_medication_reminder.php');
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'id': id}),
      );

      final data = jsonDecode(res.body);
      if (data['status'] == 'success') {
        _showSnack("Deleted");
        if (!mounted) return;
        Navigator.pop(context, true);
      } else {
        _showSnack(data['message']?.toString() ?? "Delete failed");
      }
    } catch (e) {
      _showSnack("Delete error: $e");
    }
  }

  Future<void> _saveMedication() async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      final drugName = _drugNameController.text.trim();

      if (_selectedCatId == null) {
        _showSnack("Please select a cat.");
        return;
      }

      if (_selectedDrugOption == null) {
        _showSnack("Please select a drug name.");
        return;
      }

      if (_isOtherDrug && drugName.isEmpty) {
        _showSnack("Please enter the drug name.");
        return;
      }

      if (_selectedUnit == null ||
          _dosageController.text.trim().isEmpty ||
          _selectedFrequency == null) {
        _showSnack("Please fill in all required fields.");
        return;
      }

      // Date range is required (used as reminder start/end)
      if (_notificationDateRange == null) {
        _showSnack("Please pick the date range.");
        return;
      }

      // If notifications enabled, require at least 1 time
      if (_notificationEnabled && _notificationTimes.isEmpty) {
        _showSnack("Please add at least one notification time.");
        return;
      }

      final payload = {
        'cat_id': _selectedCatId,
        'drug_name': drugName,
        'dosage': _dosageController.text.trim(),
        'unit': _selectedUnit,
        'frequency': _selectedFrequency,
        'side_effects': _sideEffectsController.text.trim(),
        'note': _noteController.text.trim(),
        'start_date': _notificationDateRange!.start.toString().split(' ')[0],
        'end_date': _notificationDateRange!.end.toString().split(' ')[0],
      };

      late Uri url;
      if (widget.editMode) {
        final id = _editingId;
        if (id == null) {
          _showSnack("Missing reminder ID for editing.");
          return;
        }
        payload['id'] = id;
        url = Uri.parse('${_baseUrl}update_medication_reminder.php');
      } else {
        url = Uri.parse('${_baseUrl}add_medication_reminder.php');
      }

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      final data = jsonDecode(response.body);
      _showSnack(data['message']?.toString() ?? 'Saved');

      if (data['status'] == 'success') {
        // Schedule notifications locally AFTER server save success
        if (_notificationEnabled) {
          await NotificationService.scheduleMedicationNotifications(
            catName: _selectedCatName.isEmpty ? "Your cat" : _selectedCatName,
            drugName: drugName,
            range: _notificationDateRange!,
            times: List<TimeOfDay>.from(_notificationTimes),
          );
          _showSnack("Medication notifications scheduled!");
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

  @override
  void dispose() {
    _drugNameController.dispose();
    _dosageController.dispose();
    _sideEffectsController.dispose();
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
    bool danger = false,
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
                : (danger
                    ? const LinearGradient(colors: [Color(0xFFFF6B6B), Color(0xFFFFB3B3)])
                    : LinearGradient(colors: [_pastelPurple.withOpacity(0.95), _pastelYellow.withOpacity(0.95)])),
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
              textAlign: TextAlign.center,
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
                              widget.editMode ? 'Edit Medication' : 'Add Medication',
                              style: const TextStyle(
                                fontFamily: _font,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1A1A1A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Schedule doses and keep important details in one place.',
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
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _dashboardCard(
                          title: 'Cat',
                          icon: Icons.pets_rounded,
                          accent: _pastelPurple,
                          child: _loadingCats
                              ? const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 10),
                                  child: Center(child: CircularProgressIndicator()),
                                )
                              : DropdownButtonFormField<int>(
                                  isExpanded: true,
                                  decoration: _inputDec('Select cat'),
                                  initialValue: (_selectedCatId != null && _cats.any((c) => c['id'].toString() == _selectedCatId.toString()))
                                      ? _selectedCatId
                                      : null,
                                  items: _cats
                                      .map((c) {
                                        final id = int.tryParse(c['id'].toString());
                                        final name = (c['cat_name'] ?? '').toString();
                                        if (id == null) return null;
                                        return DropdownMenuItem<int>(
                                          value: id,
                                          child: Text(
                                            name.isEmpty ? 'Cat #$id' : name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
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
                          title: 'Medication',
                          icon: Icons.medication_outlined,
                          accent: _pastelYellow,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Drug name *',
                                style: TextStyle(
                                  fontFamily: _font,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.black.withOpacity(0.75),
                                ),
                              ),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                decoration: _inputDec('Select drug'),
                                initialValue: _selectedDrugOption,
                                items: _drugOptions
                                    .map((o) => DropdownMenuItem<String>(
                                          value: o,
                                          child: Text(
                                            o,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w800),
                                          ),
                                        ))
                                    .toList(),
                                onChanged: (v) {
                                  setState(() {
                                    _selectedDrugOption = v;
                                    if (v != null && v != 'Other...') {
                                      _drugNameController.text = v;
                                    } else {
                                      _drugNameController.clear();
                                    }
                                  });
                                },
                              ),
                              if (_isOtherDrug) ...[
                                const SizedBox(height: 10),
                                TextField(
                                  controller: _drugNameController,
                                  decoration: _inputDec('Enter drug name'),
                                  style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w800),
                                ),
                              ],
                              const SizedBox(height: 14),

                              Text(
                                'Dosage & unit *',
                                style: TextStyle(
                                  fontFamily: _font,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.black.withOpacity(0.75),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _dosageController,
                                      keyboardType: TextInputType.text,
                                      decoration: _inputDec('Dosage'),
                                      style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      isExpanded: true,
                                      decoration: _inputDec('Unit'),
                                      initialValue: _selectedUnit,
                                      items: _units
                                          .map((u) => DropdownMenuItem<String>(
                                                value: u,
                                                child: Text(
                                                  u,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w800),
                                                ),
                                              ))
                                          .toList(),
                                      onChanged: (v) => setState(() => _selectedUnit = v),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        _dashboardCard(
                          title: 'Frequency & Side effects',
                          icon: Icons.repeat_rounded,
                          accent: _pastelPurple,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Frequency *',
                                style: TextStyle(
                                  fontFamily: _font,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.black.withOpacity(0.75),
                                ),
                              ),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                decoration: _inputDec('Select frequency'),
                                initialValue: _selectedFrequency,
                                items: _frequencies
                                    .map((f) => DropdownMenuItem<String>(
                                          value: f,
                                          child: Text(
                                            f,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w800),
                                          ),
                                        ))
                                    .toList(),
                                onChanged: (v) async {
                                  if (v == null) return;
                                  // Let user type a custom frequency when choosing the last option.
                                  if (v == 'Add custom...') {
                                    await _handleCustomFrequency(context);
                                    return;
                                  }
                                  setState(() {
                                    _selectedFrequency = v;
                                  });
                                },
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Side effects (optional)',
                                style: TextStyle(
                                  fontFamily: _font,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.black.withOpacity(0.75),
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _sideEffectsController,
                                maxLines: 2,
                                decoration: _inputDec('E.g. drowsiness, nausea...'),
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
                                onTap: _pickNotificationDateRange,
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
                          text: _saving
                              ? 'Saving...'
                              : (widget.editMode ? 'Update Reminder' : 'Save Reminder'),
                          onTap: _saving ? null : _saveMedication,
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
