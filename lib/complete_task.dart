import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:video_player/video_player.dart';

class CompleteTaskPage extends StatefulWidget {
  /// NOTE: This signature must remain the same because task_progress.dart
  /// navigates using `CompleteTaskPage(task: task.toJson())`.
  final Map<String, dynamic> task;

  const CompleteTaskPage({super.key, required this.task});

  @override
  State<CompleteTaskPage> createState() => _CompleteTaskPageState();
}

class _CompleteTaskPageState extends State<CompleteTaskPage> {
  // Match dashboard styling
  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  final String baseUrl = 'http://192.168.100.101/pawsome_care/pawsome_php/';

  late Map<String, dynamic> taskData;
  Map<String, bool> progress = {};
  final List<_EvidenceItem> evidenceMedia = [];
  final TextEditingController noteCtrl = TextEditingController();

  Timer? _debounce;
  bool _saving = false;
  bool _firstChangeMade = false;
  bool _refreshingTask = false;

  @override
  void initState() {
    super.initState();

    taskData = Map<String, dynamic>.from(widget.task);

    if (taskData['progress'] is Map) {
      progress = Map<String, bool>.from(taskData['progress']);
    } else {
      progress = {};
    }

    final tasks = (taskData['tasks'] is List ? taskData['tasks'] : const <dynamic>[])
        .map((e) => e.toString())
        .toList();
    for (final t in tasks) {
      progress.putIfAbsent(t, () => false);
    }

    noteCtrl.text = (taskData['sitter_note'] ?? '').toString();
    noteCtrl.addListener(_scheduleAutoSave);

    // Refresh latest task details (owner comment / approval status)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshTaskDetails();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    noteCtrl.dispose();
    super.dispose();
  }

  // -------------------------
  // Server refresh (for owner comment)
  // -------------------------
  Future<void> _refreshTaskDetails() async {
    if (_refreshingTask) return;

    final id = taskData['id']?.toString();
    if (id == null || id.isEmpty) return;

    setState(() => _refreshingTask = true);

    try {
      final url = Uri.parse('${baseUrl}get_task_details.php?task_id=$id');
      final res = await http.get(url);
      if (res.body.isEmpty || !res.body.trimLeft().startsWith('{')) return;

      final decoded = jsonDecode(res.body);
      if (decoded is! Map) return;

      if (decoded['status'] == 'success' && decoded['data'] is Map) {
        final serverTask = Map<String, dynamic>.from(decoded['data']);
        setState(() {
          taskData['note'] = serverTask['note'];
          taskData['approval_status'] = serverTask['approval_status'];
          taskData['status'] = serverTask['status'];

          if (serverTask['tasks'] is List) {
            taskData['tasks'] = serverTask['tasks'];
            final newTasks = (taskData['tasks'] as List)
                .map((e) => e.toString())
                .toList();
            for (final t in newTasks) {
              progress.putIfAbsent(t, () => false);
            }
          }

          if (serverTask['progress'] is Map) {
            final map = Map<String, dynamic>.from(serverTask['progress']);
            for (final entry in map.entries) {
              progress[entry.key.toString()] = entry.value == true;
            }
          }
        });
      }
    } catch (e) {
      debugPrint('Refresh task details error: $e');
    } finally {
      if (mounted) setState(() => _refreshingTask = false);
    }
  }

  // -------------------------
  // Owner comment parsing
  // -------------------------
  String _approvalStatus() {
    final v = taskData['approval_status'] ?? '';
    return v.toString().trim().toLowerCase();
  }

  String _ownerNoteRaw() => (taskData['note'] ?? '').toString();

  String _extractOwnerComment(String rawNote) {
    final note = rawNote.trimRight();
    if (note.isEmpty) return '';
    final idx = note.indexOf('Owner Comment:');
    if (idx < 0) return '';
    var comment = note.substring(idx + 'Owner Comment:'.length);
    comment = comment.replaceFirst(RegExp(r'^\s+'), '');
    return comment.trim();
  }

