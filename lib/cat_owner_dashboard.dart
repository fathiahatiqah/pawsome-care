import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'grooming_reminders.dart';
import 'manage_care_task.dart';
import 'manage_cat_profile_page.dart';
import 'manage_cat_sitter.dart';
import 'notification_service.dart';
import 'set_health_reminders.dart';
import 'cat_owner_profile.dart';

class CatOwnerDashboard extends StatefulWidget {
  final int ownerId;

  const CatOwnerDashboard({super.key, required this.ownerId});

  @override
  State<CatOwnerDashboard> createState() => _CatOwnerDashboardState();
}

class _CatOwnerDashboardState extends State<CatOwnerDashboard> {
  static const String _baseUrl = 'http://192.168.100.101/pawsome_care/pawsome_php/';
  static const String _appRootUrl = 'http://192.168.100.101/pawsome_care/';
  static const String _uploadsUrl = 'http://192.168.100.101/pawsome_care/uploads/';

  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  Timer? _pollTimer;
  bool _polling = false;
  bool _baselineLoaded = false;

  final Map<int, String> _lastKeyByTaskId = {};

  bool _petsLoading = true;
  List<_PetCardModel> _pets = [];

  bool _ownerProfileLoading = true;
  String _ownerProfileImage = '';

  @override
  void initState() {
    super.initState();
    _startPollingCompletedTasks();
    _fetchMyPets();
    _fetchOwnerProfileMini();
  }

