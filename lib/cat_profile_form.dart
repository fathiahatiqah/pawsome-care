import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'manage_cat_profile_page.dart';

class CatProfileFormPage extends StatefulWidget {
  final int ownerId;
  final int? catId;

  final String? initialName;
  final String? initialAge;
  final String? initialGender;
  final String? initialBreed;
  final String? initialMedical;
  final String? initialBehavior;
  final String? imageUrl; // value from DB

  const CatProfileFormPage({
    super.key,
    required this.ownerId,
    this.catId,
    this.initialName,
    this.initialAge,
    this.initialGender,
    this.initialBreed,
    this.initialMedical,
    this.initialBehavior,
    this.imageUrl,
  });

  @override
  State<CatProfileFormPage> createState() => _CatProfileFormPageState();
}

class _CatProfileFormPageState extends State<CatProfileFormPage> {
  static const String _font = 'VarelaRound';

  // App root (uploads folder at /pawsome_care/uploads)
  static const String _uploadsRoot = 'http://192.168.100.101/pawsome_care/uploads/';

  // Legacy path for older records saved by old add_cat_profile.php into pawsome_php/uploads/
  static const String _legacyPhpUploadsRoot =
      'http://192.168.100.101/pawsome_care/pawsome_php/uploads/';

  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _breedController = TextEditingController();
  final TextEditingController _medicalController = TextEditingController();
  final TextEditingController _behaviorController = TextEditingController();

  final ImagePicker _picker = ImagePicker();
  File? _imageFile;

  String _gender = 'Unknown';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.initialName ?? '';
    _ageController.text = widget.initialAge ?? '';
    _breedController.text = widget.initialBreed ?? '';
    _medicalController.text = widget.initialMedical ?? '';
    _behaviorController.text = widget.initialBehavior ?? '';

    final g = (widget.initialGender ?? '').trim();
    if (g.isNotEmpty) {
      final norm = g[0].toUpperCase() + g.substring(1).toLowerCase();
      if (['Male', 'Female', 'Unknown'].contains(norm)) {
        _gender = norm;
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _breedController.dispose();
    _medicalController.dispose();
    _behaviorController.dispose();
    super.dispose();
  }

  String? _resolveCatImageUrl(String? raw) {
    final s = (raw ?? '').trim();
    if (s.isEmpty) return null;

    if (s.startsWith('http://') || s.startsWith('https://')) return s;

    // Legacy DB value: "uploads/filename.jpg" (saved inside pawsome_php/uploads)
    if (s.startsWith('uploads/')) {
      return _legacyPhpUploadsRoot + s.replaceFirst('uploads/', '');
    }

    // New DB value: just "filename.jpg" (saved inside /uploads)
    return _uploadsRoot + s;
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked != null) {
      setState(() => _imageFile = File(picked.path));
    }
  }

  Future<void> _saveCatProfile() async {
    if (_saving) return;
    final ok = _formKey.currentState?.validate() ?? false;
    if (!ok) return;

    final age = int.tryParse(_ageController.text.trim());
    if (age == null || age < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid age in years.')),
      );
      return;
    }

    final String apiUrl = widget.catId == null
        ? 'http://192.168.100.101/pawsome_care/pawsome_php/add_cat_profile.php'
        : 'http://192.168.100.101/pawsome_care/pawsome_php/update_cat.php';

    setState(() => _saving = true);

