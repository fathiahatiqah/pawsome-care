import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

/// Cat Owner Profile (View + Edit)
/// - Fields: profile picture, full name, phone, address
/// - Displays email (read-only)
/// - UI matches cat owner login page (pastel yellow + pastel purple + VarelaRound)
class CatOwnerProfilePage extends StatefulWidget {
  final int ownerId;
  const CatOwnerProfilePage({super.key, required this.ownerId});

  @override
  State<CatOwnerProfilePage> createState() => _CatOwnerProfilePageState();
}

class _CatOwnerProfilePageState extends State<CatOwnerProfilePage> {
  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  static const String _baseUrl = 'http://192.168.100.101/pawsome_care/pawsome_php/';
  static const String _appRootUrl = 'http://192.168.100.101/pawsome_care/';
  static const String _uploadsUrl = 'http://192.168.100.101/pawsome_care/uploads/';

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();

  final _picker = ImagePicker();

  bool _loading = true;
  bool _editing = false;
  bool _saving = false;

  String _email = '';
  String _profileImageRaw = '';
  File? _pickedImage;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  String? _resolveImageUrl(String? raw) {
    final s = (raw ?? '').trim();
    if (s.isEmpty) return null;

    if (s.startsWith('http://') || s.startsWith('https://')) return s;
    if (s.startsWith('uploads/')) return _appRootUrl + s;
    if (s.startsWith('/uploads/')) return _appRootUrl + s.substring(1);
    return _uploadsUrl + s; // filename only
  }

