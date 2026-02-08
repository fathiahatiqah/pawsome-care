import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'api_service.dart';

class CatSitterProfilePage extends StatefulWidget {
  // cat_sitters.id used internally in sitter side
  final int sitterId;

  /// When true, this page is used as a mandatory profile completion step
  /// (e.g. right after registration or before first login).
  final bool requireCompletion;

  const CatSitterProfilePage({
    super.key,
    required this.sitterId,
    this.requireCompletion = false,
  });

  @override
  State<CatSitterProfilePage> createState() => _CatSitterProfilePageState();
}

class _CatSitterProfilePageState extends State<CatSitterProfilePage> {
  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  final _formKey = GlobalKey<FormState>();

  bool _loading = true;
  bool _saving = false;
  bool _editing = false;

  String? _error;
  Map<String, dynamic>? _profile;

  final TextEditingController _usernameCtrl = TextEditingController();
  final TextEditingController _fullNameCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _icCtrl = TextEditingController();
  final TextEditingController _expCtrl = TextEditingController();

  File? _newProfileImage;
  File? _newCertFile;
  File? _newIcFrontImage;
  File? _newIcBackImage;

  @override
  void initState() {
    super.initState();
    if (widget.requireCompletion) {
      _editing = true;
    }
    _load();
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _fullNameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _icCtrl.dispose();
    _expCtrl.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    _snack("Copied to clipboard.");
  }

  String _val(String key, {String fallback = ""}) {
    final v = _profile?[key];
    final s = (v ?? "").toString().trim();
    return s.isEmpty ? fallback : s;
  }

