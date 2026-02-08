import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'cat_sitter_login_page.dart';
import 'cat_sitter_profile.dart';

class RegisterCatSitter extends StatefulWidget {
  const RegisterCatSitter({super.key});

  @override
  State<RegisterCatSitter> createState() => _RegisterCatSitterState();
}

class _RegisterCatSitterState extends State<RegisterCatSitter> {
  // ✅ Same font as login
  static const String _font = 'VarelaRound';

  // API
  static const String _baseUrl =
      'http://192.168.100.101/pawsome_care/pawsome_php/';

  // ✅ Keep logo only (no custom background)
  static const String _logoAsset = 'assets/applogo.png';

  final _formKey = GlobalKey<FormState>();

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _registering = false;

  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  bool _looksLikeEmail(String s) {
    final v = s.trim();
    return v.contains('@') && v.contains('.') && v.length >= 6;
  }

  Future<void> _register() async {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text;

    setState(() => _registering = true);

    try {
      final res = await http.post(
        Uri.parse('${_baseUrl}register_sitter.php'),
        body: {
          'email': email,
          'phone': phone,
          'password': password,
        },
      );

      if (res.statusCode != 200) {
        _snack('Failed to connect to the server.');
        return;
      }

      final Map<String, dynamic> data = jsonDecode(res.body);

      if (data['status'] == 'success') {
        if (!mounted) return;

        final sitterId = (data['sitter_id'] is int)
            ? data['sitter_id'] as int
            : int.tryParse(data['sitter_id'].toString()) ?? 0;

        _snack('Registration successful. Please complete your profile.');

        // Stop loading before opening the completion screen
        if (mounted) setState(() => _registering = false);

        final done = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => CatSitterProfilePage(
              sitterId: sitterId,
              requireCompletion: true,
            ),
          ),
        );

        if (!mounted) return;

        if (done == true) {
          _snack('Profile completed. Please sign in.');
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const CatSitterLoginPage()),
        );
      } else {
        _snack(data['message']?.toString() ?? 'Registration failed.');
      }
    } catch (e) {
      _snack('Error: $e');
    } finally {
      if (mounted) setState(() => _registering = false);
    }
  }

  InputDecoration _dec({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontFamily: _font),
      prefixIcon: Icon(icon, color: Colors.black54),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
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
        borderSide: const BorderSide(
            color: Color.fromARGB(255, 169, 17, 157), width: 2),
      ),
    );
  }

  // ✅ Same style as login (gradient button that always renders)
  Widget _gradientButton({
    required String text,
    required bool loading,
    required VoidCallback? onPressed,
  }) {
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
              colors: loading
                  ? [Colors.grey.shade400, Colors.grey.shade500]
                  : const [
                      Color(0xFFFFF3B0), // pastel yellow
                      Color(0xFFD9CCFF), // pastel purple
                    ],
            ),
          ),
          child: Container(
            alignment: Alignment.center,
            child: loading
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

    return Theme(
      data: themed,
      child: Scaffold(
        body: Stack(
          children: [
            // ✅ Same background as login (pastel yellow + pastel purple)
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFFFF3B0),
                      Color(0xFFD9CCFF),
                      Color(0xFFFFFFFF),
                    ],
                    stops: [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),

            // Decorative rings (same as login)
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
                  // ✅ Back button added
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
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
                        child: Container(
                          width: double.infinity,
                          constraints: const BoxConstraints(maxWidth: 520),
                          padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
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
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Center(
                                  child: Image.asset(
                                    _logoAsset,
                                    height: 92,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) => Container(
                                      width: 92,
                                      height: 92,
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade200,
                                        borderRadius: BorderRadius.circular(22),
                                      ),
                                      child: const Icon(Icons.pets,
                                          size: 44, color: Colors.black54),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),

                                const Text(
                                  'Cat Sitter Registration',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: _font,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Receive assigned tasks and updates\nall in one place.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: _font,
                                    color: Colors.black.withOpacity(0.55),
                                    fontWeight: FontWeight.w600,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: 18),

                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  decoration: _dec(
                                    hint: 'Email',
                                    icon: Icons.email_outlined,
                                  ),
                                  validator: (v) {
                                    final s = (v ?? '').trim();
                                    if (s.isEmpty) return 'Please enter email';
                                    if (!_looksLikeEmail(s)) {
                                      return 'Enter a valid email';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),

                                TextFormField(
                                  controller: _phoneController,
                                  keyboardType: TextInputType.phone,
                                  decoration: _dec(
                                    hint: 'Phone Number',
                                    icon: Icons.phone_outlined,
                                  ),
                                  validator: (v) {
                                    final s = (v ?? '').trim();
                                    if (s.isEmpty) {
                                      return 'Please enter phone number';
                                    }
                                    return null;
                                  },
                                ),

                                const SizedBox(height: 14),

                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  decoration: _dec(
                                    hint: 'Password',
                                    icon: Icons.lock_outline,
                                    suffix: IconButton(
                                      onPressed: () => setState(() {
                                        _obscurePassword = !_obscurePassword;
                                      }),
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        color: Colors.black45,
                                      ),
                                    ),
                                  ),
                                  validator: (v) {
                                    final s = (v ?? '');
                                    if (s.isEmpty) {
                                      return 'Please enter password';
                                    }
                                    if (s.length < 6) {
                                      return 'Password must be at least 6 characters';
                                    }
                                    return null;
                                  },
                                ),

                                const SizedBox(height: 14),

                                TextFormField(
                                  controller: _confirmPasswordController,
                                  obscureText: _obscureConfirm,
                                  decoration: _dec(
                                    hint: 'Confirm Password',
                                    icon: Icons.lock_reset_outlined,
                                    suffix: IconButton(
                                      onPressed: () => setState(() {
                                        _obscureConfirm = !_obscureConfirm;
                                      }),
                                      icon: Icon(
                                        _obscureConfirm
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        color: Colors.black45,
                                      ),
                                    ),
                                  ),
                                  validator: (v) {
                                    final s = (v ?? '');
                                    if (s.isEmpty) {
                                      return 'Please confirm password';
                                    }
                                    if (s != _passwordController.text) {
                                      return 'Password does not match';
                                    }
                                    return null;
                                  },
                                ),

                                const SizedBox(height: 18),

                                _gradientButton(
                                  text: 'Sign Up',
                                  loading: _registering,
                                  onPressed: _registering ? null : _register,
                                ),

                                const SizedBox(height: 14),

                                // No dependency to login file; just pop back
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Text(
                                      'Already have an account? ',
                                      style: TextStyle(
                                        fontFamily: _font,
                                        color: Colors.black54,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () => Navigator.pop(context),
                                      child: const Text(
                                        'Log In',
                                        style: TextStyle(
                                          fontFamily: _font,
                                          color: Color.fromARGB(255, 169, 17, 157),
                                          fontWeight: FontWeight.w900,
                                          decoration: TextDecoration.underline,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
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

class _RingsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withOpacity(0.35);

    final center = Offset(size.width * 0.5, size.height * 0.15);
    final maxRadius = size.width * 0.75;

    for (double r = 24; r <= maxRadius; r += 18) {
      canvas.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
