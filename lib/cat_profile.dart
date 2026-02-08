import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

/// Cat Profile (used by both Cat Owner & Cat Sitter)
/// - Keeps the same constructor signature used across the app:
///   CatProfile(catProfile: <map>)
/// - If the map contains a cat id, it will fetch the latest data from server
///   via get_cat_profile.php?cat_id=...
class CatProfile extends StatefulWidget {
  final Map<String, dynamic> catProfile;

  const CatProfile({super.key, required this.catProfile});

  @override
  State<CatProfile> createState() => _CatProfileState();
}

class _CatProfileState extends State<CatProfile> {
  // Match Cat Owner Dashboard / Login theme
  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  static const String _baseUrl = 'http://192.168.100.101/pawsome_care/pawsome_php/';
  static const String _uploadsRoot = 'http://192.168.100.101/pawsome_care/uploads/';
  static const String _legacyPhpUploadsRoot =
      'http://192.168.100.101/pawsome_care/pawsome_php/uploads/';

  bool _loading = false;
  Map<String, dynamic> _cat = <String, dynamic>{};

  @override
  void initState() {
    super.initState();
    _cat = Map<String, dynamic>.from(widget.catProfile);

    final int? catId = _extractCatId(_cat);
    if (catId != null) {
      _fetchCat(catId);
    }
  }

  int? _extractCatId(Map<String, dynamic> m) {
    // Your app sometimes uses "id" and sometimes uses "cat_id"
    final dynamic v = m['id'] ?? m['cat_id'];
    final int? id = _asIntNullable(v);
    return id;
  }

  int? _asIntNullable(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    return int.tryParse(v.toString());
  }

  String _asStr(dynamic v, {String def = ''}) {
    if (v == null) return def;
    final s = v.toString();
    return s.isEmpty ? def : s;
  }

  String? _resolveCatImageUrl(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;

    if (s.startsWith('http://') || s.startsWith('https://')) return s;

    // Legacy DB: "uploads/filename.jpg" saved in pawsome_php/uploads/
    if (s.startsWith('uploads/')) {
      return _legacyPhpUploadsRoot + s.replaceFirst('uploads/', '');
    }

    // New DB: "filename.jpg" saved in /pawsome_care/uploads/
    return _uploadsRoot + s;
  }

  IconData _genderIcon(String gender) {
    final g = gender.trim().toLowerCase();
    // Common values coming from forms / DB
    if (g == 'male' || g == 'm' || g.contains('male') || g.contains('boy')) {
      return Icons.male_rounded;
    }
    if (g == 'female' || g == 'f' || g.contains('female') || g.contains('girl')) {
      return Icons.female_rounded;
    }
    return Icons.pets_rounded;
  }

  Future<void> _fetchCat(int catId) async {
    setState(() => _loading = true);
    try {
      final url = Uri.parse('${_baseUrl}get_cat_profile.php?cat_id=$catId');
      final res = await http.get(url);

      final body = res.body.trimLeft();
      if (body.startsWith('<')) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Server returned HTML. Check PHP errors.')),
        );
        return;
      }

