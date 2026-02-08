import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'cat_owner_dashboard.dart';
import 'cat_profile_form.dart';

class CatProfile {
  final int id;
  final int ownerId;
  final String name;
  final int ageYears;
  final String gender;
  final String breed;
  final String medicalHistory;
  final String behavior;
  final String catImage;

  CatProfile({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.ageYears,
    required this.gender,
    required this.breed,
    required this.medicalHistory,
    required this.behavior,
    required this.catImage,
  });

  static int _asInt(dynamic v, {int def = 0}) {
    if (v == null) return def;
    if (v is int) return v;
    return int.tryParse(v.toString()) ?? def;
  }

  static String _asStr(dynamic v, {String def = ''}) {
    if (v == null) return def;
    return v.toString();
  }

  factory CatProfile.fromJson(Map<String, dynamic> json) {
    return CatProfile(
      id: _asInt(json['id']),
      ownerId: _asInt(json['owner_id']),
      name: _asStr(json['cat_name'], def: 'Unknown'),
      ageYears: _asInt(json['age']),
      gender: _asStr(json['gender'], def: 'Unknown'),
      breed: _asStr(json['breed'], def: ''),
      medicalHistory: _asStr(json['medical_history'], def: ''),
      behavior: _asStr(json['behavior'], def: ''),
      catImage: _asStr(json['cat_image'], def: ''),
    );
  }
}

class ManageCatProfilePage extends StatefulWidget {
  final int ownerId;
  const ManageCatProfilePage({super.key, required this.ownerId});

  @override
  State<ManageCatProfilePage> createState() => _ManageCatProfilePageState();
}

class _ManageCatProfilePageState extends State<ManageCatProfilePage> {
  // ✅ Match Login Theme
  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  // NOTE: This must be a real hostname/IP. "http://v/..." will fail DNS lookup.
  // Keep this consistent with the rest of the app (e.g., cat_owner_dashboard.dart).
  static const String _baseUrl = 'http://192.168.100.101/pawsome_care/pawsome_php/';
  static const String _uploadsRoot = 'http://192.168.100.101/pawsome_care/uploads/';
  static const String _legacyPhpUploadsRoot =
      'http://192.168.100.101/pawsome_care/pawsome_php/uploads/';

  final TextEditingController _searchController = TextEditingController();

  List<CatProfile> _cats = [];
  List<CatProfile> _filteredCats = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCatProfiles();
    _searchController.addListener(_applySearch);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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

  Future<void> _fetchCatProfiles() async {
    setState(() => _isLoading = true);

    try {
      final url = Uri.parse("${_baseUrl}get_cats.php?owner_id=${widget.ownerId}");
      final response = await http.get(url);

      if (response.statusCode != 200) {
        setState(() => _isLoading = false);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load cat profiles')),
        );
        return;
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! List) {
        setState(() => _isLoading = false);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid response from server')),
        );
        return;
      }

      final allCats = decoded
          .whereType<Map>()
          .map((m) => CatProfile.fromJson(Map<String, dynamic>.from(m)))
          .toList();

      // ✅ Always filter by owner just in case
      final myCats = allCats.where((c) => c.ownerId == widget.ownerId).toList();