  void _startPollingCompletedTasks() {
    _pollOwnerTasks();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _pollOwnerTasks(),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _pollOwnerTasks() async {
    if (_polling) return;
    _polling = true;

    try {
      final url = Uri.parse(
        "${_baseUrl}get_owner_tasks.php?owner_id=${widget.ownerId}",
      );

      final res = await http.get(url);
      final body = res.body.trim();
      if (body.isEmpty) return;

      final decoded = jsonDecode(body);
      if (decoded is! Map) return;
      if (decoded['status'] != 'success') return;

      final List list = (decoded['data'] as List?) ?? const [];

      final Map<int, String> next = {};
      int awaitingApprovalCount = 0;

      for (final item in list) {
        if (item is! Map) continue;

        final id = int.tryParse(item['id']?.toString() ?? '') ?? 0;
        if (id <= 0) continue;

        final status = (item['status'] ?? '').toString().toLowerCase();
        final approvalRaw = item['approval_status'];
        final approval =
            (approvalRaw == null || approvalRaw.toString().trim().isEmpty)
                ? 'waiting'
                : approvalRaw.toString().toLowerCase();

        final key = "$status|$approval";
        next[id] = key;

        if (key == 'completed|waiting') awaitingApprovalCount++;

        final oldKey = _lastKeyByTaskId[id];
        final shouldNotify =
            (key == 'completed|waiting') && (oldKey != 'completed|waiting');

        if (_baselineLoaded && shouldNotify) {
          final catName = (item['cat_name'] ?? 'Your cat').toString();
          final date = (item['task_date_only'] ?? '').toString();
          final time = item['task_time']?.toString();

          await NotificationService.showOwnerTaskNeedsApproval(
            taskId: id,
            catName: catName,
            date: date,
            time: time,
          );
        }
      }

      if (!_baselineLoaded && awaitingApprovalCount > 0) {
        await NotificationService.showOwnerTasksAwaitingApprovalSummary(
          count: awaitingApprovalCount,
        );
      }

      _lastKeyByTaskId
        ..clear()
        ..addAll(next);

      _baselineLoaded = true;
    } catch (e) {
      debugPrint('Owner polling error: $e');
    } finally {
      _polling = false;
    }
  }

  Future<int?> _getAssignedSitterUserId() async {
    final url = Uri.parse(
      "${_baseUrl}get_sitter_for_owner.php?owner_id=${widget.ownerId}",
    );

    try {
      final response = await http.get(url);
      if (response.body.isEmpty) return null;

      final data = jsonDecode(response.body);

      if (data is Map && data["status"] == "success") {
        return data["sitter_id"]; // users.id
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  String? _resolveCatImageUrl(String? raw) {
    final s = (raw ?? '').trim();
    if (s.isEmpty) return null;

    if (s.startsWith('http://') || s.startsWith('https://')) return s;

    if (s.startsWith('uploads/')) return _appRootUrl + s;
    if (s.startsWith('/uploads/')) return _appRootUrl + s.substring(1);

    return _uploadsUrl + s; // filename only
  }

  Future<void> _fetchMyPets() async {
    setState(() => _petsLoading = true);

    try {
      final url = Uri.parse(
        "${_baseUrl}get_cats.php?owner_id=${widget.ownerId}",
      );

      final res = await http.get(url);
      if (res.statusCode != 200) {
        setState(() {
          _pets = [];
          _petsLoading = false;
        });
        return;
      }

      final decoded = jsonDecode(res.body);
      if (decoded is! List) {
        setState(() {
          _pets = [];
          _petsLoading = false;
        });
        return;
      }

      final pets = decoded
          .whereType<Map>()
          .map((m) => _PetCardModel.fromJson(Map<String, dynamic>.from(m)))
          .where((p) => p.ownerId == widget.ownerId) // ✅ filter
          .toList();

      setState(() {
        _pets = pets;
        _petsLoading = false;
      });
    } catch (e) {
      debugPrint("Fetch pets error: $e");
      setState(() {
        _pets = [];
        _petsLoading = false;
      });
    }
  }

  Future<void> _fetchOwnerProfileMini() async {
    setState(() => _ownerProfileLoading = true);
    try {
      final url = Uri.parse(
        "${_baseUrl}get_owner_profile.php?owner_id=${widget.ownerId}",
      );

      final res = await http.get(url);
      final body = res.body.trim();
      if (body.isEmpty) {
        setState(() {
          _ownerProfileImage = '';
          _ownerProfileLoading = false;
        });
        return;
      }

      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['status'] == 'success') {
        final data = (decoded['data'] as Map?) ?? {};
        setState(() {
          _ownerProfileImage = (data['profile_image'] ?? '').toString();
          _ownerProfileLoading = false;
        });
      } else {
        setState(() {
          _ownerProfileImage = '';
          _ownerProfileLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Fetch owner profile mini error: $e');
      setState(() {
        _ownerProfileImage = '';
        _ownerProfileLoading = false;
      });
    }
  }

  Future<void> _openOwnerProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CatOwnerProfilePage(ownerId: widget.ownerId),
      ),
    );
    // Refresh mini avatar after profile edits
    if (mounted) {
      _fetchOwnerProfileMini();
    }
  }

  Future<void> _confirmLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Log out',
          style: TextStyle(fontFamily: _font, fontWeight: FontWeight.w900),
        ),
        content: const Text(
          'Log out and return to the home page?',
          style: TextStyle(fontFamily: _font, fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(fontFamily: _font, fontWeight: FontWeight.w900),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Log out',
              style: TextStyle(
                fontFamily: _font,
                fontWeight: FontWeight.w900,
                color: Colors.red,
              ),
            ),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) return;

    // Clear navigation stack back to the first page (MyHomePage).
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _openManageCats() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ManageCatProfilePage(ownerId: widget.ownerId),
      ),
    );
    _fetchMyPets();
  }

  void _openHealthReminders() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SetHealthReminders()),
    );
  }

  void _openGroomingReminders() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const GroomingReminders()),
    );
  }

  void _openManageSitter() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ManageCatSitter(ownerId: widget.ownerId),
      ),
    );
  }

  Future<void> _openManageCareTask() async {
    int? sitterUserId = await _getAssignedSitterUserId();

    if (sitterUserId == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("No cat sitter assigned yet. Please assign a sitter first."),
        ),
      );
      return;
    }

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ManageCareTask(
          ownerId: widget.ownerId,
          sitterUserId: sitterUserId,
        ),
      ),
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
        drawer: _buildDrawer(),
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
              onRefresh: () async {
                await _fetchMyPets();
                await _fetchOwnerProfileMini();
                await _pollOwnerTasks();
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTopBar(context),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        const Text(
                          "My cats",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF1A1A1A),
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: _openManageCats,
                          child: const Text(
                            "Add cat",
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: _brand,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    _buildPetsRow(),

                    const SizedBox(height: 18),

                    const Row(
                      children: [
                        Text(
                          "Services",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF1A1A1A),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // ✅ FIX: fixed tile height so subtitle never gets clipped
                    GridView(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        // ✅ Slightly taller tiles to avoid RenderFlex overflow on smaller screens
                        // and when subtitles wrap into extra lines.
                        mainAxisExtent: 190,
                      ),
                      children: [
                        _ServiceCard(
                          title: "Health\nReminders",
                          subtitle: "Set meds, vaccine,\nvet check schedules",
                          icon: Icons.favorite_rounded,
                          background: const Color(0xFFBFA8FF),
                          onTap: _openHealthReminders,
                          fontFamily: _font,
                        ),
                        _ServiceCard(
                          title: "Grooming\nReminders",
                          subtitle: "Bath, nails,\ncare routines",
                          icon: Icons.content_cut_rounded,
                          background: const Color(0xFFFFE59A),
                          onTap: _openGroomingReminders,
                          fontFamily: _font,
                        ),
                        _ServiceCard(
                          title: "Manage\nCats",
                          subtitle: "Profiles, photos,\nmedical notes",
                          icon: Icons.pets_rounded,
                          background: const Color(0xFFCDEBFF),
                          onTap: _openManageCats,
                          fontFamily: _font,
                        ),
                        _ServiceCard(
                          title: "Manage\nCat Sitter",
                          subtitle: "Assign sitter,\nview details",
                          icon: Icons.person_rounded,
                          background: const Color(0xFFFFD6E8),
                          onTap: _openManageSitter,
                          fontFamily: _font,
                        ),
                        _ServiceCard(
                          title: "Care\nTasks",
                          subtitle: "Assign tasks,\napprove evidence",
                          icon: Icons.task_alt_rounded,
                          background: const Color(0xFFD9CCFF),
                          onTap: _openManageCareTask,
                          fontFamily: _font,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Row(
      children: [
        Builder(
          builder: (ctx) => InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => Scaffold.of(ctx).openDrawer(),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 8),
                  )
                ],
              ),
              child: const Icon(Icons.menu_rounded, color: Color(0xFF1A1A1A)),
            ),
          ),
        ),
        const Spacer(),
        Column(
          children: const [
            Text(
              "Pawsome Care",
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1A1A1A),
              ),
            ),
            SizedBox(height: 2),
            Text(
              "Cat Owner",
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.black54,
              ),
            ),
          ],
        ),
        const Spacer(),
        InkWell(
          onTap: _openOwnerProfile,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [_pastelPurple, _pastelYellow],
              ),
            ),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: Colors.white,
              backgroundImage: (!_ownerProfileLoading &&
                      _resolveCatImageUrl(_ownerProfileImage) != null)
                  ? NetworkImage(_resolveCatImageUrl(_ownerProfileImage)!)
                  : null,
              child: (_ownerProfileLoading ||
                      _resolveCatImageUrl(_ownerProfileImage) == null)
                  ? const Icon(Icons.person, color: Colors.black54)
                  : null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPetsRow() {
    if (_petsLoading) {
      return SizedBox(
        height: 190,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: 2,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, __) => _skeletonPetCard(),
        ),
      );
    }

    if (_pets.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.92),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 14,
              offset: const Offset(0, 10),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: _pastelPurple.withOpacity(0.45),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.pets_rounded, color: Colors.black54),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                "No cats added yet.\nTap “Add cat” to create a profile.",
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Colors.black87,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 195,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _pets.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final p = _pets[index];
          final bg = index % 2 == 0
              ? _pastelPurple.withOpacity(0.42)
              : _pastelYellow.withOpacity(0.60);

          final imageUrl = _resolveCatImageUrl(p.imageFile);

          final ageLabel = (p.ageYears != null && p.ageYears! > 0)
              ? "${p.ageYears} years old"
              : "Age: -";

          return InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: _openManageCats,
            child: Container(
              width: 160,
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.92),
                borderRadius: BorderRadius.circular(22),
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
                    top: -20,
                    child: Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: bg,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ageLabel,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      const Spacer(),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: SizedBox(
                          height: 102,
                          width: double.infinity,
                          child: (imageUrl != null)
                              ? Image.network(
                                  imageUrl,
                                  fit: BoxFit.cover,
                                  cacheWidth: 600,
                                  errorBuilder: (_, __, ___) => _petPlaceholder(),
                                  loadingBuilder: (context, child, progress) {
                                    if (progress == null) return child;
                                    return Container(
                                      color: Colors.grey.shade100,
                                      child: const Center(
                                        child: SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        ),
                                      ),
                                    );
                                  },
                                )
                              : _petPlaceholder(),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _petPlaceholder() {
    return Container(
      color: Colors.grey.shade100,
      child: const Center(
        child: Icon(Icons.pets_rounded, color: Colors.black38, size: 32),
      ),
    );
  }

  Widget _skeletonPetCard() {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 14,
            width: 90,
            decoration: BoxDecoration(
              color: Colors.black12,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            height: 10,
            width: 70,
            decoration: BoxDecoration(
              color: Colors.black12,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const Spacer(),
          Container(
            height: 102,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black12,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ],
      ),
    );
  }

  Drawer _buildDrawer() {
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  colors: [_pastelPurple, _pastelYellow],
                ),
              ),
              child: const Text(
                "Cat Owner Menu",
                style: TextStyle(
                  fontFamily: _font,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: Colors.black87,
                ),
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.pets_rounded),
              title: const Text("Manage Cats", style: TextStyle(fontWeight: FontWeight.w900)),
              onTap: () {
                Navigator.pop(context);
                _openManageCats();
              },
            ),
            ListTile(
              leading: const Icon(Icons.favorite_rounded),
              title: const Text("Health Reminders", style: TextStyle(fontWeight: FontWeight.w900)),
              onTap: () {
                Navigator.pop(context);
                _openHealthReminders();
              },
            ),
            ListTile(
              leading: const Icon(Icons.content_cut_rounded),
              title: const Text("Grooming Reminders", style: TextStyle(fontWeight: FontWeight.w900)),
              onTap: () {
                Navigator.pop(context);
                _openGroomingReminders();
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_rounded),
              title: const Text("Manage Cat Sitter", style: TextStyle(fontWeight: FontWeight.w900)),
              onTap: () {
                Navigator.pop(context);
                _openManageSitter();
              },
            ),
            ListTile(
              leading: const Icon(Icons.task_alt_rounded),
              title: const Text("Manage Care Task", style: TextStyle(fontWeight: FontWeight.w900)),
              onTap: () {
                Navigator.pop(context);
                _openManageCareTask();
              },
            ),

            const Divider(height: 18),
            ListTile(
              leading: const Icon(Icons.logout_rounded, color: Colors.red),
              title: const Text(
                "Log Out",
                style: TextStyle(fontWeight: FontWeight.w900, color: Colors.red),
              ),
              onTap: () {
                Navigator.pop(context);
                _confirmLogout();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PetCardModel {
  final int id;
  final int ownerId;
  final String name;
  final int? ageYears;
  final String? imageFile;

  _PetCardModel({
    required this.id,
    required this.ownerId,
    required this.name,
    this.ageYears,
    this.imageFile,
  });

  factory _PetCardModel.fromJson(Map<String, dynamic> json) {
    return _PetCardModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      ownerId: int.tryParse(json['owner_id']?.toString() ?? '') ?? 0,
      name: (json['cat_name'] ?? 'Unknown').toString(),
      ageYears: int.tryParse(json['age']?.toString() ?? ''),
      imageFile: (json['cat_image'] ?? '').toString(),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color background;
  final VoidCallback onTap;
  final String fontFamily;

  const _ServiceCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.background,
    required this.onTap,
    required this.fontFamily,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        // ✅ Standard padding (arrow is overlaid, and content has right padding so it never overlaps).
        padding: const EdgeInsets.all(14),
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
                  color: background.withOpacity(0.90),
                  shape: BoxShape.circle,
                ),
              ),
            ),

            // ✅ Arrow overlays (so text area gets full height)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.black.withOpacity(0.06)),
                ),
                child: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: Colors.black87,
                ),
              ),
            ),

            // ✅ Content column (space reserved for arrow button)
            Padding(
              // ✅ Reserve space for the arrow button; keep more width so subtitle wraps less.
              padding: const EdgeInsets.only(right: 40, bottom: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: background.withOpacity(0.75),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: const Color(0xFF1A1A1A)),
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: fontFamily,
                    fontWeight: FontWeight.w900,
                    fontSize: 14.5,
                    color: const Color(0xFF1A1A1A),
                    height: 1.08,
                  ),
                ),
                const SizedBox(height: 6),
                // ✅ Constrain subtitle height so it never causes RenderFlex overflow.
                Expanded(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Text(
                      subtitle,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: fontFamily,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.2,
                        color: Colors.black.withOpacity(0.55),
                        height: 1.25,
                      ),
                    ),
                  ),
                ),
              ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
