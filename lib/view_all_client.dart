import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'view_client_info.dart';

class ViewAllClient extends StatefulWidget {
  final int sitterId;

  const ViewAllClient({super.key, required this.sitterId});

  @override
  State<ViewAllClient> createState() => _ViewAllClientState();
}

class _ViewAllClientState extends State<ViewAllClient> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _clients = [];
  final Map<int, List<Map<String, dynamic>>> _groupedCats = {}; // owner_id → cats

  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  @override
  void initState() {
    super.initState();
    _fetchClients();
  }

  Future<void> _fetchClients() async {
    final url =
        "http://192.168.100.101/pawsome_care/pawsome_php/get_assigned_clients.php?sitter_id=${widget.sitterId}";

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await http.get(Uri.parse(url));
      final data = json.decode(response.body);

      if (data is Map && data['status'] == 'success') {
        final List<dynamic> rawList = (data['data'] as List?) ?? [];

        _clients = rawList.map((e) => Map<String, dynamic>.from(e)).toList();

        _groupedCats
          ..clear()
          ..addEntries(_buildGroupedCats(_clients).entries);

        setState(() => _isLoading = false);
      } else {
        setState(() {
          _error = (data is Map ? data['message'] : null)?.toString() ??
              'Failed to load clients.';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = "Error: $e";
        _isLoading = false;
      });
    }
  }

  Map<int, List<Map<String, dynamic>>> _buildGroupedCats(
    List<Map<String, dynamic>> items,
  ) {
    final Map<int, List<Map<String, dynamic>>> grouped = {};
    for (final row in items) {
      final ownerId = int.tryParse(row['owner_id']?.toString() ?? '') ?? 0;
      if (ownerId == 0) continue;
      grouped.putIfAbsent(ownerId, () => []);
      grouped[ownerId]!.add(row);
    }
    return grouped;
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
              onRefresh: _fetchClients,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                children: [
                  _TopBar(
                    title: 'Assigned Clients',
                    onBack: () => Navigator.pop(context),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'View owners and their cats assigned to this sitter.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.black.withOpacity(0.55),
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.only(top: 40),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_error != null)
                    _EmptyState(
                      icon: Icons.error_outline_rounded,
                      title: 'Unable to load clients',
                      subtitle: _error!,
                      actionText: 'Retry',
                      onAction: _fetchClients,
                    )
                  else if (_groupedCats.isEmpty)
                    const _EmptyState(
                      icon: Icons.people_alt_outlined,
                      title: 'No assigned clients found',
                      subtitle: 'Assigned owners will appear here.',
                    )
                  else
                    ..._groupedCats.keys.map((ownerId) {
                      final ownerCats = _groupedCats[ownerId] ?? [];
                      // Ensure correct typing (prevents Map<dynamic,dynamic> → Map<String,dynamic> mismatch)
                      final Map<String, dynamic> owner =
                          ownerCats.isNotEmpty ? ownerCats.first : <String, dynamic>{};

                      final ownerName =
                          (owner['owner_name'] ?? 'Unknown').toString();
                      final ownerEmail =
                          (owner['owner_email'] ?? '-').toString();
                      final catsCount = ownerCats.length;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _ClientCard(
                          ownerName: ownerName,
                          ownerEmail: ownerEmail,
                          catsCount: catsCount,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ViewClientInfo(
                                  owner: owner,
                                  cats: ownerCats,
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String title;
  final VoidCallback onBack;

  const _TopBar({required this.title, required this.onBack});

  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onBack,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.75),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.black.withOpacity(0.06)),
            ),
            child: const Icon(Icons.arrow_back_rounded),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: _font,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: Colors.black,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.78),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.black.withOpacity(0.06)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.group_rounded, color: _brand, size: 18),
              SizedBox(width: 6),
              Text(
                'Clients',
                style: TextStyle(
                  fontFamily: _font,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ClientCard extends StatelessWidget {
  final String ownerName;
  final String ownerEmail;
  final int catsCount;
  final VoidCallback onTap;

  const _ClientCard({
    required this.ownerName,
    required this.ownerEmail,
    required this.catsCount,
    required this.onTap,
  });

  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.80),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black.withOpacity(0.06)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 14,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        _brand.withOpacity(0.20),
                        _brand.withOpacity(0.08),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _brand.withOpacity(0.25)),
                  ),
                  child: const Icon(Icons.person_rounded, color: _brand),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ownerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: _font,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ownerEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: _font,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.black.withOpacity(0.55),
                        ),
                      ),
                      const SizedBox(height: 10),
                      _Badge(
                        icon: Icons.pets_rounded,
                        text: '$catsCount cat(s)',
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Icon(Icons.chevron_right_rounded,
                    color: Colors.black.withOpacity(0.45)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Badge({required this.icon, required this.text});

  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _brand.withOpacity(0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _brand.withOpacity(0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: _brand),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w900,
              fontSize: 12.5,
              color: _brand,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionText;
  final VoidCallback? onAction;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionText,
    this.onAction,
  });

  static const String _font = 'VarelaRound';

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.78),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: Colors.black.withOpacity(0.40)),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: _font,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: _font,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Colors.black.withOpacity(0.55),
            ),
          ),
          if (actionText != null && onAction != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 169, 17, 157),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                child: Text(
                  actionText!,
                  style: const TextStyle(
                    fontFamily: _font,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