      setState(() {
        _cats = myCats;
        _filteredCats = myCats;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  void _applySearch() {
    final q = _searchController.text.trim().toLowerCase();
    setState(() {
      _filteredCats = q.isEmpty
          ? _cats
          : _cats.where((c) => c.name.toLowerCase().contains(q)).toList();
    });
  }

  Future<void> _deleteCat(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Cat"),
        content: const Text("Are you sure you want to delete this cat profile?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final response = await http.post(
        Uri.parse("${_baseUrl}delete_cat.php"),
        body: {'id': id.toString()},
      );

      final data = jsonDecode(response.body);
      if (!mounted) return;

      if (data is Map && data['status'] == 'success') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text((data['message'] ?? 'Deleted').toString())),
        );
        _fetchCatProfiles();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text((data['message'] ?? 'Delete failed').toString())),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting cat: $e')),
      );
    }
  }

  Future<void> _editCat(CatProfile cat) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CatProfileFormPage(
          ownerId: widget.ownerId,
          catId: cat.id,
          initialName: cat.name,
          initialAge: cat.ageYears.toString(),
          initialGender: cat.gender,
          initialBreed: cat.breed,
          initialMedical: cat.medicalHistory,
          initialBehavior: cat.behavior,
          imageUrl: cat.catImage,
        ),
      ),
    );
    _fetchCatProfiles();
  }

  Future<void> _addCat() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CatProfileFormPage(ownerId: widget.ownerId),
      ),
    );
    _fetchCatProfiles();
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
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top bar
                  Row(
                    children: [
                      InkWell(
                        onTap: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CatOwnerDashboard(ownerId: widget.ownerId),
                            ),
                          );
                        },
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
                            size: 18,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          "Manage Cat's Profile",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Search Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 16,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: _searchController,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Colors.black87,
                      ),
                      decoration: InputDecoration(
                        hintText: "Search cat name",
                        hintStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Colors.black.withOpacity(0.35),
                        ),
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: _brand, width: 1.4),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // List
                  Expanded(
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _filteredCats.isEmpty
                            ? Center(
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.92),
                                    borderRadius: BorderRadius.circular(22),
                                  ),
                                  child: const Text(
                                    "No cats added yet.\nTap 'Add Cat' to create a profile.",
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.black54,
                                      height: 1.25,
                                    ),
                                  ),
                                ),
                              )
                            : ListView.separated(
                                itemCount: _filteredCats.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final cat = _filteredCats[index];
                                  final url = _resolveCatImageUrl(cat.catImage);

                                  return Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.95),
                                      borderRadius: BorderRadius.circular(22),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.06),
                                          blurRadius: 16,
                                          offset: const Offset(0, 10),
                                        ),
                                      ],
                                    ),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(22),
                                      onTap: () => _editCat(cat),
                                      child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            ClipRRect(
                                              borderRadius: BorderRadius.circular(18),
                                              child: Container(
                                                width: 64,
                                                height: 64,
                                                color: Colors.grey.shade200,
                                                child: (url != null)
                                                    ? Image.network(
                                                        url,
                                                        fit: BoxFit.cover,
                                                        cacheWidth: 400,
                                                        errorBuilder: (_, __, ___) => const Icon(
                                                          Icons.pets_rounded,
                                                          color: Colors.black38,
                                                          size: 28,
                                                        ),
                                                      )
                                                    : const Icon(
                                                        Icons.pets_rounded,
                                                        color: Colors.black38,
                                                        size: 28,
                                                      ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    cat.name,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 15,
                                                      fontWeight: FontWeight.w900,
                                                      color: Colors.black87,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Text(
                                                    "Age: ${cat.ageYears} years  •  Gender: ${cat.gender}",
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.w800,
                                                      fontSize: 12.5,
                                                      color: Colors.black.withOpacity(0.55),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    "Breed: ${cat.breed.isEmpty ? '-' : cat.breed}",
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.w800,
                                                      fontSize: 12.5,
                                                      color: Colors.black.withOpacity(0.55),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Column(
                                              children: [
                                                _miniIconButton(
                                                  icon: Icons.edit_rounded,
                                                  color: Colors.blue,
                                                  onTap: () => _editCat(cat),
                                                ),
                                                const SizedBox(height: 8),
                                                _miniIconButton(
                                                  icon: Icons.delete_rounded,
                                                  color: Colors.red,
                                                  onTap: () => _deleteCat(cat.id),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                  ),

                  const SizedBox(height: 12),

                  // Add button (login-style gradient)
                  InkWell(
                    onTap: _addCat,
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: const LinearGradient(
                          colors: [Color.fromARGB(255, 156, 132, 233), Color.fromARGB(255, 224, 211, 125)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.10),
                            blurRadius: 16,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text(
                          "+ Add Cat",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _miniIconButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }
}
