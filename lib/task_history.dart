import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:video_player/video_player.dart';

class TaskHistory extends StatefulWidget {
  const TaskHistory({super.key}); // ownerId passed via Navigator arguments

  @override
  State<TaskHistory> createState() => _TaskHistoryState();
}

class _TaskHistoryState extends State<TaskHistory> {
  List<dynamic> _taskHistory = [];
  bool loading = true;

  final String baseUrl = "http://192.168.100.101/pawsome_care/pawsome_php/";

  // Theme (match add_veterinary_reminders.dart)
  static const String _font = 'VarelaRound';
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      fetchTaskHistory();
    });
  }

  Future<void> fetchTaskHistory() async {
    // ownerId passed from ManageCareTask via arguments
    final ownerId = ModalRoute.of(context)?.settings.arguments as int?;

    if (ownerId == null) {
      setState(() => loading = false);
      return;
    }

    try {
      final url = Uri.parse("${baseUrl}get_task_history.php?owner_id=$ownerId");
      final res = await http.get(url);
      final body = res.body.trim();

      if (body.isEmpty) {
        if (!mounted) return;
        setState(() {
          _taskHistory = [];
          loading = false;
        });
        return;
      }

      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic> && decoded["status"] == "success") {
        final data = decoded["data"];
        if (!mounted) return;
        setState(() {
          _taskHistory = (data is List) ? data : [];
        });
      }
    } catch (e) {
      debugPrint("History error: $e");
    }

    if (!mounted) return;
    setState(() => loading = false);
  }

  Color _getStatusColor(String status) {
    final s = status.toLowerCase();
    if (s == 'approved') return Colors.green;
    if (s == 'rejected') return Colors.red;
    return Colors.grey;
  }

  List<dynamic> _asList(dynamic v) {
    if (v is List) return v;
    if (v is String) {
      final t = v.trim();
      if (t.isEmpty) return [];
      try {
        final decoded = jsonDecode(t);
        if (decoded is List) return decoded;
      } catch (_) {
        // ignore
      }
    }
    return [];
  }

  bool _isVideoPath(String path) {
    final p = path.toLowerCase();
    return p.endsWith(".mp4") ||
        p.endsWith(".mov") ||
        p.endsWith(".mkv") ||
        p.endsWith(".avi") ||
        p.endsWith(".webm") ||
        p.endsWith(".3gp") ||
        p.endsWith(".m4v");
  }

  void _openVideo(String videoUrl) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _NetworkVideoViewer(url: videoUrl),
      ),
    );
  }

  void _openEvidence(String imageUrl) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.75),
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          child: Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  color: Colors.black,
                  child: InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 4,
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return const SizedBox(
                          height: 280,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      },
                      errorBuilder: (context, error, stack) {
                        return const SizedBox(
                          height: 220,
                          child: Center(
                            child: Text(
                              'Failed to load image',
                              style: TextStyle(color: Colors.white, fontFamily: _font),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: GestureDetector(
                  onTap: () => Navigator.pop(ctx),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withOpacity(0.22)),
                    ),
                    child: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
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
                              'Review completed tasks and approvals.',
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
                      const SizedBox(width: 8),
                      _iconSquareButton(
                        icon: Icons.refresh_rounded,
                        onTap: () {
                          setState(() => loading = true);
                          fetchTaskHistory();
                        },
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: loading
                      ? const Center(child: CircularProgressIndicator())
                      : RefreshIndicator(
                          onRefresh: fetchTaskHistory,
                          child: _taskHistory.isEmpty
                              ? ListView(
                                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
                                  children: [
                                    _dashboardCard(
                                      title: 'No history yet',
                                      icon: Icons.history_rounded,
                                      accent: _pastelPurple,
                                      child: Padding(
                                        padding: const EdgeInsets.only(top: 2),
                                        child: Text(
                                          'No task history available.',
                                          style: TextStyle(
                                            fontFamily: _font,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.black.withOpacity(0.6),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
                                  itemCount: _taskHistory.length,
                                  itemBuilder: (context, index) {
                                    final raw = _taskHistory[index];
                                    final t = (raw is Map<String, dynamic>) ? raw : <String, dynamic>{};

                                    final status = (t['approval_status'] ?? 'Completed').toString();
                                    final catName = (t['cat_name'] ?? '-').toString();
                                    final dateOnly = (t['task_date_only'] ?? '-').toString();
                                    final time = (t['task_time'] ?? '-').toString();

                                    final tasks = _asList(t['tasks']);
                                    final evidence = _asList(t['evidence']);

                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 14),
                                      child: _historyCard(
                                        catName: catName,
                                        status: status,
                                        dateOnly: dateOnly,
                                        time: time,
                                        tasks: tasks,
                                        evidence: evidence,
                                      ),
                                    );
                                  },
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

  Widget _historyCard({
    required String catName,
    required String status,
    required String dateOnly,
    required String time,
    required List<dynamic> tasks,
    required List<dynamic> evidence,
  }) {
    final statusColor = _getStatusColor(status);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      colors: [_pastelPurple, _pastelYellow.withOpacity(0.85)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: const Icon(Icons.pets_rounded, color: Color(0xFF1A1A1A)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    catName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: _font,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _statusPill(status, statusColor),
              ],
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Icon(Icons.calendar_month_rounded, size: 18, color: Colors.black.withOpacity(0.55)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    dateOnly,
                    style: TextStyle(
                      fontFamily: _font,
                      fontWeight: FontWeight.w800,
                      color: Colors.black.withOpacity(0.75),
                    ),
                  ),
                ),
                Icon(Icons.schedule_rounded, size: 18, color: Colors.black.withOpacity(0.55)),
                const SizedBox(width: 6),
                Text(
                  time,
                  style: TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w800,
                    color: Colors.black.withOpacity(0.75),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            _sectionTitle('Tasks'),
            const SizedBox(height: 8),

            if (tasks.isEmpty)
              Text(
                'No tasks listed.',
                style: TextStyle(
                  fontFamily: _font,
                  fontWeight: FontWeight.w800,
                  color: Colors.black.withOpacity(0.6),
                ),
              )
            else
              Column(
                children: tasks.map((task) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_circle_rounded, color: Colors.green, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            task.toString(),
                            style: const TextStyle(
                              fontFamily: _font,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),

            const SizedBox(height: 12),
            _sectionTitle('Evidence'),
            const SizedBox(height: 10),

            if (evidence.isEmpty)
              Text(
                'No evidence uploaded.',
                style: TextStyle(
                  fontFamily: _font,
                  fontWeight: FontWeight.w800,
                  color: Colors.black.withOpacity(0.6),
                ),
              )
            else
              SizedBox(
                height: 110,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: evidence.length,
                  itemBuilder: (context, i) {
                    final path = evidence[i].toString().trim();
                    final fullUrl = path.startsWith('http')
                        ? path
                        : '$baseUrl$path';

                    final isVideo = _isVideoPath(path);

                    return GestureDetector(
                      onTap: () => isVideo ? _openVideo(fullUrl) : _openEvidence(fullUrl),
                      child: Container(
                        width: 110,
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.black.withOpacity(0.12)),
                          color: Colors.white,
                          image: isVideo
                              ? null
                              : DecorationImage(
                                  image: NetworkImage(fullUrl),
                                  fit: BoxFit.cover,
                                ),
                        ),
                        child: isVideo
                            ? Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  gradient: LinearGradient(
                                    colors: [
                                      _pastelPurple.withOpacity(0.65),
                                      _pastelYellow.withOpacity(0.55),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                ),
                                child: Center(
                                  child: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.35),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Icon(
                                      Icons.play_arrow_rounded,
                                      size: 30,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              )
                            : null,
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: _font,
        fontSize: 14,
        fontWeight: FontWeight.w900,
        color: Colors.black.withOpacity(0.78),
      ),
    );
  }

  Widget _statusPill(String status, Color c) {
    final bg = c.withOpacity(0.12);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.withOpacity(0.55)),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontFamily: _font,
          fontSize: 12.5,
          fontWeight: FontWeight.w900,
          color: c,
        ),
      ),
    );
  }

  Widget _iconSquareButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.85),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black.withOpacity(0.07)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 16,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Icon(icon, color: const Color(0xFF1A1A1A), size: 20),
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
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: accent.withOpacity(0.7),
                ),
                child: Icon(icon, color: const Color(0xFF1A1A1A)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: _font,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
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
}


class _NetworkVideoViewer extends StatefulWidget {
  final String url;

  const _NetworkVideoViewer({required this.url});

  @override
  State<_NetworkVideoViewer> createState() => _NetworkVideoViewerState();
}

class _NetworkVideoViewerState extends State<_NetworkVideoViewer> {
  VideoPlayerController? _controller;
  bool _initializing = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
      await controller.initialize();
      controller.setLooping(true);
      setState(() {
        _controller = controller;
        _initializing = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _initializing = false;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text(
          'Video Evidence',
          style: TextStyle(fontFamily: _TaskHistoryState._font, fontWeight: FontWeight.w900),
        ),
      ),
      body: Center(
        child: _initializing
            ? const CircularProgressIndicator()
            : (_error != null || ctrl == null)
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Unable to load video\n\n${_error ?? ""}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontFamily: _TaskHistoryState._font,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  )
                : GestureDetector(
                    onTap: () {
                      setState(() {
                        if (ctrl.value.isPlaying) {
                          ctrl.pause();
                        } else {
                          ctrl.play();
                        }
                      });
                    },
                    child: AspectRatio(
                      aspectRatio: ctrl.value.aspectRatio == 0 ? 16 / 9 : ctrl.value.aspectRatio,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          VideoPlayer(ctrl),
                          if (!ctrl.value.isPlaying)
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.35),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 44),
                            ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: VideoProgressIndicator(
                              ctrl,
                              allowScrubbing: true,
                              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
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
