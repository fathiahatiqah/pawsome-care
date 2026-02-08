import 'package:flutter/material.dart';

import 'api_service.dart';
import 'task_model.dart';

class ViewTaskHistoryPage extends StatefulWidget {
  final int ownerId;
  final int sitterUserId;

  const ViewTaskHistoryPage({
    super.key,
    required this.ownerId,
    required this.sitterUserId,
  });

  @override
  State<ViewTaskHistoryPage> createState() => _ViewTaskHistoryPageState();
}

class _ViewTaskHistoryPageState extends State<ViewTaskHistoryPage> {
  bool _loading = true;
  List<CareTask> _completedTasks = [];

  // --- Match AddVeterinaryReminders / Dashboard style ---
  static const String _font = 'VarelaRound';
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);
  static const String _phpBase = "http://192.168.100.101/pawsome_care/pawsome_php/";

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    if (mounted) setState(() => _loading = true);

    final res = await ApiService.getJson(
      "get_owner_tasks.php?owner_id=${widget.ownerId}&sitter_user_id=${widget.sitterUserId}",
    );

    if (res["status"] == "success") {
      final List data = (res["data"] is List) ? (res["data"] as List) : [];
      _completedTasks = data
          .map((e) => CareTask.fromJson(Map<String, dynamic>.from(e)))
          // keep original intent: show only completed tasks
          .where((t) => t.status.toLowerCase() == "completed")
          .toList();
    } else {
      _completedTasks = [];
    }

    if (!mounted) return;
    setState(() => _loading = false);
  }

  Color _approvalColor(String? approval) {
    final a = (approval ?? '').toLowerCase().trim();
    if (a == 'approved') return Colors.green;
    if (a == 'rejected') return Colors.red;
    if (a == 'waiting') return Colors.orange;
    return Colors.grey;
  }

  String _approvalText(String? approval) {
    final a = (approval ?? '').trim();
    return a.isEmpty ? 'waiting' : a;
  }

  String _resolveImageUrl(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return s;
    if (s.startsWith('http://') || s.startsWith('https://')) return s;
    return "$_phpBase$s";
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
                            const Text(
                              'Task History',
                              style: TextStyle(
                                fontFamily: _font,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1A1A1A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Review completed care tasks and evidence uploaded by the sitter.',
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
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : RefreshIndicator(
                          onRefresh: _loadHistory,
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
                            children: [
                              if (_completedTasks.isEmpty)
                                const _EmptyState()
                              else
                                ..._completedTasks.map((task) {
                                  final approvalColor = _approvalColor(task.approvalStatus);
                                  final approvalText = _approvalText(task.approvalStatus);

                                  final sitterNote = (task.sitterNote ?? '').trim();
                                  final ownerNote = (task.ownerNote ?? '').trim();

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: _HistoryCard(
                                      title: task.catName.isEmpty ? '-' : task.catName,
                                      pillText: approvalText,
                                      pillColor: approvalColor,
                                      date: task.date.isEmpty ? '-' : task.date,
                                      time: (task.time ?? '-').toString(),
                                      address: task.address.isEmpty ? '-' : task.address,
                                      tasks: task.tasks,
                                      progress: task.progress,
                                      sitterNote: sitterNote,
                                      ownerNote: ownerNote,
                                      evidenceUrls: task.evidence
                                          .map(_resolveImageUrl)
                                          .where((e) => e.isNotEmpty)
                                          .toList(),
                                    ),
                                  );
                                }),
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

  // ---------------- UI helpers (same style as AddVeterinaryReminders) ----------------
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
        child: Icon(icon, size: 18, color: const Color(0xFF1A1A1A)),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  static const String _font = 'VarelaRound';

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
            child: Icon(Icons.history_rounded, color: Colors.black.withOpacity(0.75)),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No completed tasks yet',
                  style: TextStyle(
                    fontFamily: _font,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Completed tasks will appear here automatically.',
                  style: TextStyle(
                    fontFamily: _font,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF6B6B6B),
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

class _HistoryCard extends StatelessWidget {
  final String title;
  final String pillText;
  final Color pillColor;
  final String date;
  final String time;
  final String address;
  final List<String> tasks;
  final Map<String, bool> progress;
  final String sitterNote;
  final String ownerNote;
  final List<String> evidenceUrls;

  const _HistoryCard({
    required this.title,
    required this.pillText,
    required this.pillColor,
    required this.date,
    required this.time,
    required this.address,
    required this.tasks,
    required this.progress,
    required this.sitterNote,
    required this.ownerNote,
    required this.evidenceUrls,
  });

  static const String _font = 'VarelaRound';
  static const Color _pastelPurple = Color(0xFFD9CCFF);
  static const Color _pastelYellow = Color(0xFFFFF3B0);

  @override
  Widget build(BuildContext context) {
    final infoChips = <Widget>[
      _InfoChip(label: 'Date', value: date),
      _InfoChip(label: 'Time', value: time),
      _InfoChip(label: 'Address', value: address),
    ];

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
                color: _pastelPurple.withOpacity(0.55),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: -22,
            bottom: -22,
            child: Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                color: _pastelYellow.withOpacity(0.55),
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
                        color: _pastelPurple.withOpacity(0.75),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.pets_rounded, color: Color(0xFF1A1A1A)),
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
                    _Pill(text: pillText, color: pillColor),
                  ],
                ),
                const SizedBox(height: 12),

                Wrap(spacing: 10, runSpacing: 8, children: infoChips),
                const SizedBox(height: 12),

                const Text(
                  'Tasks',
                  style: TextStyle(
                    fontFamily: _font,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 8),
                ...tasks.map((t) {
                  final done = progress[t] == true;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          done ? Icons.check_circle_rounded : Icons.cancel_rounded,
                          size: 18,
                          color: done ? Colors.green : Colors.red,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            t,
                            style: const TextStyle(
                              fontFamily: _font,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),

                const SizedBox(height: 10),

                if (sitterNote.isNotEmpty) ...[
                  const _SectionTitle('Sitter Note'),
                  const SizedBox(height: 6),
                  _SectionBody(sitterNote),
                  const SizedBox(height: 10),
                ],

                if (ownerNote.isNotEmpty) ...[
                  const _SectionTitle('Owner Note'),
                  const SizedBox(height: 6),
                  _SectionBody(ownerNote),
                  const SizedBox(height: 10),
                ],

                const _SectionTitle('Evidence'),
                const SizedBox(height: 8),
                if (evidenceUrls.isEmpty)
                  Text(
                    'No evidence uploaded.',
                    style: TextStyle(
                      fontFamily: _font,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.black.withOpacity(0.55),
                    ),
                  )
                else
                  SizedBox(
                    height: 122,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: evidenceUrls.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (_, i) {
                        final url = evidenceUrls[i];
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: AspectRatio(
                            aspectRatio: 1.2,
                            child: Image.network(
                              url,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: Colors.black.withOpacity(0.06),
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.broken_image_rounded,
                                  color: Colors.black.withOpacity(0.5),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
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

class _Pill extends StatelessWidget {
  final String text;
  final Color color;

  const _Pill({required this.text, required this.color});

  static const String _font = 'VarelaRound';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: _font,
          fontSize: 12,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  static const String _font = 'VarelaRound';

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: _font,
        fontSize: 13.5,
        fontWeight: FontWeight.w900,
        color: Color(0xFF1A1A1A),
      ),
    );
  }
}

class _SectionBody extends StatelessWidget {
  final String text;
  const _SectionBody(this.text);

  static const String _font = 'VarelaRound';

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: _font,
          fontSize: 12.8,
          fontWeight: FontWeight.w800,
          color: Color(0xFF1A1A1A),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final String value;

  const _InfoChip({required this.label, required this.value});

  static const String _font = 'VarelaRound';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.04),
        borderRadius: BorderRadius.circular(14),
      ),
      constraints: const BoxConstraints(minWidth: 0, maxWidth: 260),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontFamily: _font,
              fontSize: 12.3,
              fontWeight: FontWeight.w900,
              color: Colors.black.withOpacity(0.65),
            ),
          ),
          Flexible(
            child: Text(
              value,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: _font,
                fontSize: 12.3,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1A1A1A),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
