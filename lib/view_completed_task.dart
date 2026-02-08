import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'task_model.dart';

/// Cat sitter read-only view for completed tasks.
///
/// Owner feedback/comment is persisted in `care_tasks.note` with a labeled
/// section appended by `owner_update_approval.php`:
///
///   Owner Comment:\n<text>
///
/// This avoids any database schema changes.
class ViewCompletedTaskPage extends StatelessWidget {
  final CareTask task;

  const ViewCompletedTaskPage({super.key, required this.task});

  static const String _baseEvidenceUrl =
      "http://172.20.10.2/pawsome_care/pawsome_php/";

  /// Supports BOTH formats:
  /// - progress["0"] == true (index key)
  /// - progress["Feed cat"] == true (task text key)
  bool _isTaskDone({
    required Map<String, bool> progress,
    required int index,
    required String taskText,
  }) {
    if (progress['$index'] == true) return true;
    if (progress[taskText] == true) return true;
    return false;
  }

  /// Split the owner note into 2 sections:
  /// - instructions (original note written during assignment)
  /// - ownerComment (written during approval/rejection)
  ///
  /// Comment is detected by the marker "Owner Comment:".
  Map<String, String> _splitOwnerNote(String? raw) {
    final note = (raw ?? '').trimRight();
    if (note.isEmpty) {
      return {'instructions': '', 'comment': ''};
    }

    const marker = '\n\nOwner Comment:';
    final idx = note.indexOf(marker);
    if (idx >= 0) {
      final instructions = note.substring(0, idx).trim();
      var comment = note.substring(idx + marker.length).trim();
      if (comment.startsWith('\n')) comment = comment.substring(1).trim();
      return {'instructions': instructions, 'comment': comment};
    }

    const marker2 = 'Owner Comment:';
    if (note.trimLeft().startsWith(marker2)) {
      final comment = note.trimLeft().substring(marker2.length).trim();
      return {'instructions': '', 'comment': comment};
    }

    return {'instructions': note.trim(), 'comment': ''};
  }

  Color _approvalColor(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  // Match Cat Owner Dashboard / ManageCareTask styling
  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  Widget _card({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.94),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 14,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    );
  }

