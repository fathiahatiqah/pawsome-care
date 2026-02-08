
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'api_service.dart';
import 'task_model.dart';

class ApproveTaskPage extends StatefulWidget {
  final CareTask task;

  const ApproveTaskPage({super.key, required this.task});

  @override
  State<ApproveTaskPage> createState() => _ApproveTaskPageState();
}

class _ApproveTaskPageState extends State<ApproveTaskPage> {
  final TextEditingController _commentCtrl = TextEditingController();
  bool _submitting = false;

  // UI theme (match app's pastel style)
  static const String _font = 'VarelaRound';
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg, style: const TextStyle(fontFamily: _font))),
    );
  }

  bool _isVideoPath(String p) {
    final s = p.toLowerCase();
    return s.endsWith('.mp4') ||
        s.endsWith('.mov') ||
        s.endsWith('.m4v') ||
        s.endsWith('.3gp') ||
        s.endsWith('.avi') ||
        s.endsWith('.mkv') ||
        s.endsWith('.webm');
  }

  String _resolveUrl(String path) {
    final p = path.trim();
    if (p.startsWith('http://') || p.startsWith('https://')) return p;
    return '${ApiService.baseUrl}$p';
  }

  Color _statusColor(String? status) {
    switch ((status ?? "").toLowerCase()) {
      case "approved":
        return Colors.green;
      case "rejected":
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  Widget _iconSquareButton({required IconData icon, required VoidCallback onTap}) {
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

  Widget _primaryButton({required String text, required VoidCallback? onTap}) {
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
                : LinearGradient(
                    colors: [_pastelPurple.withOpacity(0.95), _pastelYellow.withOpacity(0.95)],
                  ),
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

  Future<void> _submitDecision({required bool approve}) async {
    if (_submitting) return;

    setState(() => _submitting = true);
    try {
      final res = await ApiService.post("owner_update_approval.php", {
        "task_id": widget.task.id.toString(),
        "decision": approve ? "approved" : "rejected",
        "comment": _commentCtrl.text.trim(),
      });

      if (!mounted) return;

      if ((res["status"] ?? "").toString() == "success") {
        _snack(res["message"]?.toString() ?? (approve ? "Task approved." : "Task rejected."));
        Navigator.pop(context, true); // tell previous page to refresh
      } else {
        _snack(res["message"]?.toString() ?? "Failed to submit decision.");
      }
    } catch (e) {
      _snack("Connection error: $e");
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _openEvidenceViewer({required List<String> evidenceList, required int initialIndex}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _EvidenceViewerPage(
          evidenceList: evidenceList,
          initialIndex: initialIndex,
          resolveUrl: _resolveUrl,
          isVideoPath: _isVideoPath,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;

    final evidenceList = (task.evidence);
    final sitterNote = task.sitterNote;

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
                        "Approve Task",
                        style: const TextStyle(
                          fontFamily: _font,
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _statusColor(task.approvalStatus).withOpacity(0.10),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: _statusColor(task.approvalStatus).withOpacity(0.55)),
                      ),
                      child: Text(
                        (task.approvalStatus ?? "Waiting").toUpperCase(),
                        style: TextStyle(
                          fontFamily: _font,
                          color: _statusColor(task.approvalStatus),
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3,
                          fontSize: 12,
                        ),
                      ),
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
                        title: "Task details",
                        icon: Icons.assignment_rounded,
                        accent: _pastelPurple,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              task.catName.isNotEmpty ? task.catName : "Cat",
                              style: const TextStyle(
                                fontFamily: _font,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1A1A1A),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              (task.tasks.isNotEmpty ? task.tasks.join(" • ") : "Task"),
                              style: TextStyle(
                                fontFamily: _font,
                                fontWeight: FontWeight.w800,
                                color: Colors.black.withOpacity(0.70),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: task.progress.entries.map((e) {
                                final done = e.value == true;
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: done
                                        ? Colors.green.withOpacity(0.12)
                                        : Colors.orange.withOpacity(0.10),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: done
                                          ? Colors.green.withOpacity(0.35)
                                          : Colors.orange.withOpacity(0.35),
                                    ),
                                  ),
                                  child: Text(
                                    "${e.key}: ${done ? "Done" : "Pending"}",
                                    style: TextStyle(
                                      fontFamily: _font,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 12,
                                      color: done ? Colors.green : Colors.orange,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _dashboardCard(
                        title: "Evidence",
                        icon: Icons.photo_library_rounded,
                        accent: _pastelYellow,
                        child: evidenceList.isEmpty
                            ? Text(
                                "No evidence uploaded.",
                                style: TextStyle(
                                  fontFamily: _font,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.black.withOpacity(0.55),
                                ),
                              )
                            : Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: List.generate(evidenceList.length, (i) {
                                  final raw = evidenceList[i];
                                  final url = _resolveUrl(raw);
                                  final isVideo = _isVideoPath(raw);

                                  return InkWell(
                                    onTap: () => _openEvidenceViewer(
                                      evidenceList: evidenceList,
                                      initialIndex: i,
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(16),
                                      child: Stack(
                                        children: [
                                          Container(
                                            width: 104,
                                            height: 104,
                                            color: Colors.black.withOpacity(0.06),
                                            child: isVideo
                                                ? const Center(
                                                    child: Icon(
                                                      Icons.videocam_rounded,
                                                      size: 34,
                                                      color: Color(0xFF1A1A1A),
                                                    ),
                                                  )
                                                : Image.network(
                                                    url,
                                                    width: 104,
                                                    height: 104,
                                                    fit: BoxFit.cover,
                                                    errorBuilder: (context, _, __) => const Center(
                                                      child: Icon(Icons.broken_image, size: 30),
                                                    ),
                                                  ),
                                          ),
                                          if (isVideo)
                                            Positioned.fill(
                                              child: Container(
                                                color: Colors.black.withOpacity(0.10),
                                              ),
                                            ),
                                          if (isVideo)
                                            Positioned(
                                              right: 8,
                                              bottom: 8,
                                              child: Container(
                                                width: 30,
                                                height: 30,
                                                decoration: BoxDecoration(
                                                  color: Colors.white.withOpacity(0.92),
                                                  borderRadius: BorderRadius.circular(999),
                                                ),
                                                child: const Icon(Icons.play_arrow_rounded, size: 20),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                }),
                              ),
                      ),
                      const SizedBox(height: 14),
                      _dashboardCard(
                        title: "Cat sitter note",
                        icon: Icons.sticky_note_2_rounded,
                        accent: _pastelPurple,
                        child: Text(
                          (sitterNote ?? "").trim().isEmpty ? "No notes provided." : sitterNote!.trim(),
                          style: TextStyle(
                            fontFamily: _font,
                            fontWeight: FontWeight.w800,
                            color: Colors.black.withOpacity(0.70),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _dashboardCard(
                        title: "Owner comment (optional)",
                        icon: Icons.comment_rounded,
                        accent: _pastelYellow,
                        child: TextField(
                          controller: _commentCtrl,
                          maxLines: 3,
                          style: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w800),
                          decoration: InputDecoration(
                            hintText: "Write a comment (optional)...",
                            hintStyle: TextStyle(
                              fontFamily: _font,
                              fontWeight: FontWeight.w800,
                              color: Colors.black.withOpacity(0.35),
                            ),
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
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _primaryButton(
                              text: _submitting ? "Submitting..." : "Approve",
                              onTap: _submitting ? null : () => _submitDecision(approve: true),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: _submitting ? null : () => _submitDecision(approve: false),
                                borderRadius: BorderRadius.circular(18),
                                child: Ink(
                                  height: 54,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    color: Colors.white.withOpacity(0.94),
                                    border: Border.all(color: Colors.red.withOpacity(0.25)),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.08),
                                        blurRadius: 14,
                                        offset: const Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: Text(
                                      _submitting ? "Submitting..." : "Reject",
                                      style: const TextStyle(
                                        fontFamily: _font,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.red,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Center(
                        child: Text(
                          "Tap evidence to view (images & videos).",
                          style: TextStyle(
                            fontFamily: _font,
                            fontWeight: FontWeight.w800,
                            color: Colors.black.withOpacity(0.45),
                          ),
                        ),
                      ),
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

class _EvidenceViewerPage extends StatefulWidget {
  final List<String> evidenceList;
  final int initialIndex;
  final String Function(String path) resolveUrl;
  final bool Function(String path) isVideoPath;

  const _EvidenceViewerPage({
    required this.evidenceList,
    required this.initialIndex,
    required this.resolveUrl,
    required this.isVideoPath,
  });

  @override
  State<_EvidenceViewerPage> createState() => _EvidenceViewerPageState();
}

class _EvidenceViewerPageState extends State<_EvidenceViewerPage> {
  late final PageController _controller;

  static const String _font = 'VarelaRound';

  @override
  void initState() {
    super.initState();
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text("Evidence", style: TextStyle(fontFamily: _font, fontWeight: FontWeight.w900)),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.evidenceList.length,
        itemBuilder: (context, index) {
          final path = widget.evidenceList[index];
          final url = widget.resolveUrl(path);
          final isVideo = widget.isVideoPath(path);
          final heroTag = 'approve_evidence_$index';

          return Center(
            child: Hero(
              tag: heroTag,
              child: isVideo
                  ? _NetworkVideoViewer(url: url)
                  : InteractiveViewer(
                      minScale: 1.0,
                      maxScale: 4.0,
                      child: Image.network(
                        url,
                        fit: BoxFit.contain,
                        errorBuilder: (context, _, __) => const Icon(
                          Icons.broken_image,
                          color: Colors.white,
                          size: 60,
                        ),
                      ),
                    ),
            ),
          );
        },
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
  late final VideoPlayerController _controller;
  bool _initError = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _controller.initialize().then((_) {
      if (!mounted) return;
      setState(() {});
    }).catchError((_) {
      if (!mounted) return;
      setState(() => _initError = true);
    });
    _controller.setLooping(true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_initError) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          "Unable to load video.",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
      );
    }

    if (!_controller.value.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }

    return GestureDetector(
      onTap: () {
        setState(() {
          if (_controller.value.isPlaying) {
            _controller.pause();
          } else {
            _controller.play();
          }
        });
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          AspectRatio(
            aspectRatio: _controller.value.aspectRatio,
            child: VideoPlayer(_controller),
          ),
          if (!_controller.value.isPlaying)
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.35),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 40),
            ),
        ],
      ),
    );
  }
}