  // -------------------------
  // Auto-save progress / note
  // -------------------------
  void _scheduleAutoSave() {
    if (!_firstChangeMade) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), _autoSaveProgress);
  }

  Future<void> _autoSaveProgress() async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      final url = Uri.parse('${baseUrl}sitter_update_task.php');
      final res = await http.post(
        url,
        body: {
          'task_id': taskData['id'].toString(),
          'progress': jsonEncode(progress),
          'note': noteCtrl.text,
          'status': 'in_progress',
        },
      );

      if (res.body.isNotEmpty && res.body.trimLeft().startsWith('{')) {
        final data = jsonDecode(res.body);
        if (data['status'] != 'success') {
          debugPrint('Auto-save failed: ${data['message']}');
        }
      } else {
        debugPrint('Auto-save got non-JSON response: ${res.body}');
      }
    } catch (e) {
      debugPrint('Auto-save error: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // -------------------------
  // Evidence picking / completion
  // -------------------------
  Future<void> pickImages() async {
  final picker = ImagePicker();
  final picked = await picker.pickMultiImage();

  if (picked.isNotEmpty) {
    setState(() {
      evidenceMedia.addAll(
        picked.map((x) => _EvidenceItem(file: File(x.path), isVideo: false)),
      );
    });
  }
}

Future<void> pickVideo() async {
  final picker = ImagePicker();
  final picked = await picker.pickVideo(source: ImageSource.gallery);

  if (picked != null) {
    setState(() {
      evidenceMedia.add(_EvidenceItem(file: File(picked.path), isVideo: true));
    });
  }
}

void _openEvidence(_EvidenceItem item) {
  if (!item.isVideo) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _ImagePreviewPage(file: item.file),
      ),
    );
    return;
  }

  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => _VideoPreviewPage(file: item.file),
    ),
  );
}