  Future<void> _loadProfile() async {
    setState(() => _loading = true);

    try {
      final url = Uri.parse(
        "${_baseUrl}get_owner_profile.php?owner_id=${widget.ownerId}",
      );
      final res = await http.get(url);
      final body = res.body.trim();
      if (body.isEmpty) {
        _snack('Failed to load profile');
        setState(() => _loading = false);
        return;
      }

      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['status'] == 'success') {
        final data = (decoded['data'] as Map?) ?? {};
        setState(() {
          _email = (data['email'] ?? '').toString();
          _name.text = (data['full_name'] ?? '').toString();
          _phone.text = (data['phone'] ?? '').toString();
          _address.text = (data['address'] ?? '').toString();
          _profileImageRaw = (data['profile_image'] ?? '').toString();
          _loading = false;
        });
      } else {
        _snack((decoded is Map ? decoded['message'] : null)?.toString() ??
            'Failed to load profile');
        setState(() => _loading = false);
      }
    } catch (e) {
      _snack('Error: $e');
      setState(() => _loading = false);
    }
  }

  Future<void> _pickImage() async {
    final x = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (x == null) return;
    setState(() => _pickedImage = File(x.path));
  }

  Future<void> _save() async {
    if (_saving) return;

    setState(() => _saving = true);

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${_baseUrl}update_owner_profile.php'),
      );

      request.fields['owner_id'] = widget.ownerId.toString();
      request.fields['full_name'] = _name.text.trim();
      request.fields['phone'] = _phone.text.trim();
      request.fields['address'] = _address.text.trim();

      if (_pickedImage != null) {
        request.files.add(
          await http.MultipartFile.fromPath('profile_image', _pickedImage!.path),
        );
      }

      final streamed = await request.send();
      final respBody = await streamed.stream.bytesToString();
      final decoded = jsonDecode(respBody);

      if (!mounted) return;

      if (decoded is Map && decoded['status'] == 'success') {
        _snack('Profile updated');
        setState(() {
          _editing = false;
          _pickedImage = null;
        });
        await _loadProfile();
      } else {
        _snack((decoded is Map ? decoded['message'] : null)?.toString() ??
            'Update failed');
      }
    } catch (e) {
      _snack('Error: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _dec({required String label, required String hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: TextStyle(
        fontFamily: _font,
        fontWeight: FontWeight.w900,
        color: Colors.black.withOpacity(0.70),
      ),
      hintStyle: TextStyle(
        fontFamily: _font,
        fontWeight: FontWeight.w700,
        color: Colors.black.withOpacity(0.35),
      ),
      filled: true,
      fillColor: _editing ? Colors.white : Colors.grey.withOpacity(0.10),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _brand, width: 2),
      ),
    );
  }

  Widget _gradientButton({required String text, required VoidCallback? onPressed}) {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          padding: EdgeInsets.zero,
          elevation: 6,
          shadowColor: Colors.black.withOpacity(0.12),
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: onPressed == null
                  ? [Colors.grey.shade400, Colors.grey.shade500]
                  : const [_pastelYellow, _pastelPurple],
            ),
          ),
          child: Container(
            alignment: Alignment.center,
            child: _saving
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : Text(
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

  @override
  Widget build(BuildContext context) {
    final baseTheme = Theme.of(context);
    final themed = baseTheme.copyWith(
      textTheme: baseTheme.textTheme.apply(fontFamily: _font),
    );

    final networkUrl = _resolveImageUrl(_profileImageRaw);

    ImageProvider? avatar;
    if (_pickedImage != null) {
      avatar = FileImage(_pickedImage!);
    } else if (networkUrl != null) {
      avatar = NetworkImage(networkUrl);
    }

    return Theme(
      data: themed,
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      _pastelYellow,
                      _pastelPurple,
                      Colors.white,
                    ],
                    stops: [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
            Positioned(
              top: -30,
              left: -40,
              right: -40,
              height: 220,
              child: IgnorePointer(child: CustomPaint(painter: _RingsPainter())),
            ),
            SafeArea(
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 8, top: 6),
                      child: TextButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 16,
                          color: Colors.black87,
                        ),
                        label: const Text(
                          'Back',
                          style: TextStyle(
                            color: Colors.black87,
                            fontFamily: _font,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: _loading
                          ? const CircularProgressIndicator()
                          : SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
                              child: Container(
                                width: double.infinity,
                                constraints: const BoxConstraints(maxWidth: 520),
                                padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(28),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.08),
                                      blurRadius: 18,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        const Expanded(
                                          child: Text(
                                            'Owner Profile',
                                            style: TextStyle(
                                              fontFamily: _font,
                                              fontSize: 20,
                                              fontWeight: FontWeight.w900,
                                              color: Colors.black87,
                                            ),
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            setState(() {
                                              _editing = !_editing;
                                              if (!_editing) _pickedImage = null;
                                            });
                                          },
                                          child: Text(
                                            _editing ? 'Cancel' : 'Edit',
                                            style: const TextStyle(
                                              fontFamily: _font,
                                              fontWeight: FontWeight.w900,
                                              color: _brand,
                                            ),
                                          ),
                                        )
                                      ],
                                    ),

                                    const SizedBox(height: 12),

                                    Center(
                                      child: InkWell(
                                        onTap: _editing ? _pickImage : null,
                                        borderRadius: BorderRadius.circular(999),
                                        child: Stack(
                                          children: [
                                            CircleAvatar(
                                              radius: 62,
                                              backgroundColor: _pastelPurple.withOpacity(0.35),
                                              backgroundImage: avatar,
                                              child: (avatar == null)
                                                  ? const Icon(
                                                      Icons.person_rounded,
                                                      size: 46,
                                                      color: Colors.black45,
                                                    )
                                                  : null,
                                            ),
                                            if (_editing)
                                              Positioned(
                                                right: 4,
                                                bottom: 4,
                                                child: Container(
                                                  padding: const EdgeInsets.all(8),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white,
                                                    borderRadius: BorderRadius.circular(16),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: Colors.black.withOpacity(0.08),
                                                        blurRadius: 10,
                                                        offset: const Offset(0, 6),
                                                      ),
                                                    ],
                                                  ),
                                                  child: const Icon(
                                                    Icons.edit_rounded,
                                                    size: 18,
                                                    color: _brand,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 10),

                                    Center(
                                      child: Text(
                                        _email.isEmpty ? '-' : _email,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: _font,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.black.withOpacity(0.65),
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 18),

                                    TextField(
                                      controller: _name,
                                      enabled: _editing,
                                      style: const TextStyle(
                                        fontFamily: _font,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.black87,
                                      ),
                                      decoration: _dec(
                                        label: 'Full Name',
                                        hint: 'e.g., Nur Fathiah',
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    TextField(
                                      controller: _phone,
                                      enabled: _editing,
                                      keyboardType: TextInputType.phone,
                                      style: const TextStyle(
                                        fontFamily: _font,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.black87,
                                      ),
                                      decoration: _dec(
                                        label: 'Phone Number',
                                        hint: 'e.g., 0123456789',
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    TextField(
                                      controller: _address,
                                      enabled: _editing,
                                      maxLines: 2,
                                      style: const TextStyle(
                                        fontFamily: _font,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.black87,
                                      ),
                                      decoration: _dec(
                                        label: 'Address',
                                        hint: 'e.g., No 12, Jalan Skudai 3, Johor',
                                      ),
                                    ),

                                    const SizedBox(height: 18),

                                    if (_editing)
                                      _gradientButton(
                                        text: _saving ? 'Saving...' : 'Save Changes',
                                        onPressed: _saving ? null : _save,
                                      ),
                                  ],
                                ),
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

/// Decorative rings painter (same vibe as login screen)
class _RingsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withOpacity(0.45);

    final center = Offset(size.width * 0.55, size.height * 0.25);
    for (double r = 18; r < 200; r += 14) {
      canvas.drawCircle(center, r, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