  void _applyProfileToControllers() {
    _usernameCtrl.text = _val("username");
    _fullNameCtrl.text = _val("full_name");
    _phoneCtrl.text = _val("phone");
    _emailCtrl.text = _val("email");
    _icCtrl.text = _val("ic_number");
    _expCtrl.text = _val("experience");
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final res = await ApiService.getJson(
        "get_sitter_profile_details.php?sitter_id=${widget.sitterId}",
      );

      if (res is Map && res["status"] == "success" && res["data"] is Map) {
        _profile = Map<String, dynamic>.from(res["data"]);
        _applyProfileToControllers();

        // clear staged files on refresh
        _newProfileImage = null;
        _newCertFile = null;
        _newIcFrontImage = null;
        _newIcBackImage = null;

        setState(() => _loading = false);
        return;
      }

      setState(() {
        _error = (res is Map ? res["message"] : null)?.toString() ??
            "Failed to load profile.";
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = "Error: $e";
        _loading = false;
      });
    }
  }

  void _startEdit() {
    setState(() {
      _editing = true;
      _newProfileImage = null;
      _newCertFile = null;
      _newIcFrontImage = null;
      _newIcBackImage = null;
    });
  }

  void _cancelEdit() {
    _applyProfileToControllers();
    setState(() {
      _editing = false;
      _newProfileImage = null;
      _newCertFile = null;
      _newIcFrontImage = null;
      _newIcBackImage = null;
    });
  }

  Future<void> _pickIcFrontImage() async {
    final picker = ImagePicker();
    final picked =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null) return;
    setState(() => _newIcFrontImage = File(picked.path));
  }

  Future<void> _pickIcBackImage() async {
    final picker = ImagePicker();
    final picked =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null) return;
    setState(() => _newIcBackImage = File(picked.path));
  }

  String _icFrontPath() => _val('ic_front_image');
  String _icBackPath() => _val('ic_back_image');

  bool _hasIcFront() => _icFrontPath().trim().isNotEmpty;
  bool _hasIcBack() => _icBackPath().trim().isNotEmpty;

  Future<void> _pickProfileImage() async {
    final picker = ImagePicker();
    final picked =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null) return;

    setState(() {
      _newProfileImage = File(picked.path);
    });
  }

  Future<void> _pickCertificationFile() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    if (result == null || result.files.isEmpty) return;

    final path = result.files.single.path;
    if (path == null) return;

    setState(() {
      _newCertFile = File(path);
    });
  }

  InputDecoration _dec(String hint, {IconData? icon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        fontFamily: _font,
        color: Colors.black.withOpacity(0.45),
        fontWeight: FontWeight.w700,
      ),
      prefixIcon: icon == null
          ? null
          : Icon(
              icon,
              color: Colors.black.withOpacity(0.55),
            ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      filled: true,
      fillColor: Colors.white.withOpacity(0.92),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: _brand.withOpacity(0.55), width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.red.withOpacity(0.6)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.red.withOpacity(0.75), width: 1.4),
      ),
    );
  }

  BoxDecoration _glassCard() {
    return BoxDecoration(
      color: Colors.white.withOpacity(0.92),
      borderRadius: BorderRadius.circular(22),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.06),
          blurRadius: 16,
          offset: const Offset(0, 10),
        ),
      ],
      border: Border.all(color: Colors.black.withOpacity(0.06)),
    );
  }

  Widget _iconBtn({
    required IconData icon,
    required VoidCallback? onTap,
    String? tooltip,
  }) {
    return Tooltip(
      message: tooltip ?? '',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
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
              ),
            ],
          ),
          child: Icon(icon, color: const Color(0xFF1A1A1A)),
        ),
      ),
    );
  }

  Widget _topBar() {
    final actions = <Widget>[];

    if (!_loading && _error == null) {
      if (_editing) {
        if (!widget.requireCompletion) {
          actions.add(
            _iconBtn(
              icon: Icons.close_rounded,
              tooltip: 'Cancel',
              onTap: _saving ? null : _cancelEdit,
            ),
          );
        }
      } else {
        actions.addAll([
          _iconBtn(
            icon: Icons.edit_rounded,
            tooltip: 'Edit',
            onTap: _startEdit,
          ),
          const SizedBox(width: 10),
          _iconBtn(
            icon: Icons.refresh_rounded,
            tooltip: 'Refresh',
            onTap: _load,
          ),
        ]);
      }
    }

    return Row(
      children: [
        _iconBtn(
          icon: Icons.arrow_back_rounded,
          tooltip: 'Back',
          onTap: () {
            if (widget.requireCompletion && _error == null) {
              _snack('Please complete your profile first.');
              return;
            }
            Navigator.pop(context);
          },
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'My Profile',
                style: TextStyle(
                  fontFamily: _font,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Cat Sitter',
                style: TextStyle(
                  fontFamily: _font,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
        ...actions,
      ],
    );
  }

  ImageProvider? _profileImageProvider() {
    if (_newProfileImage != null) {
      return FileImage(_newProfileImage!);
    }

    final path = _val("profile_picture");
    if (path.isEmpty) return null;

    final url = "${ApiService.baseUrl}$path";
    return NetworkImage(url);
  }

  ImageProvider? _icImageProvider(File? staged, String storedPath) {
    if (staged != null) return FileImage(staged);
    final p = storedPath.trim();
    if (p.isEmpty) return null;
    return NetworkImage("${ApiService.baseUrl}$p");
  }

  Widget _icCardPreviewTile({
    required String label,
    required File? staged,
    required String storedPath,
    VoidCallback? onPick,
    required bool requiredForCompletion,
  }) {
    final provider = _icImageProvider(staged, storedPath);
    final hasAny = provider != null;

    final statusText = staged != null
        ? 'Selected: ${staged.path.split('/').last}'
        : (storedPath.trim().isNotEmpty
            ? 'Uploaded'
            : (requiredForCompletion ? 'Required' : 'Not uploaded'));

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 8),
          )
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
              ),
              if (requiredForCompletion)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: (_brand).withOpacity(0.10),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: _brand.withOpacity(0.25)),
                  ),
                  child: const Text(
                    'Required',
                    style: TextStyle(
                      fontFamily: _font,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: _brand,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 120,
              width: double.infinity,
              color: Colors.black.withOpacity(0.05),
              child: hasAny
                  ? Image(
                      image: provider!,
                      fit: BoxFit.cover,
                    )
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.credit_card,
                            size: 32,
                            color: Colors.black.withOpacity(0.35),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'No image',
                            style: TextStyle(
                              fontFamily: _font,
                              fontWeight: FontWeight.w800,
                              color: Colors.black.withOpacity(0.45),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            statusText,
            style: TextStyle(
              fontFamily: _font,
              color: Colors.black.withOpacity(0.55),
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
            ),
          ),
          if (onPick != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onPick,
                icon: const Icon(Icons.image_rounded),
                label: const Text(
                  'Choose image',
                  style: TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF1A1A1A),
                  side: BorderSide(color: Colors.black.withOpacity(0.12)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _saveProfile() async {
    if (!_editing) return;
    if (!_formKey.currentState!.validate()) return;

    // Mandatory completion gate: require IC images (front & back)
    if (widget.requireCompletion) {
      final missingFront = !_hasIcFront() && _newIcFrontImage == null;
      final missingBack = !_hasIcBack() && _newIcBackImage == null;
      if (missingFront || missingBack) {
        _snack(
          missingFront && missingBack
              ? 'Please upload IC card images (front & back).'
              : (missingFront
                  ? 'Please upload IC card FRONT image.'
                  : 'Please upload IC card BACK image.'),
        );
        return;
      }
    }

    setState(() => _saving = true);

    try {
      final url = Uri.parse("${ApiService.baseUrl}update_sitter_profile.php");
      final req = http.MultipartRequest("POST", url);

      req.fields["sitter_id"] = widget.sitterId.toString();
      req.fields["username"] = _usernameCtrl.text.trim();
      req.fields["full_name"] = _fullNameCtrl.text.trim();
      req.fields["phone"] = _phoneCtrl.text.trim();
      req.fields["email"] = _emailCtrl.text.trim();
      req.fields["ic_number"] = _icCtrl.text.trim();
      req.fields["experience"] = _expCtrl.text.trim();

      if (_newCertFile != null) {
        req.files.add(
          await http.MultipartFile.fromPath(
            "certification_file",
            _newCertFile!.path,
          ),
        );
      }

      if (_newIcFrontImage != null) {
        req.files.add(
          await http.MultipartFile.fromPath(
            "ic_front_image",
            _newIcFrontImage!.path,
          ),
        );
      }

      if (_newIcBackImage != null) {
        req.files.add(
          await http.MultipartFile.fromPath(
            "ic_back_image",
            _newIcBackImage!.path,
          ),
        );
      }

      if (_newProfileImage != null) {
        req.files.add(
          await http.MultipartFile.fromPath(
            "profile_picture",
            _newProfileImage!.path,
          ),
        );
      }

      final resp = await req.send();
      final body = await resp.stream.bytesToString();

      if (body.isEmpty || !body.trimLeft().startsWith("{")) {
        _snack("Server error: invalid response.");
        setState(() => _saving = false);
        return;
      }

      final data = jsonDecode(body);

      if (data is Map && data["status"] == "success") {
        _snack("Profile updated successfully.");

        // If this page is used as a mandatory completion step, return to the
        // previous screen after a successful save.
        if (widget.requireCompletion) {
          if (!mounted) return;
          Navigator.pop(context, true);
          return;
        }

        setState(() => _editing = false);
        await _load();
      } else {
        _snack(
          (data is Map ? data["message"] : null)?.toString() ?? "Update failed.",
        );
      }
    } catch (e) {
      _snack("Error: $e");
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _headerCard() {
    final userId = _val("user_id", fallback: "-");
    final fullName = _val("full_name", fallback: "-");
    final username = _val("username", fallback: "-");

    final provider = _profileImageProvider();

    return Container(
      decoration: _glassCard(),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Stack(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [_pastelPurple, _pastelYellow],
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 42,
                    backgroundColor: Colors.white,
                    backgroundImage: provider,
                    child: provider == null
                        ? const Icon(
                            Icons.person,
                            size: 40,
                            color: Colors.black54,
                          )
                        : null,
                  ),
                ),
                if (_editing)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: InkWell(
                      onTap: _pickProfileImage,
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_pastelPurple, _pastelYellow],
                          ),
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.12),
                              blurRadius: 12,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.camera_alt_rounded,
                          size: 16,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fullName == "-" ? username : fullName,
                    style: const TextStyle(
                      fontFamily: _font,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1A1A1A),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "@$username",
                    style: TextStyle(
                      fontFamily: _font,
                      color: Colors.black.withOpacity(0.55),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            InkWell(
              onTap: userId == "-" ? null : () => _copy(userId),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.black.withOpacity(0.1)),
                ),
                child: Text(
                  "User ID: $userId",
                  style: const TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: _font,
          fontSize: 16,
          fontWeight: FontWeight.w900,
          color: Color(0xFF1A1A1A),
        ),
      ),
    );
  }

  Widget _viewTile(
    IconData icon,
    String label,
    String value, {
    bool copyable = false,
  }) {
    return InkWell(
      onTap: (copyable && value.trim().isNotEmpty && value != "-")
          ? () => _copy(value)
          : null,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.92),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 14,
              offset: const Offset(0, 10),
            ),
          ],
          border: Border.all(color: Colors.black.withOpacity(0.06)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_pastelPurple, _pastelYellow],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: const Color(0xFF1A1A1A)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: _font,
                      fontSize: 12.5,
                      color: Colors.black.withOpacity(0.55),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontFamily: _font,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                ],
              ),
            ),
            if (copyable && value.trim().isNotEmpty && value != "-")
              const Icon(Icons.copy, size: 18, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _viewInfo() {
    final userId = _val("user_id", fallback: "-");
    final cert = _val("certification_file", fallback: "");
    final icFront = _icFrontPath();
    final icBack = _icBackPath();

    return Column(
      children: [
        _viewTile(Icons.badge_outlined, "User ID (for cat owner)", userId,
            copyable: true),
        const SizedBox(height: 10),
        _viewTile(Icons.person_outline, "Full Name",
            _val("full_name", fallback: "-")),
        const SizedBox(height: 10),
        _viewTile(Icons.alternate_email, "Username",
            _val("username", fallback: "-")),
        const SizedBox(height: 10),
        _viewTile(Icons.email_outlined, "Email", _val("email", fallback: "-")),
        const SizedBox(height: 10),
        _viewTile(Icons.phone_outlined, "Phone", _val("phone", fallback: "-")),
        const SizedBox(height: 10),
        _viewTile(Icons.credit_card, "IC Number",
            _val("ic_number", fallback: "-")),
        const SizedBox(height: 10),
        if (icFront.trim().isNotEmpty || icBack.trim().isNotEmpty) ...[
          Container(
            decoration: _glassCard(),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "IC Card Images",
                  style: TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _icCardPreviewTile(
                        label: 'IC Front',
                        staged: null,
                        storedPath: icFront,
                        onPick: null,
                        requiredForCompletion: false,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _icCardPreviewTile(
                        label: 'IC Back',
                        staged: null,
                        storedPath: icBack,
                        onPick: null,
                        requiredForCompletion: false,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        _viewTile(Icons.work_outline, "Experience",
            _val("experience", fallback: "Not provided")),
        const SizedBox(height: 16),
        if (cert.isNotEmpty) ...[
          _viewTile(Icons.file_present_outlined, "Certification File Path", cert,
              copyable: true),
          const SizedBox(height: 6),
          Text(
            "Tip: Copy the path and open it from the server uploads folder.",
            style: TextStyle(
              color: Colors.grey.shade700,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }

  Widget _editForm() {
    final currentCert = _val("certification_file", fallback: "");
    final currentIcFront = _icFrontPath();
    final currentIcBack = _icBackPath();

    return Form(
      key: _formKey,
      child: Column(
        children: [
          TextFormField(
            controller: _usernameCtrl,
            decoration: _dec("Username", icon: Icons.alternate_email),
            validator: (v) {
              final s = (v ?? "").trim();
              if (s.isEmpty) return "Username is required";
              if (s.length < 3) return "Username too short";
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _fullNameCtrl,
            decoration: _dec("Full name", icon: Icons.person_outline),
            validator: (v) {
              if ((v ?? "").trim().isEmpty) return "Full name is required";
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phoneCtrl,
            decoration: _dec("Phone", icon: Icons.phone_outlined),
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _emailCtrl,
            decoration: _dec("Email", icon: Icons.email_outlined),
            keyboardType: TextInputType.emailAddress,
            validator: (v) {
              final s = (v ?? "").trim();
              if (s.isEmpty) return "Email is required";
              if (!s.contains("@")) return "Invalid email";
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _icCtrl,
            decoration: _dec("IC number", icon: Icons.credit_card),
            validator: (v) {
              if (widget.requireCompletion && (v ?? "").trim().isEmpty) {
                return "IC number is required";
              }
              return null;
            },
          ),
          const SizedBox(height: 12),

          // IC card images (front & back) - required for completion
          Container(
            decoration: _glassCard(),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        "IC Card Images",
                        style: TextStyle(
                          fontFamily: _font,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                    ),
                    if (widget.requireCompletion)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _brand.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: _brand.withOpacity(0.25)),
                        ),
                        child: const Text(
                          'Required',
                          style: TextStyle(
                            fontFamily: _font,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: _brand,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Upload both sides for verification and security.',
                  style: TextStyle(
                    fontFamily: _font,
                    color: Colors.black.withOpacity(0.55),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                _icCardPreviewTile(
                  label: 'IC Front',
                  staged: _newIcFrontImage,
                  storedPath: currentIcFront,
                  onPick: _pickIcFrontImage,
                  requiredForCompletion: widget.requireCompletion,
                ),
                const SizedBox(height: 12),
                _icCardPreviewTile(
                  label: 'IC Back',
                  staged: _newIcBackImage,
                  storedPath: currentIcBack,
                  onPick: _pickIcBackImage,
                  requiredForCompletion: widget.requireCompletion,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),
          TextFormField(
            controller: _expCtrl,
            decoration: _dec("Experience", icon: Icons.work_outline),
            maxLines: 3,
            validator: (v) {
              if (widget.requireCompletion && (v ?? "").trim().isEmpty) {
                return "Experience is required";
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Certification file picker
          Container(
            decoration: _glassCard(),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Certification File",
                  style: TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _newCertFile != null
                      ? "Selected: ${_newCertFile!.path.split('/').last}"
                      : (currentCert.isEmpty
                          ? "No file uploaded"
                          : "Current: $currentCert"),
                  style: TextStyle(
                    fontFamily: _font,
                    color: Colors.black.withOpacity(0.55),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickCertificationFile,
                        icon: const Icon(Icons.upload_file_rounded),
                        label: const Text(
                          "Choose file",
                          style: TextStyle(
                            fontFamily: _font,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF1A1A1A),
                          side: BorderSide(color: Colors.black.withOpacity(0.12)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (currentCert.isNotEmpty && _newCertFile == null)
                      IconButton(
                        tooltip: "Copy current path",
                        onPressed: () => _copy(currentCert),
                        icon: const Icon(Icons.copy_rounded),
                      ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          SizedBox(
            width: double.infinity,
            child: InkWell(
              onTap: _saving ? null : _saveProfile,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_pastelPurple, _pastelYellow],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.14),
                      blurRadius: 16,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_saving)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF1A1A1A),
                        ),
                      )
                    else
                      const Icon(Icons.save_rounded, color: Color(0xFF1A1A1A)),
                    const SizedBox(width: 10),
                    Text(
                      _saving ? 'Saving...' : 'Save Changes',
                      style: const TextStyle(
                        fontFamily: _font,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }


  Widget _completionBanner() {
    return Container(
      decoration: _glassCard(),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Icon(Icons.info_outline_rounded, color: Color(0xFF1A1A1A)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              "Please complete the cat sitter profile (Full Name, IC Number, IC Front & Back Images, Experience) before continuing.",
              style: TextStyle(
                fontFamily: _font,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1A1A1A),
              ),
            ),
          ),
        ],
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
      child: WillPopScope(
        onWillPop: () async {
          if (!widget.requireCompletion) return true;
          // allow leaving if the page failed to load, so user isn't trapped
          if (_error != null) return true;
          _snack('Please complete your profile first.');
          return false;
        },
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
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF1A1A1A),
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Column(
                      children: [
                        _topBar(),
                        const SizedBox(height: 16),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: (_error != null)
                                ? Container(
                                    decoration: _glassCard(),
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      children: [
                                        const Icon(
                                          Icons.error_outline_rounded,
                                          size: 52,
                                          color: Colors.red,
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          _error!,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontFamily: _font,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF1A1A1A),
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        InkWell(
                                          onTap: _load,
                                          borderRadius:
                                              BorderRadius.circular(18),
                                          child: Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 12),
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                colors: [
                                                  _pastelPurple,
                                                  _pastelYellow
                                                ],
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(18),
                                            ),
                                            child: const Center(
                                              child: Text(
                                                'Try Again',
                                                style: TextStyle(
                                                  fontFamily: _font,
                                                  fontWeight: FontWeight.w900,
                                                  color: Color(0xFF1A1A1A),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (widget.requireCompletion) ...[
                                        _completionBanner(),
                                        const SizedBox(height: 16),
                                      ],
                                      _headerCard(),
                                      const SizedBox(height: 16),
                                      _sectionTitle(_editing
                                          ? 'Edit Information'
                                          : 'Information'),
                                      _editing ? _editForm() : _viewInfo(),
                                      const SizedBox(height: 24),
                                    ],
                                  ),
                          ),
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
}