Future<void> _showAddEvidenceSheet() async {
  showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Add evidence',
                style: TextStyle(
                  fontFamily: _font,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text(
                  'Choose photos',
                  style: TextStyle(fontFamily: _font, fontWeight: FontWeight.w900),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  await pickImages();
                },
              ),
              ListTile(
                leading: const Icon(Icons.video_library_outlined),
                title: const Text(
                  'Choose a video',
                  style: TextStyle(fontFamily: _font, fontWeight: FontWeight.w900),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  await pickVideo();
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

  bool _isAllDone() => progress.values.every((v) => v == true);
  bool _hasEvidence() => evidenceMedia.isNotEmpty;
  bool _canComplete() => _isAllDone() && _hasEvidence();

  Future<void> saveTaskCompletion() async {
    if (!_hasEvidence()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please upload at least 1 photo/video evidence.')),
      );
      return;
    }

    final Uri url = Uri.parse('${baseUrl}sitter_update_task.php');
    final request = http.MultipartRequest('POST', url);

    request.fields['task_id'] = taskData['id'].toString();
    request.fields['progress'] = jsonEncode(progress);
    request.fields['note'] = noteCtrl.text;
    request.fields['status'] = 'completed';

    for (int i = 0; i < evidenceMedia.length; i++) {
      request.files.add(
        await http.MultipartFile.fromPath('evidence[]', evidenceMedia[i].file.path),
      );
    }

    final response = await request.send();
    final responseString = await response.stream.bytesToString();

    if (responseString.isEmpty || !responseString.trimLeft().startsWith('{')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Server error: invalid response.')),
      );
      return;
    }

    final data = jsonDecode(responseString);
    if (data['status'] == 'success') {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(data['message'] ?? 'Failed')),
      );
    }
  }

  // -------------------------
  // UI helpers (dashboard-style)
  // -------------------------
  Widget _iconSquareButton({
    required IconData icon,
    required VoidCallback onTap,
    String? tooltip,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Tooltip(
        message: tooltip ?? '',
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
      ),
    );
  }

  Widget _glassCard({required Widget child, Color? borderColor}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.94),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: (borderColor ?? Colors.black).withOpacity(borderColor == null ? 0.07 : 0.30),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 14,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _gradientButton({
    required String text,
    required VoidCallback? onTap,
    IconData? icon,
  }) {
    final enabled = onTap != null;

    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            gradient: enabled
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_pastelPurple, _pastelYellow],
                  )
                : null,
            color: enabled ? null : Colors.grey.withOpacity(0.25),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.10),
                blurRadius: 14,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: const Color(0xFF1A1A1A)),
                const SizedBox(width: 10),
              ],
              Flexible(
                child: Text(
                  text,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: _font,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
              ),
            ],
          ),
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

    final tasks = (taskData['tasks'] is List ? taskData['tasks'] : const <dynamic>[])
        .map((e) => e.toString())
        .toList();

    final isRejected = _approvalStatus() == 'rejected';
    final ownerComment = _extractOwnerComment(_ownerNoteRaw());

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
                    _iconSquareButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      onTap: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Complete Task',
                        style: TextStyle(
                          fontFamily: _font,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _iconSquareButton(
                      icon: Icons.refresh_rounded,
                      tooltip: 'Refresh',
                      onTap: _refreshingTask ? () {} : _refreshTaskDetails,
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                if (isRejected)
                  _glassCard(
                    borderColor: Colors.red,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.error_outline, color: Colors.red),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Task Needs Changes',
                                style: TextStyle(
                                  fontFamily: _font,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.red.shade700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          ownerComment.isNotEmpty
                              ? ownerComment
                              : 'Owner rejected the task. No comment provided.',
                          style: const TextStyle(
                            fontFamily: _font,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A1A1A),
                            height: 1.35,
                          ),
                        ),
                        if (_refreshingTask) ...[
                          const SizedBox(height: 10),
                          Text(
                            'Refreshing latest feedback...',
                            style: TextStyle(
                              fontFamily: _font,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.black.withOpacity(0.55),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                if (isRejected) const SizedBox(height: 14),

                // Header card
                _glassCard(
                  child: Row(
                    children: [
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(
                            color: Colors.black.withOpacity(0.08),
                          ),
                        ),
                        child: const ClipOval(
                          child: Icon(Icons.pets_rounded, size: 44, color: _brand),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (taskData['cat_name'] ?? 'Cat').toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: _font,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1A1A1A),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.location_on,
                                    size: 18, color: Colors.black.withOpacity(0.55)),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    (taskData['address'] ?? '-').toString(),
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: _font,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.black.withOpacity(0.65),
                                      height: 1.25,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (_saving)
                              Row(
                                children: [
                                  SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.black.withOpacity(0.45),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Saving...',
                                    style: TextStyle(
                                      fontFamily: _font,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.black.withOpacity(0.55),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Checklist
                _glassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.checklist_rounded),
                          SizedBox(width: 8),
                          Text(
                            'Tasks',
                            style: TextStyle(
                              fontFamily: _font,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ...tasks.map((t) {
                        final checked = progress[t] ?? false;
                        return Container(
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.90),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.black.withOpacity(0.07),
                            ),
                          ),
                          child: CheckboxListTile(
                            dense: false,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                            controlAffinity: ListTileControlAffinity.leading,
                            activeColor: _brand,
                            title: Text(
                              t,
                              style: const TextStyle(
                                fontFamily: _font,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1A1A1A),
                              ),
                            ),
                            value: checked,
                            onChanged: (val) {
                              setState(() {
                                progress[t] = val ?? false;
                                _firstChangeMade = true;
                              });
                              _scheduleAutoSave();
                            },
                          ),
                        );
                      }),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Sitter note
                _glassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.sticky_note_2_outlined),
                          SizedBox(width: 8),
                          Text(
                            'Sitter Note',
                            style: TextStyle(
                              fontFamily: _font,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: noteCtrl,
                        maxLines: 4,
                        onTap: () {
                          _firstChangeMade = true;
                        },
                        style: const TextStyle(
                          fontFamily: _font,
                          fontWeight: FontWeight.w800,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Write your note here...',
                          hintStyle: TextStyle(
                            fontFamily: _font,
                            fontWeight: FontWeight.w800,
                            color: Colors.black.withOpacity(0.45),
                          ),
                          filled: true,
                          fillColor: Colors.white.withOpacity(0.92),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: Colors.black.withOpacity(0.10),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: Colors.black.withOpacity(0.10),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(color: _brand, width: 1.4),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Evidence
_glassCard(
  borderColor: _hasEvidence() ? null : Colors.red,
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: const [
          Icon(Icons.perm_media_outlined),
          SizedBox(width: 8),
          Text(
            'Evidence (Photo / Video)',
            style: TextStyle(
              fontFamily: _font,
              fontSize: 15.5,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1A1A1A),
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      Text(
        _hasEvidence()
            ? '${evidenceMedia.length} file(s) selected'
            : 'At least 1 photo/video is required to complete the task.',
        style: TextStyle(
          fontFamily: _font,
          fontSize: 12.8,
          fontWeight: FontWeight.w900,
          color: _hasEvidence()
              ? Colors.black.withOpacity(0.55)
              : Colors.red.shade700,
        ),
      ),
      const SizedBox(height: 12),
      SizedBox(
        height: 112,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            InkWell(
              onTap: _showAddEvidenceSheet,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                width: 110,
                height: 110,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.92),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.black.withOpacity(0.10),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.add, size: 30, color: _brand),
                    const SizedBox(height: 8),
                    Text(
                      'Add',
                      style: TextStyle(
                        fontFamily: _font,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.black.withOpacity(0.75),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ...evidenceMedia.map((item) {
              return InkWell(
                onTap: () => _openEvidence(item),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: 110,
                  height: 110,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.black.withOpacity(0.10)),
                    color: Colors.white,
                    image: item.isVideo
                        ? null
                        : DecorationImage(
                            image: FileImage(item.file),
                            fit: BoxFit.cover,
                          ),
                  ),
                  child: item.isVideo
                      ? Stack(
                          children: [
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.black.withOpacity(0.15),
                                      Colors.black.withOpacity(0.55),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const Center(
                              child: Icon(
                                Icons.play_circle_fill_rounded,
                                size: 46,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        )
                      : null,
                ),
              );
            }),
          ],
        ),
      ),
    ],
  ),
),

const SizedBox(height: 18),


                Center(
                  child: _gradientButton(
                    text: 'Complete Task',
                    icon: Icons.check_circle_rounded,
                    onTap: _canComplete() ? saveTaskCompletion : null,
                  ),
                ),

                const SizedBox(height: 10),

                if (!_isAllDone())
                  Center(
                    child: Text(
                      'Finish all checkboxes to complete.',
                      style: TextStyle(
                        fontFamily: _font,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.black.withOpacity(0.55),
                      ),
                    ),
                  )
                else if (!_hasEvidence())
                  Center(
                    child: Text(
                      'Upload at least 1 photo/video evidence to complete.',
                      style: TextStyle(
                        fontFamily: _font,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.black.withOpacity(0.55),
                      ),
                    ),
                  ),

                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


class _EvidenceItem {
  final File file;
  final bool isVideo;

  const _EvidenceItem({required this.file, required this.isVideo});
}

class _ImagePreviewPage extends StatelessWidget {
  static const String _font = 'VarelaRound';
  final File file;

  const _ImagePreviewPage({required this.file});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Evidence',
          style: TextStyle(fontFamily: _font, fontWeight: FontWeight.w900),
        ),
      ),
      body: Center(
        child: InteractiveViewer(child: Image.file(file)),
      ),
    );
  }
}

class _VideoPreviewPage extends StatefulWidget {
  final File file;
  const _VideoPreviewPage({required this.file});

  @override
  State<_VideoPreviewPage> createState() => _VideoPreviewPageState();
}

class _VideoPreviewPageState extends State<_VideoPreviewPage> {
  static const String _font = 'VarelaRound';
  VideoPlayerController? _controller;
  Future<void>? _initFuture;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.file(widget.file);
    _controller!.setLooping(true);
    _initFuture = _controller!.initialize().then((_) {
      if (!mounted) return;
      setState(() {});
      _controller!.play();
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Video Evidence',
          style: TextStyle(fontFamily: _font, fontWeight: FontWeight.w900),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: c == null
              ? const CircularProgressIndicator()
              : FutureBuilder<void>(
                  future: _initFuture,
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const CircularProgressIndicator();
                    }
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AspectRatio(
                          aspectRatio: c.value.aspectRatio == 0 ? 16 / 9 : c.value.aspectRatio,
                          child: VideoPlayer(c),
                        ),
                        const SizedBox(height: 12),
                        IconButton(
                          iconSize: 56,
                          onPressed: () {
                            setState(() {
                              if (c.value.isPlaying) {
                                c.pause();
                              } else {
                                c.play();
                              }
                            });
                          },
                          icon: Icon(
                            c.value.isPlaying
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_fill_rounded,
                          ),
                        ),
                      ],
                    );
                  },
                ),
        ),
      ),
    );
  }
}
