import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'api_service.dart';
import 'cat_sitter_profile.dart';
import 'cat_sitter_dashboard.dart';
import 'register_cat_sitter.dart';

class CatSitterLoginPage extends StatefulWidget {
  const CatSitterLoginPage({super.key});

  @override
  State<CatSitterLoginPage> createState() => _CatSitterLoginPageState();
}

class _CatSitterLoginPageState extends State<CatSitterLoginPage> {
  static const String _font = 'VarelaRound';

  // Pastel yellow + pastel purple
  static const LinearGradient _bg = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFF3B0), // pastel yellow
      Color(0xFFD9CCFF), // pastel purple
      Color(0xFFFFFFFF),
    ],
    stops: [0.0, 0.55, 1.0],
  );

  static const String _loginUrl =
      'http://192.168.100.101/pawsome_care/pawsome_php/cat_sitter_login.php';

  static const String _googleAsset = 'assets/google.png';

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscure = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _snack('Please enter email and password');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final res = await http.post(
        Uri.parse(_loginUrl),
        // keep backend compatibility (uses the same key "username")
        body: {'username': email, 'password': password},
      );

      if (res.statusCode != 200 || res.body.isEmpty) {
        _snack('Server connection failed');
        return;
      }

      final Map<String, dynamic> data = json.decode(res.body);
      if (data['status'] != 'success') {
        _snack(data['message']?.toString() ?? 'Login failed');
        return;
      }

      final role = (data['role'] ?? '').toString();
      if (role != 'cat_sitter') {
        _snack('This account is not a cat sitter');
        return;
      }

      final sitterId = (data['sitter_id'] is int)
          ? data['sitter_id'] as int
          : int.tryParse(data['sitter_id'].toString()) ?? 0;

      if (sitterId <= 0) {
        _snack('Sitter profile not found');
        return;
      }

      // ✅ Gate: cat sitter must complete profile before accessing dashboard
      final profileRes = await ApiService.getJson(
        "get_sitter_profile_details.php?sitter_id=$sitterId",
      );

      if (profileRes is! Map || profileRes['status'] != 'success') {
        _snack('Failed to verify profile status. Please try again.');
        return;
      }

      final dataMap = profileRes['data'] is Map
          ? Map<String, dynamic>.from(profileRes['data'])
          : <String, dynamic>{};

      final fullName = (dataMap['full_name'] ?? '').toString().trim();
      final ic = (dataMap['ic_number'] ?? '').toString().trim();
      final icFront = (dataMap['ic_front_image'] ?? '').toString().trim();
      final icBack = (dataMap['ic_back_image'] ?? '').toString().trim();
      final exp = (dataMap['experience'] ?? '').toString().trim();

      final isComplete =
          fullName.isNotEmpty &&
          ic.isNotEmpty &&
          icFront.isNotEmpty &&
          icBack.isNotEmpty &&
          exp.isNotEmpty;

      if (!isComplete) {
        // Stop loading before opening the completion screen
        if (mounted) setState(() => _isLoading = false);
        if (!mounted) return;

        _snack('Please complete your profile information first.');

        final done = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => CatSitterProfilePage(
              sitterId: sitterId,
              requireCompletion: true,
            ),
          ),
        );

        if (done == true && mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => CatSitterDashboard(sitterId: sitterId),
            ),
          );
        }
        return;
      }

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CatSitterDashboard(sitterId: sitterId),
        ),
      );
    } catch (e) {
      _snack('Error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
        borderSide: const BorderSide(color: Colors.black87, width: 2),
      ),
    );
  }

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
            gradient: loading
                ? LinearGradient(colors: [Colors.grey.shade400, Colors.grey.shade500])
                : const LinearGradient(
                    colors: [Color(0xFFFFF3B0), Color(0xFFD9CCFF)],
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
    final base = Theme.of(context);
    final themed = base.copyWith(textTheme: base.textTheme.apply(fontFamily: _font));

    return Theme(
      data: themed,
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: Container(decoration: const BoxDecoration(gradient: _bg)),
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
                        icon: const Icon(Icons.arrow_back_ios_new_rounded,
                            size: 16, color: Colors.black87),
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
                              const Text(
                                'Welcome Back',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: _font,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Ready to start caring?\nYour assigned tasks are here.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: _font,
                                  fontSize: 13,
                                  color: Colors.black.withOpacity(0.62),
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 18),

                              Center(
                                child: SizedBox(
                                  height: 76,
                                  width: 76,
                                  child: Image.asset(
                                    'assets/applogo.png',
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),

                              TextField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                decoration: _dec(hint: 'Email', icon: Icons.mail_rounded),
                              ),
                              const SizedBox(height: 14),
                              TextField(
                                controller: _passwordController,
                                obscureText: _obscure,
                                decoration: _dec(
                                  hint: 'Password',
                                  icon: Icons.lock_rounded,
                                  suffix: IconButton(
                                    onPressed: () => setState(() => _obscure = !_obscure),
                                    icon: Icon(
                                      _obscure
                                          ? Icons.visibility_off_rounded
                                          : Icons.visibility_rounded,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),

                              _gradientButton(
                                text: 'Sign In',
                                loading: _isLoading,
                                onPressed: _isLoading ? null : _login,
                              ),
                              const SizedBox(height: 14),

                              // Google button (placeholder)
                              SizedBox(
                                height: 52,
                                child: OutlinedButton(
                                  onPressed: () => _snack('Fill your Google email above'),
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(color: Colors.grey.shade300),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    backgroundColor: Colors.white,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Image.asset(_googleAsset, height: 22, width: 22),
                                      const SizedBox(width: 10),
                                      const Text(
                                        'Continue with Google',
                                        style: TextStyle(
                                          fontFamily: _font,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),

                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'New sitter? ',
                                    style: TextStyle(
                                      fontFamily: _font,
                                      color: Colors.black.withOpacity(0.68),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => const RegisterCatSitter(),
                                        ),
                                      );
                                    },
                                    child: const Text(
                                      'Create account',
                                      style: TextStyle(
                                        fontFamily: _font,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.black87,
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
    final paint1 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..color = const Color(0xFFD9CCFF).withOpacity(0.28);

    final paint2 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..color = const Color(0xFFFFF3B0).withOpacity(0.34);

    canvas.drawCircle(Offset(size.width * 0.22, size.height * 0.22), 90, paint1);
    canvas.drawCircle(Offset(size.width * 0.68, size.height * 0.10), 70, paint2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