      final decoded = jsonDecode(res.body);
      if (decoded is Map) {
        final map = Map<String, dynamic>.from(decoded);
        if (map['status'] == 'success' && map['data'] is Map) {
          final data = Map<String, dynamic>.from(map['data'] as Map);

          // Keep any extra keys passed in (e.g. pre-resolved fields)
          final merged = <String, dynamic>{..._cat, ...data};

          if (mounted) {
            setState(() => _cat = merged);
          }
        } else {
          if (!mounted) return;
          final msg = (map['message'] ?? 'Failed to load cat profile').toString();
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading cat profile: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openImageViewer(String url) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Container(
            color: Colors.black,
            child: Stack(
              children: [
                InteractiveViewer(
                  child: Image.network(url, fit: BoxFit.contain),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  TextStyle get _titleStyle => const TextStyle(
        fontFamily: _font,
        fontSize: 18,
        fontWeight: FontWeight.w900,
        color: Colors.black,
      );

  TextStyle get _bodyStyle => const TextStyle(
        fontFamily: _font,
        fontSize: 14.5,
        height: 1.35,
        color: Colors.black87,
      );

  @override
  Widget build(BuildContext context) {
    final name = _asStr(_cat['cat_name'], def: 'Unknown');
    final age = _asStr(_cat['age'], def: 'N/A');
    final gender = _asStr(_cat['gender'], def: 'Unknown');
    final breed = _asStr(_cat['breed'], def: 'Unknown');

    final medicalHistoryRaw = _asStr(_cat['medical_history'], def: '');
    final behaviorRaw = _asStr(_cat['behavior'], def: '');

    final medicalHistory = medicalHistoryRaw.isNotEmpty
        ? medicalHistoryRaw
        : 'Example: Allergy to chicken, dewormed every 3 months, no surgeries.';
    final behavior = behaviorRaw.isNotEmpty
        ? behaviorRaw
        : 'Example: Friendly with people, scared of loud noises, dislikes being held.';

    final rawImage = _asStr(_cat['cat_image'], def: '');
    final imageUrl = _resolveCatImageUrl(rawImage);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black,
        title: const Text(
          'Cat Profile',
          style: TextStyle(
            fontFamily: _font,
            fontWeight: FontWeight.w900,
            color: Colors.black,
          ),
        ),
        centerTitle: true,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_pastelYellow, _pastelPurple],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _headerCard(
                      name: name,
                      imageUrl: imageUrl,
                      onImageTap: (imageUrl != null) ? () => _openImageViewer(imageUrl) : null,
                    ),
                    const SizedBox(height: 12),
                    _infoCard(
                      age: age,
                      gender: gender,
                      breed: breed,
                    ),
                    const SizedBox(height: 12),
                    _sectionCard(
                      title: 'Medical History',
                      icon: Icons.medical_information_rounded,
                      content: medicalHistory,
                    ),
                    const SizedBox(height: 12),
                    _sectionCard(
                      title: 'Behavioral Notes',
                      icon: Icons.psychology_alt_rounded,
                      content: behavior,
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),

              // Loading overlay (when fetching latest data)
              if (_loading)
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withOpacity(0.08),
                    child: const Center(
                      child: CircularProgressIndicator(color: _brand),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cardShell({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.88),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.10),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(
          color: Colors.white.withOpacity(0.45),
        ),
      ),
      child: child,
    );
  }

  Widget _headerCard({
    required String name,
    required String? imageUrl,
    required VoidCallback? onImageTap,
  }) {
    return _cardShell(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          children: [
            GestureDetector(
              onTap: onImageTap,
              child: Container(
                width: 132,
                height: 132,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [_pastelPurple, _pastelYellow],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _brand.withOpacity(0.18),
                      blurRadius: 16,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(4),
                child: ClipOval(
                  child: (imageUrl != null)
                      ? Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _fallbackAvatar(),
                        )
                      : _fallbackAvatar(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: _font,
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tap the photo to view full size',
              style: TextStyle(
                fontFamily: _font,
                fontSize: 12.5,
                color: Colors.black.withOpacity(0.55),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fallbackAvatar() {
    return Container(
      color: Colors.white,
      child: Icon(Icons.pets_rounded, size: 54, color: _brand.withOpacity(0.8)),
    );
  }

  Widget _infoCard({
    required String age,
    required String gender,
    required String breed,
  }) {
    Widget chip(String label, String value, IconData icon) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.95),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
        ),
        child: Row(
          children: [
            Icon(icon, color: _brand, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '$label: $value',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: _font,
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  color: Colors.black87,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return _cardShell(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Quick Info', style: _titleStyle),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: chip('Age (Years)', age, Icons.cake_rounded)),
                const SizedBox(width: 10),
                Expanded(child: chip('Gender', gender, _genderIcon(gender))),
              ],
            ),
            const SizedBox(height: 10),
            chip('Breed', breed, Icons.badge_rounded),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required String content,
  }) {
    return _cardShell(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_pastelPurple, _pastelYellow],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: _brand, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(title, style: _titleStyle),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(content, style: _bodyStyle),
          ],
        ),
      ),
    );
  }
}
