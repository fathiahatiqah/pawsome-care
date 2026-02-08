import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'add_cat_sitter.dart';

class ManageCatSitter extends StatefulWidget {
  final int ownerId;
  const ManageCatSitter({super.key, required this.ownerId});

  @override
  State<ManageCatSitter> createState() => _ManageCatSitterState();
}

class _ManageCatSitterState extends State<ManageCatSitter> {
  List<Map<String, dynamic>> _sitters = [];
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

  @override
  void initState() {
    super.initState();
    _fetchCatSitters();
  }

  Future<void> _fetchCatSitters() async {
    setState(() => _isLoading = true);

    final String url =
        'http://192.168.100.101/pawsome_care/pawsome_php/get_cat_sitters.php?owner_id=${widget.ownerId}';

    try {
      final response = await http.get(Uri.parse(url));
      print("FETCH RESPONSE: ${response.body}");

      if (response.statusCode == 200 && response.body.isNotEmpty) {
        final data = jsonDecode(response.body);

        if (data['status'] == 'success') {
          setState(() {
            _sitters = List<Map<String, dynamic>>.from(data['data']);
          });
        }
      }
    } catch (e) {
      debugPrint("Fetch error: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteSitter(int assignmentId) async {
    const String url =
        'http://192.168.100.101/pawsome_care/pawsome_php/delete_cat_sitter.php';

    try {
      print("Deleting sitter with assignment_id = $assignmentId");

      final response = await http.post(Uri.parse(url), body: {
        'assignment_id': assignmentId.toString(),
      });

      print("DELETE RESPONSE: ${response.body}");

      if (response.statusCode == 200 && response.body.isNotEmpty) {
        final data = jsonDecode(response.body);

        if (data['status'] == 'success') {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Cat sitter removed successfully.')),
          );
          _fetchCatSitters();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed: ${data['message']}')),
          );
        }
      }
    } catch (e) {
      debugPrint("Delete error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _openAddSitter() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddCatSitter(ownerId: widget.ownerId),
      ),
    );

    if (result == true) _fetchCatSitters();
  }

  @override
  Widget build(BuildContext context) {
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
              colors: [_pastelYellow, _pastelPurple, Colors.white],
              stops: [0.0, 0.55, 1.0],
            ),
          ),
          child: SafeArea(
            child: RefreshIndicator(
              onRefresh: _fetchCatSitters,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                children: [
                  _HeaderBar(
                    title: 'Manage Cat Sitters',
                    onBack: () => Navigator.pop(context),
                    onAdd: _openAddSitter,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Add or remove cat sitters linked to this account.',
                    style: TextStyle(
                      fontFamily: _font,
                      fontSize: 12.8,
                      fontWeight: FontWeight.w800,
                      color: Colors.black.withOpacity(0.55),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_isLoading && _sitters.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 70),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_sitters.isEmpty)
                    const _EmptyState(
                      icon: Icons.group_off_rounded,
                      title: 'No cat sitters yet',
                      subtitle: 'Tap the + button to add a cat sitter using their User ID.',
                    )
                  else
                    ..._sitters.map((sitter) {
                      final name = (sitter['username'] ?? 'Unknown').toString();
                      final email = (sitter['email'] ?? 'N/A').toString();
                      final phone = (sitter['phone'] ?? 'N/A').toString();
                      final profileId = (sitter['sitter_id'] ?? 'N/A').toString();

                      final raw = sitter['assignment_id'];
                      final id = int.tryParse(raw.toString());

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _SitterCard(
                          title: name,
                          rows: [
                            _InfoRow(label: 'Email', value: email),
                            _InfoRow(label: 'Phone', value: phone),
                            _InfoRow(label: 'Profile ID', value: profileId),
                          ],
                          onDelete: id == null ? null : () => _deleteSitter(id),
                        ),
                      );
                    }),
                  if (_isLoading && _sitters.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    const Center(child: CircularProgressIndicator()),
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

class _HeaderBar extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  final VoidCallback onAdd;

  const _HeaderBar({
    required this.title,
    required this.onBack,
    required this.onAdd,
  });

  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);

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
        InkWell(
          onTap: onAdd,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFD9CCFF), Color(0xFFFFF3B0)],
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: _brand.withOpacity(0.18),
                  blurRadius: 14,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: const Icon(Icons.add_rounded, color: Colors.black87),
          ),
        ),
      ],
    );
  }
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

class _SitterCard extends StatelessWidget {
  final String title;
  final List<_InfoRow> rows;
  final VoidCallback? onDelete;

  const _SitterCard({
    required this.title,
    required this.rows,
    required this.onDelete,
  });

  static const Color _brand = Color.fromARGB(255, 169, 17, 157);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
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
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _ActionIcon(
                icon: Icons.delete_rounded,
                danger: true,
                onTap: onDelete,
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...rows.map((r) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: r,
              )),
        ],
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final bool danger;

  const _ActionIcon({
    required this.icon,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = danger ? Colors.red.withOpacity(0.10) : Colors.black.withOpacity(0.06);
    final fg = danger ? Colors.red : const Color(0xFF1A1A1A);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: fg),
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
