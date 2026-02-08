import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AddCatSitter extends StatefulWidget {
  final int ownerId;
  const AddCatSitter({super.key, required this.ownerId});

  @override
  State<AddCatSitter> createState() => _AddCatSitterState();
}

class _AddCatSitterState extends State<AddCatSitter> {
  final TextEditingController _sitterIdController = TextEditingController();
  Map<String, dynamic>? _sitter;
  bool _isLoading = false;

  // UI theme (match dashboard / reminders)
  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg, style: const TextStyle(fontFamily: _font))),
    );
  }

  Future<void> _searchSitter() async {
    final sitterId = _sitterIdController.text.trim(); // this is users.id
    if (sitterId.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Enter sitter ID')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('http://192.168.100.101/pawsome_care/pawsome_php/search_cat_sitter.php'),
        body: {'sitter_id': sitterId},
      );

      if (response.body.isEmpty) {
        throw Exception("Empty response from server");
      }

      final data = jsonDecode(response.body);

      debugPrint("SEARCH RESPONSE: ${response.body}");

      if (data['status'] == 'success') {
        setState(() => _sitter = data['data']);
      } else {
        setState(() => _sitter = null);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'])),
        );
      }
    } catch (e) {
      debugPrint("Search error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Search error: $e')),
      );
    }

    setState(() => _isLoading = false);
  }

  Future<void> _addSitter() async {
    if (_sitter == null) return;

    // sitter_profile_id is cat_sitters.id → matches cat_owner_sitter_assignment.sitter_id
    final body = {
      'owner_id': widget.ownerId.toString(),
      'sitter_id': _sitter!['sitter_profile_id'].toString(),
    };

    try {
      final response = await http.post(
        Uri.parse('http://192.168.100.101/pawsome_care/pawsome_php/add_cat_sitter.php'),
        body: body,
      );

      debugPrint("ADD RESPONSE: ${response.body}");

      if (response.body.isEmpty) {
        throw Exception("Empty server response");
      }

      final data = jsonDecode(response.body);

      if (data['status'] == 'success') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cat sitter added!')),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? 'Failed to add sitter')),
        );
      }
    } catch (e) {
      debugPrint("Add error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Add error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme.apply(fontFamily: _font),
      ),
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Container(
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
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                children: [
                  _SimpleTopBar(
                    title: 'Add Cat Sitter',
                    onBack: () => Navigator.pop(context),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Enter the cat sitter User ID to search, then add them to the sitter list.',
                    style: TextStyle(
                      fontFamily: _font,
                      fontSize: 12.8,
                      fontWeight: FontWeight.w800,
                      color: Colors.black.withOpacity(0.55),
                    ),
                  ),
                  const SizedBox(height: 14),

                  _GlassCard(
                    child: Column(
                      children: [
                        TextField(
                          controller: _sitterIdController,
                          keyboardType: TextInputType.number,
                          decoration: _inputDec(
                            label: 'Cat Sitter User ID',
                            hint: 'Example: 12',
                            icon: Icons.badge_outlined,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _GradientButton(
                          icon: Icons.search_rounded,
                          text: 'Search Sitter',
                          onTap: _isLoading ? null : _searchSitter,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Center(child: CircularProgressIndicator()),
                    ),

                  if (!_isLoading && _sitter == null)
                    const _EmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'No sitter selected',
                      subtitle: 'Search by User ID to view sitter details.',
                    ),

                  if (_sitter != null) ...[
                    _GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  color: _brand.withOpacity(0.10),
                                ),
                                child: const Icon(Icons.person_rounded, color: Color(0xFF1A1A1A)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  (_sitter!['username'] ?? 'Unknown').toString(),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: _font,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _InfoRow(label: 'Email', value: (_sitter!['email'] ?? 'N/A').toString()),
                          const SizedBox(height: 6),
                          _InfoRow(label: 'Phone', value: (_sitter!['phone'] ?? 'N/A').toString()),
                          const SizedBox(height: 6),
                          _InfoRow(
                            label: 'Profile ID',
                            value: (_sitter!['sitter_profile_id'] ?? 'N/A').toString(),
                          ),
                          const SizedBox(height: 14),
                          _GradientButton(
                            icon: Icons.add_rounded,
                            text: 'Add This Cat Sitter',
                            onTap: _isLoading ? null : _addSitter,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SimpleTopBar extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  const _SimpleTopBar({required this.title, required this.onBack});

  static const String _font = 'VarelaRound';

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: onBack,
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
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: _font,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Colors.black87,
            ),
          ),
        ),
      ],
    );
  }
}

class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.94),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _GradientButton extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  const _GradientButton({
    required this.icon,
    required this.text,
    required this.onTap,
  });

  static const String _font = 'VarelaRound';

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          gradient: disabled
              ? null
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFD9CCFF), Color(0xFFFFF3B0)],
                ),
          color: disabled ? Colors.black.withOpacity(0.10) : null,
          borderRadius: BorderRadius.circular(18),
          boxShadow: disabled
              ? []
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.10),
                    blurRadius: 16,
                    offset: const Offset(0, 10),
                  )
                ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.black87),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                text,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: _font,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: Colors.black87,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

InputDecoration _inputDec({
  required String label,
  required String hint,
  required IconData icon,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: Icon(icon),
    filled: true,
    fillColor: Colors.white.withOpacity(0.88),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: Colors.black.withOpacity(0.18), width: 1.2),
    ),
    labelStyle: const TextStyle(fontFamily: _AddCatSitterState._font, fontWeight: FontWeight.w900),
    hintStyle: TextStyle(
      fontFamily: _AddCatSitterState._font,
      fontWeight: FontWeight.w800,
      color: Colors.black.withOpacity(0.45),
    ),
  );
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  static const String _font = 'VarelaRound';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withOpacity(0.06),
            ),
            child: Icon(icon, color: Colors.black87),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: _font,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: _font,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.black.withOpacity(0.55),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            '$label:',
            style: TextStyle(
              fontFamily: _AddCatSitterState._font,
              fontSize: 12.8,
              fontWeight: FontWeight.w900,
              color: Colors.black.withOpacity(0.70),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontFamily: _AddCatSitterState._font,
              fontSize: 12.8,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1A1A1A),
            ),
          ),
        ),
      ],
    );
  }
}
