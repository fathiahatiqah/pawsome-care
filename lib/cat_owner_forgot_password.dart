import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class CatOwnerForgotPasswordPage extends StatefulWidget {
  const CatOwnerForgotPasswordPage({super.key});

  @override
  State<CatOwnerForgotPasswordPage> createState() =>
      _CatOwnerForgotPasswordPageState();
}

class _CatOwnerForgotPasswordPageState
    extends State<CatOwnerForgotPasswordPage> {
  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);
  static const String _baseUrl = 'http://192.168.100.101/pawsome_care/pawsome_php/';

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _tacController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _sendingTac = false;
  bool _resetting = false;
  bool _tacSent = false;

  bool _obscureNew = true;
  bool _obscureConfirm = true;

  int _resendSeconds = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _emailController.dispose();
    _tacController.dispose();
    _newPasswordController.dispose();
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

  void _startResendCountdown() {
    _timer?.cancel();
    setState(() => _resendSeconds = 60);

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        t.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds -= 1);
      }
    });
  }

  Future<void> _sendTac() async {
    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();
    if (!_looksLikeEmail(email)) {
      _snack('Enter a valid email.');
      return;
    }
    if (_resendSeconds > 0) {
      _snack('Please wait $_resendSeconds seconds before resending.');
      return;
    }

    setState(() => _sendingTac = true);

    try {
      final response = await http.post(
        Uri.parse('${_baseUrl}send_owner_reset_tac.php'),
        body: {'email': email},
      );

      if (response.statusCode != 200) {
        _snack('Failed to connect to the server.');
        return;
      }

      final Map<String, dynamic> data = jsonDecode(response.body);
      if (data['status'] == 'success') {
        setState(() => _tacSent = true);
        _startResendCountdown();
        _snack('TAC sent to $email. Please check inbox/spam.');
      } else {
        _snack(data['message']?.toString() ?? 'Failed to send TAC.');
      }
    } catch (e) {
      _snack('Error: $e');
    } finally {
      if (mounted) setState(() => _sendingTac = false);
    }
  }

  Future<void> _resetPassword() async {
    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();
    final tac = _tacController.text.trim();
    final pass = _newPasswordController.text;
    final confirm = _confirmPasswordController.text;

    if (!_looksLikeEmail(email)) {
      _snack('Enter a valid email.');
      return;
    }
    if (!_tacSent) {
      _snack('Please request TAC first.');
      return;
    }
    if (tac.length != 6 || int.tryParse(tac) == null) {
      _snack('TAC must be 6 digits.');
      return;
    }
    if (pass.length < 6) {
      _snack('New password must be at least 6 characters.');
      return;
    }
    if (pass != confirm) {
      _snack('Password does not match.');
      return;
    }

    setState(() => _resetting = true);

    try {
      final response = await http.post(
        Uri.parse('${_baseUrl}reset_owner_password.php'),
        body: {'email': email, 'tac': tac, 'new_password': pass},
      );

      if (response.statusCode != 200) {
        _snack('Failed to connect to the server.');
        return;
      }

      final Map<String, dynamic> data = jsonDecode(response.body);
      if (data['status'] == 'success') {
        if (!mounted) return;
        _snack('Password reset successful. Please login again.');
        Navigator.pop(context);
      } else {
        _snack(data['message']?.toString() ?? 'Reset failed.');
      }
    } catch (e) {
      _snack('Error: $e');
    } finally {
      if (mounted) setState(() => _resetting = false);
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
        borderSide: const BorderSide(color: _brand, width: 2),
      ),
    );
  }

  // ✅ FIXED gradient button render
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: loading
                  ? [Colors.grey.shade400, Colors.grey.shade500]
                  : const [Color(0xFFFFF3B0), Color(0xFFB79CFF)],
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
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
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
            Positioned(
              top: -30,
              left: -40,
              right: -40,
              height: 220,
              child: IgnorePointer(
                child: CustomPaint(painter: _RingsPainter()),
              ),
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
                                'Reset Password',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: _font,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.black,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Enter your email to receive a TAC, then set a new password.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: _font,
                                  color: Colors.black.withOpacity(0.55),
                                  fontWeight: FontWeight.w600,
                                  height: 1.25,
                                ),
                              ),
                              const SizedBox(height: 18),

                              TextField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                decoration: _dec(
                                  hint: 'Enter email',
                                  icon: Icons.email_outlined,
                                ),
                              ),
                              const SizedBox(height: 12),

                              SizedBox(
                                height: 48,
                                child: OutlinedButton.icon(
                                  onPressed: _sendingTac || _resendSeconds > 0
                                      ? null
                                      : _sendTac,
                                  icon: _sendingTac
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.mark_email_unread_outlined,
                                        ),
                                  label: Text(
                                    _resendSeconds > 0
                                        ? 'Resend TAC in $_resendSeconds s'
                                        : 'Send TAC',
                                    style: const TextStyle(
                                      fontFamily: _font,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: _brand,
                                    side: BorderSide(
                                      color: _brand.withOpacity(0.55),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 14),

                              TextField(
                                controller: _tacController,
                                keyboardType: TextInputType.number,
                                decoration: _dec(
                                  hint: 'TAC (6 digits)',
                                  icon: Icons.verified_outlined,
                                ),
                              ),

                              const SizedBox(height: 14),

                              TextField(
                                controller: _newPasswordController,
                                obscureText: _obscureNew,
                                decoration: _dec(
                                  hint: 'New password',
                                  icon: Icons.lock_outline,
                                  suffix: IconButton(
                                    onPressed: () => setState(() {
                                      _obscureNew = !_obscureNew;
                                    }),
                                    icon: Icon(
                                      _obscureNew
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: Colors.black45,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 14),

                              TextField(
                                controller: _confirmPasswordController,
                                obscureText: _obscureConfirm,
                                decoration: _dec(
                                  hint: 'Confirm new password',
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
                              ),

                              const SizedBox(height: 18),

                              // ✅ FIXED visible gradient button
                              _gradientButton(
                                text: 'Reset Password',
                                loading: _resetting,
                                onPressed: _resetting ? null : _resetPassword,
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