    try {
      final request = http.MultipartRequest('POST', Uri.parse(apiUrl));

      request.fields['owner_id'] = widget.ownerId.toString();
      request.fields['cat_name'] = _nameController.text.trim();
      request.fields['age'] = age.toString();
      request.fields['gender'] = _gender; // ✅ new
      request.fields['breed'] = _breedController.text.trim();
      request.fields['medical_history'] = _medicalController.text.trim();
      request.fields['behavior'] = _behaviorController.text.trim();

      if (widget.catId != null) {
        request.fields['id'] = widget.catId.toString();
      }

      if (_imageFile != null) {
        request.files.add(
          await http.MultipartFile.fromPath('cat_image', _imageFile!.path),
        );
      }

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();
      final data = jsonDecode(responseBody);

      if (!mounted) return;

      if (data is Map && data['status'] == 'success') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.catId == null
                  ? 'Cat profile added successfully!'
                  : 'Cat profile updated successfully!',
            ),
          ),
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ManageCatProfilePage(ownerId: widget.ownerId),
          ),
        );
      } else {
        final msg = (data is Map ? data['message'] : null)?.toString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg ?? 'Failed to save profile.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isEdit = widget.catId != null;
    final imageNetworkUrl = _resolveCatImageUrl(widget.imageUrl);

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
              colors: [
                Color(0xFFFFF3B0),
                Color(0xFFD9CCFF),
                Colors.white,
              ],
              stops: [0.0, 0.55, 1.0],
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.pop(context),
                        borderRadius: BorderRadius.circular(14),
                        child: const SizedBox(
                          width: 44,
                          height: 44,
                          child: Center(
                            child: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 18,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                    ],
                  ),
                  const SizedBox(height: 8),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 18,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            isEdit ? 'Edit Cat Profile' : 'Add Cat Profile',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Fill in the details so care tasks and reminders are easier to manage.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.black.withOpacity(0.55),
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 18),

                          InkWell(
                            onTap: _pickImage,
                            borderRadius: BorderRadius.circular(80),
                            child: Stack(
                              children: [
                                CircleAvatar(
                                  radius: 62,
                                  backgroundColor:
                                      const Color(0xFFD9CCFF).withOpacity(0.35),
                                  backgroundImage: _imageFile != null
                                      ? FileImage(_imageFile!)
                                      : (imageNetworkUrl != null
                                          ? NetworkImage(imageNetworkUrl)
                                          : null) as ImageProvider?,
                                  child:
                                      (_imageFile == null && imageNetworkUrl == null)
                                          ? const Icon(
                                              Icons.add_a_photo_rounded,
                                              size: 42,
                                              color: Colors.black54,
                                            )
                                          : null,
                                ),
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
                                      color: Color.fromARGB(255, 169, 17, 157),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Tap to upload cat picture',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.black.withOpacity(0.55),
                            ),
                          ),
                          const SizedBox(height: 18),

                          _field(
                            controller: _nameController,
                            label: "Cat's Name",
                            hint: 'e.g., Kiko',
                            required: true,
                          ),
                          const SizedBox(height: 12),

                          _field(
                            controller: _ageController,
                            label: 'Age (Years)',
                            hint: 'e.g., 3',
                            keyboardType: TextInputType.number,
                            required: true,
                          ),
                          const SizedBox(height: 12),

                          _genderDropdown(),
                          const SizedBox(height: 12),

                          _field(
                            controller: _breedController,
                            label: 'Breed',
                            hint: 'e.g., British Shorthair',
                          ),
                          const SizedBox(height: 12),

                          _field(
                            controller: _medicalController,
                            label: 'Medical History',
                            hint:
                                'Example: Allergies (dermatitis), vaccinated on 12/10/2025, dewormed monthly.',
                            maxLines: 3,
                          ),
                          const SizedBox(height: 12),

                          _field(
                            controller: _behaviorController,
                            label: 'Behavioural Notes',
                            hint:
                                'Example: Shy with strangers, scratches ears, friendly with other cats, dislikes loud noises.',
                            maxLines: 3,
                          ),
                          const SizedBox(height: 18),

                          _gradientButton(
                            text: _saving
                                ? 'Saving...'
                                : (isEdit ? 'Update and Close' : 'Save and Close'),
                            onTap: _saving ? null : _saveCatProfile,
                          ),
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
    );
  }

  Widget _genderDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _gender,
      items: const [
        DropdownMenuItem(value: 'Male', child: Text('Male')),
        DropdownMenuItem(value: 'Female', child: Text('Female')),
        DropdownMenuItem(value: 'Unknown', child: Text('Unknown')),
      ],
      onChanged: (v) {
        if (v == null) return;
        setState(() => _gender = v);
      },
      decoration: InputDecoration(
        labelText: 'Gender',
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.black.withOpacity(0.10)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.black.withOpacity(0.10)),
        ),
      ),
      style: const TextStyle(
        fontFamily: _font,
        fontWeight: FontWeight.w800,
        color: Colors.black87,
      ),
      dropdownColor: Colors.white,
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    bool required = false,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      style: const TextStyle(
        fontFamily: _font,
        fontWeight: FontWeight.w800,
        color: Colors.black87,
      ),
      validator: (v) {
        if (!required) return null;
        if ((v ?? '').trim().isEmpty) return 'This field is required';
        return null;
      },
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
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
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.black.withOpacity(0.10)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.black.withOpacity(0.10)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Color.fromARGB(255, 169, 17, 157),
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _gradientButton({required String text, required VoidCallback? onTap}) {
    return Opacity(
      opacity: onTap == null ? 0.7 : 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              colors: [Color(0xFFD9CCFF), Color(0xFFFFF3B0)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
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
              text,
              style: const TextStyle(
                fontFamily: _font,
                fontWeight: FontWeight.w900,
                fontSize: 16,
                color: Colors.black87,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
