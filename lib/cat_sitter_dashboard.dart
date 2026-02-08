import 'dart:async';

import 'package:flutter/material.dart';

import 'api_service.dart';
import 'notification_service.dart';
import 'cat_sitter_profile.dart';
import 'task_progress.dart';
import 'view_all_client.dart';

class CatSitterDashboard extends StatefulWidget {
  final int sitterId;

  const CatSitterDashboard({super.key, required this.sitterId});

  @override
  State<CatSitterDashboard> createState() => _CatSitterDashboardState();
}

class _TaskSnapshot {
  final String status; // pending / in_progress / completed
  final String approval; // waiting / approved / rejected / ...

  const _TaskSnapshot({required this.status, required this.approval});
}

class _CatSitterDashboardState extends State<CatSitterDashboard>
    with WidgetsBindingObserver {
  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  Timer? _timer;
  bool _polling = false;

  String? _avatarPath; // e.g. uploads/profile_pics/...

  // last known snapshot per task id
  final Map<int, _TaskSnapshot> _last = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Ensure plugin is ready.
    NotificationService.init();

    // Load sitter avatar for top-right icon.
    _loadAvatar();

    // Start polling.
    _pollNow();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _pollNow());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // When returning to the app, poll immediately.
    if (state == AppLifecycleState.resumed) {
      _pollNow();
      _loadAvatar();
    }
  }

  Future<void> _loadAvatar() async {
    try {
      final res = await ApiService.getJson(
        'get_sitter_profile_details.php?sitter_id=${widget.sitterId}',
      );

      if (res is Map && res['status'] == 'success' && res['data'] is Map) {
        final data = Map<String, dynamic>.from(res['data']);
        final p = (data['profile_picture'] ?? '').toString().trim();
        if (!mounted) return;
        setState(() => _avatarPath = p.isEmpty ? null : p);
      }
    } catch (_) {
      // ignore
    }
  }

  Future<void> _pollNow() async {
    if (_polling) return;
    _polling = true;

    try {
      final res = await ApiService.getJson(
        'get_sitter_tasks.php?sitter_id=${widget.sitterId}',
      );

      if (res is! Map || res['status'] != 'success') return;

      final List<dynamic> data = (res['data'] as List?) ?? const [];
      final Set<int> currentIds = {};
      bool anyRejectedInThisPoll = false;
      final List<String> pendingApprovedCats = [];

      for (final raw in data) {
        if (raw is! Map) continue;
        final m = Map<String, dynamic>.from(raw);

        final int id = int.tryParse(m['id']?.toString() ?? '') ?? 0;
        if (id <= 0) continue;
        currentIds.add(id);

        final String catName = (m['cat_name'] ?? 'Cat').toString().trim();
        final String status =
            (m['status'] ?? '').toString().trim().toLowerCase();

        // Normalize approval so NULL/empty behaves like "waiting".
        final String approvalRaw =
            (m['approval_status'] ?? '').toString().trim();
        final String approval =
            approvalRaw.isEmpty ? 'waiting' : approvalRaw.toLowerCase();

        final prev = _last[id];

        if (prev == null) {
          // ✅ NEW: Task assigned
          if (status == 'pending' && approval == 'waiting') {
            final date = (m['task_date_only'] ?? '').toString().trim();
            final time = (m['task_time'] ?? '').toString().trim();
            final whenText = [
              if (date.isNotEmpty) date,
              if (time.isNotEmpty) time,
            ].join(' ');

            await NotificationService.showCareTaskAssignedNotification(
              catName: catName,
              whenText: whenText,
              taskId: id,
            );
          }

          if (approval == 'approved' && status == 'completed') {
            pendingApprovedCats.add(catName);
          } else if (approval == 'rejected') {
            anyRejectedInThisPoll = true;
            await NotificationService.showTaskNeedsChanges(
              catName: catName,
              taskId: id,
            );
          }
        } else {
          if (approval == 'approved' &&
              status == 'completed' &&
              prev.approval != 'approved') {
            await NotificationService.showTaskApproved(
              catName: catName,
              taskId: id,
            );
          }

          if (prev.approval != 'rejected' && approval == 'rejected') {
            anyRejectedInThisPoll = true;
            await NotificationService.showTaskNeedsChanges(
              catName: catName,
              taskId: id,
            );
          }

          final bool looksRejected =
              prev.status == 'completed' && status == 'in_progress';
          if (looksRejected) {
            anyRejectedInThisPoll = true;
            await NotificationService.showTaskNeedsChanges(
              catName: catName,
              taskId: id,
            );
          }
        }

        _last[id] = _TaskSnapshot(status: status, approval: approval);
      }

      if (!anyRejectedInThisPoll && pendingApprovedCats.isNotEmpty) {
        for (final c in pendingApprovedCats) {
          await NotificationService.showTaskApproved(catName: c);
        }
      }

      _last.removeWhere((id, _) => !currentIds.contains(id));
    } catch (_) {
      // ignore
    } finally {
      _polling = false;
    }
  }

  // ✅ FIXED: correct widget names (TaskProgress, ViewAllClient)
  void _openMyCareTasks() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TaskProgress(sitterId: widget.sitterId),
      ),
    );
  }

  void _openClients() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewAllClient(sitterId: widget.sitterId),
      ),
    );
  }

  void _openMyProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CatSitterProfilePage(sitterId: widget.sitterId),
      ),
    ).then((_) => _loadAvatar());
  }

  Future<void> _confirmLogout() async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text(
            'Log out',
            style: TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w900,
            ),
          ),
          content: const Text(
            'Are you sure you want to log out?',
            style: TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w800,
              color: Colors.black87,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  fontFamily: _font,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _brand,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text(
                'Log out',
                style: TextStyle(
                  fontFamily: _font,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (ok == true && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScaleFactorOf(context).clamp(1.0, 1.35);
    final cardExtent = 205.0 + (textScale - 1.0) * 90.0;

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
              onRefresh: () async => _pollNow(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTopBar(context),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.92),
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 14,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [_pastelPurple, _pastelYellow],
                              ),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Icon(Icons.pets_rounded,
                                color: Colors.black87),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              "Welcome back!\nCheck your assigned care tasks and updates.",
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1A1A1A),
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      "Quick actions",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 10),
                    GridView(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: cardExtent,
                      ),
                      children: [
                        _ServiceCard(
                          title: "My\nCare Tasks",
                          subtitle: "View pending,\nin progress tasks",
                          icon: Icons.task_alt_rounded,
                          background: const Color(0xFFD9CCFF),
                          onTap: _openMyCareTasks,
                          fontFamily: _font,
                        ),
                        _ServiceCard(
                          title: "Client\nInfo",
                          subtitle: "View cat owner\ndetails",
                          icon: Icons.people_alt_rounded,
                          background: const Color(0xFFFFE59A),
                          onTap: _openClients,
                          fontFamily: _font,
                        ),
                        _ServiceCard(
                          title: "My\nProfile",
                          subtitle: "Update personal\ninformation",
                          icon: Icons.person_rounded,
                          background: const Color(0xFFCDEBFF),
                          onTap: _openMyProfile,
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
    final String? avatarPath = _avatarPath;
    final ImageProvider? avatarProvider =
        (avatarPath == null || avatarPath.trim().isEmpty)
            ? null
            : NetworkImage('${ApiService.baseUrl}$avatarPath');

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
              child:
                  const Icon(Icons.menu_rounded, color: Color(0xFF1A1A1A)),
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
              "Cat Sitter",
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
          onTap: _openMyProfile,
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
              backgroundImage: avatarProvider,
              child: avatarProvider == null
                  ? const Icon(Icons.person, color: Colors.black54)
                  : null,
            ),
          ),
        ),
      ],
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
                "Cat Sitter Menu",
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
              leading: const Icon(Icons.task_alt_rounded),
              title: const Text(
                "My Care Tasks",
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              onTap: () {
                Navigator.pop(context);
                _openMyCareTasks();
              },
            ),
            ListTile(
              leading: const Icon(Icons.people_alt_rounded),
              title: const Text(
                "View Clients",
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              onTap: () {
                Navigator.pop(context);
                _openClients();
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_rounded),
              title: const Text(
                "My Profile",
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              onTap: () {
                Navigator.pop(context);
                _openMyProfile();
              },
            ),
            const Divider(height: 18),
            ListTile(
              leading: const Icon(Icons.logout_rounded,
                  color: Colors.redAccent),
              title: const Text(
                "Logout",
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              onTap: () async {
                Navigator.pop(context);
                await Future.delayed(const Duration(milliseconds: 120));
                if (!mounted) return;
                await _confirmLogout();
              },
            ),
          ],
        ),
      ),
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
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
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
                decoration:
                    BoxDecoration(color: background, shape: BoxShape.circle),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: background.withOpacity(0.75),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: Colors.black87),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: fontFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF1A1A1A),
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Text(
                    subtitle,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Colors.black54,
                      height: 1.30,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 10,
                          offset: const Offset(0, 6),
                        )
                      ],
                    ),
                    child: const Icon(Icons.arrow_forward_rounded,
                        color: Color(0xFF1A1A1A)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