  void _openEvidence(BuildContext context, int initialIndex) {
    if (task.evidence.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CompletedEvidenceViewerPage(
          images: task.evidence,
          initialIndex: initialIndex,
          baseUrl: _baseEvidenceUrl,
          taskId: task.id,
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
    final theme = themed;
    final split = _splitOwnerNote(task.ownerNote);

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
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              children: [
                Row(
                  children: [
                    InkWell(
                      onTap: () => Navigator.pop(context),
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
                          size: 20,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Completed Task',
                            style: TextStyle(
                              fontFamily: _font,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Review checklist, evidence, and owner feedback.',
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

                const SizedBox(height: 12),

              // HEADER
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            task.catName.isNotEmpty ? task.catName : 'Cat',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontFamily: _font,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _approvalColor(task.approvalStatus)
                                .withOpacity(0.10),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: _approvalColor(task.approvalStatus),
                            ),
                          ),
                          child: Text(
                            (task.approvalStatus ?? 'waiting').toUpperCase(),
                            style: TextStyle(
                              color: _approvalColor(task.approvalStatus),
                              fontFamily: _font,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.event, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${task.date} • ${task.time ?? '-'}',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.location_on, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            task.address,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

                  // CHECKLIST
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.checklist_rounded),
                        const SizedBox(width: 8),
                        Text(
                          'Checklist',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontFamily: _font,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Column(
                      children: List.generate(task.tasks.length, (index) {
                        final t = task.tasks[index];
                        final done = _isTaskDone(
                          progress: task.progress,
                          index: index,
                          taskText: t,
                        );

                        return Container(
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: done
                                ? Colors.green.withOpacity(0.08)
                                : Colors.black.withOpacity(0.04),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: done
                                  ? Colors.green.withOpacity(0.35)
                                  : Colors.black.withOpacity(0.12),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                done ? Icons.check_circle : Icons.radio_button_unchecked,
                                color: done ? Colors.green : Colors.black.withOpacity(0.55),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  t,
                                  style: theme.textTheme.bodyLarge,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // SITTER NOTE
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.sticky_note_2_outlined),
                        const SizedBox(width: 8),
                        Text(
                          'Sitter Note',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontFamily: _font,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      (task.sitterNote?.trim().isNotEmpty == true)
                          ? task.sitterNote!.trim()
                          : '-',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // OWNER INSTRUCTIONS + COMMENT
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.notes_outlined),
                        const SizedBox(width: 8),
                        Text(
                          'Owner Note & Feedback',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontFamily: _font,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Owner Instructions',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      split['instructions']!.isNotEmpty
                          ? split['instructions']!
                          : '-',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Owner Comment',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      split['comment']!.isNotEmpty ? split['comment']! : '-',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // EVIDENCE
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.photo_library_outlined),
                        const SizedBox(width: 8),
                        Text(
                          'Evidence Photos',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontFamily: _font,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (task.evidence.isEmpty)
                      const Text(
                        'No evidence uploaded.',
                        style: TextStyle(color: Colors.grey),
                      )
                    else
                      SizedBox(
                        height: 120,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: task.evidence.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 10),
                          itemBuilder: (context, i) {
                            final imgPath = task.evidence[i];
                            final fullUrl = '$_baseEvidenceUrl$imgPath';
                            final heroTag = 'completed_evidence_${task.id}_$i';

                            return InkWell(
                              onTap: () => _openEvidence(context, i),
                              borderRadius: BorderRadius.circular(12),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Hero(
                                  tag: heroTag,
                                  child: Container(
                                    width: 150,
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: Colors.grey.shade300,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Image.network(
                                      fullUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, _, __) {
                                        return const Center(
                                          child: Icon(Icons.broken_image),
                                        );
                                      },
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
          ),
        ),
      ),
    );
  }
}

class CompletedEvidenceViewerPage extends StatefulWidget {
  final List<String> images;
  final int initialIndex;
  final String baseUrl;
  final int taskId;

  const CompletedEvidenceViewerPage({
    super.key,
    required this.images,
    required this.initialIndex,
    required this.baseUrl,
    required this.taskId,
  });

  @override
  State<CompletedEvidenceViewerPage> createState() =>
      _CompletedEvidenceViewerPageState();
}

class _CompletedEvidenceViewerPageState
    extends State<CompletedEvidenceViewerPage> {
  late final PageController _controller;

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
        title: const Text('Evidence'),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.images.length,
        itemBuilder: (context, index) {
          final path = widget.images[index];
          final fullUrl = '${widget.baseUrl}$path';
          final heroTag = 'completed_evidence_${widget.taskId}_$index';

          final lower = path.toLowerCase();
          final isVideo = lower.endsWith('.mp4') ||
              lower.endsWith('.mov') ||
              lower.endsWith('.mkv') ||
              lower.endsWith('.webm') ||
              lower.endsWith('.avi');

          return Center(
            child: Hero(
              tag: heroTag,
              child: isVideo
                  ? _NetworkVideoViewer(url: fullUrl)
                  : InteractiveViewer(
                      minScale: 1.0,
                      maxScale: 4.0,
                      child: Image.network(
                        fullUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (context, _, __) {
                          return const Icon(
                            Icons.broken_image,
                            color: Colors.white,
                            size: 60,
                          );
                        },
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }
}

/// Simple in-app network video viewer (tap to play/pause)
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

  void _togglePlay() {
    if (!_controller.value.isInitialized) return;
    setState(() {
      if (_controller.value.isPlaying) {
        _controller.pause();
      } else {
        _controller.play();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_initError) {
      return const Center(
        child: Icon(Icons.broken_image, color: Colors.white, size: 60),
      );
    }

    if (!_controller.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    return GestureDetector(
      onTap: _togglePlay,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AspectRatio(
            aspectRatio: _controller.value.aspectRatio,
            child: VideoPlayer(_controller),
          ),
          if (!_controller.value.isPlaying)
            Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.35),
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(12),
              child: const Icon(
                Icons.play_arrow,
                color: Colors.white,
                size: 42,
              ),
            ),
        ],
      ),
    );
  }
}
