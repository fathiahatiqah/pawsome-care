import 'package:flutter/material.dart';

import 'cat_profile.dart';

class ViewClientInfo extends StatelessWidget {
  final Map<String, dynamic> owner;
  final List<Map<String, dynamic>> cats;

  const ViewClientInfo({
    super.key,
    required this.owner,
    required this.cats,
  });

  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);
  static const Color _pastelYellow = Color(0xFFFFF3B0);
  static const Color _pastelPurple = Color(0xFFD9CCFF);

  /// Host for image loading.
  ///
  /// - Android emulator default: 
  /// - Physical device: pass --dart-define=API_HOST=<LAN_IP>
  static const String _host =
      String.fromEnvironment('API_HOST', defaultValue: '192.168.100.101');

  static const String _uploadsRoot = 'http://$_host/pawsome_care/uploads/';
  static const String _legacyPhpUploadsRoot =
      'http://$_host/pawsome_care/pawsome_php/uploads/';

  static List<String> _candidateCatImageUrls(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return const [];

    final out = <String>[];
    void add(String url) {
      final u = url.trim();
      if (u.isEmpty) return;
      // helps with spaces/special chars in filenames
      final encoded = Uri.encodeFull(u);
      if (!out.contains(encoded)) out.add(encoded);
    }

    String lastSegment(String path) {
      final parts = path.split('/').where((p) => p.trim().isNotEmpty).toList();
      return parts.isEmpty ? '' : parts.last;
    }

    // If DB already stores a full URL, keep it AND try rebuilding with the
    // current host (useful when switching between emulator and real device).
    if (s.startsWith('http://') || s.startsWith('https://')) {
      add(s);
      try {
        final uri = Uri.parse(s);
        final fname = lastSegment(uri.path);
        if (fname.isNotEmpty) {
          add(_uploadsRoot + fname);
          add(_legacyPhpUploadsRoot + fname);
        }
      } catch (_) {}
      return out;
    }

    // Legacy DB: "uploads/filename.jpg" (could be in either folder depending on migration)
    if (s.startsWith('uploads/')) {
      final fname = s.replaceFirst('uploads/', '');
      add(_uploadsRoot + fname);
      add(_legacyPhpUploadsRoot + fname);
      return out;
    }

    // Any other path containing /uploads/
    if (s.contains('/uploads/')) {
      final fname = lastSegment(s);
      add(_uploadsRoot + fname);
      add(_legacyPhpUploadsRoot + fname);
      return out;
    }

    // New DB: store filename only
    add(_uploadsRoot + s);
    add(_legacyPhpUploadsRoot + s);
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final ownerName = (owner['owner_name'] ?? 'Unknown').toString();
    final ownerEmail = (owner['owner_email'] ?? 'Unknown').toString();
    final ownerPhone = (owner['owner_phone'] ?? 'Unknown').toString();
    final ownerAddress = (owner['owner_address'] ?? '').toString();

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
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              children: [
                _TopBar(
                  title: 'Client Information',
                  onBack: () => Navigator.pop(context),
                ),
                const SizedBox(height: 14),

                _SectionTitle(
                  icon: Icons.badge_rounded,
                  title: "Client's Profile",
                ),
                const SizedBox(height: 10),
                _InfoCard(
                  children: [
                    _InfoLine(
                      icon: Icons.person_rounded,
                      label: 'Name',
                      value: ownerName,
                    ),
                    _InfoLine(
                      icon: Icons.email_rounded,
                      label: 'Email',
                      value: ownerEmail,
                    ),
                    _InfoLine(
                      icon: Icons.phone_rounded,
                      label: 'Phone',
                      value: ownerPhone,
                    ),
                    if (ownerAddress.trim().isNotEmpty)
                      _InfoLine(
                        icon: Icons.location_on_rounded,
                        label: 'Address',
                        value: ownerAddress,
                        multiline: true,
                      ),
                  ],
                ),

                const SizedBox(height: 18),

                _SectionTitle(
                  icon: Icons.pets_rounded,
                  title: "Cat's Owned",
                  trailing: _Pill(text: '${cats.length} cat(s)'),
                ),
                const SizedBox(height: 10),

                if (cats.isEmpty)
                  const _EmptyState(
                    icon: Icons.pets_outlined,
                    title: 'No cats found',
                    subtitle: 'This client has not added any cats yet.',
                  )
                else
                  SizedBox(
                    height: (MediaQuery.of(context).size.height * 0.44)
                        .clamp(320.0, 380.0)
                        .toDouble(),
                    child: PageView.builder(
                      controller: PageController(viewportFraction: 0.88),
                      itemCount: cats.length,
                      itemBuilder: (context, index) {
                        final cat = cats[index];
                        final catName = (cat['cat_name'] ?? 'Unknown Cat').toString();
                        final catAge = (cat['age'] ?? 'N/A').toString();
                        final catBreed = (cat['breed'] ?? 'N/A').toString();
                        final imgRaw = (cat['cat_image'] ?? '').toString();
                        final imgUrls = ViewClientInfo._candidateCatImageUrls(imgRaw);

                        return Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: _CatCard(
                            name: catName,
                            age: catAge,
                            breed: catBreed,
                            imageUrls: imgUrls,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CatProfile(catProfile: cat),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
              ],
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
              Icon(Icons.info_rounded, color: _brand, size: 18),
              SizedBox(width: 6),
              Text(
                'Details',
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

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget? trailing;

  const _SectionTitle({required this.icon, required this.title, this.trailing});

  static const String _font = 'VarelaRound';

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.black.withOpacity(0.55)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: _font,
              fontSize: 15.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;

  const _Pill({required this.text});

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
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: _font,
          fontWeight: FontWeight.w900,
          fontSize: 12.5,
          color: _brand,
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;

  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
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
      child: Column(
        children: children
            .expand((w) => [w, const SizedBox(height: 10)])
            .toList()
          ..removeLast(),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool multiline;

  const _InfoLine({
    required this.icon,
    required this.label,
    required this.value,
    this.multiline = false,
  });

  static const String _font = 'VarelaRound';

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment:
          multiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 18, color: Colors.black.withOpacity(0.45)),
        const SizedBox(width: 10),
        SizedBox(
          width: 70,
          child: Text(
            '$label:',
            style: TextStyle(
              fontFamily: _font,
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: Colors.black.withOpacity(0.60),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            maxLines: multiline ? 4 : 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: _font,
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: Colors.black,
            ),
          ),
        ),
      ],
    );
  }
}

class _CatCard extends StatelessWidget {
  final String name;
  final String age;
  final String breed;
  final List<String> imageUrls;
  final VoidCallback onTap;

  const _CatCard({
    required this.name,
    required this.age,
    required this.breed,
    required this.imageUrls,
    required this.onTap,
  });

  static const String _font = 'VarelaRound';
  static const Color _brand = Color.fromARGB(255, 169, 17, 157);

  @override
  Widget build(BuildContext context) {
    final urls = imageUrls
        .map((u) => u.trim())
        .where((u) => u.isNotEmpty)
        .toList(growable: false);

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
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: urls.isNotEmpty
                        ? _FallbackNetworkImage(
                            urls: urls,
                            fit: BoxFit.cover,
                            fallback: _imageFallback(),
                          )
                        : _imageFallback(),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: _font,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _MetaPill(icon: Icons.cake_rounded, text: 'Age: $age'),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MetaPill(
                        icon: Icons.category_rounded,
                        text: breed,
                        expanded: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _brand.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: _brand.withOpacity(0.22)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.visibility_rounded, size: 16, color: _brand),
                          SizedBox(width: 6),
                          Text(
                            'View Profile',
                            style: TextStyle(
                              fontFamily: _font,
                              fontWeight: FontWeight.w900,
                              fontSize: 12.5,
                              color: _brand,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.chevron_right_rounded,
                        color: Colors.black.withOpacity(0.45)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _imageFallback() {
    return Container(
      color: Colors.grey.shade200,
      child: Center(
        child: Icon(Icons.pets_rounded, size: 48, color: Colors.black.withOpacity(0.35)),
      ),
    );
  }
}

/// Tries a list of URLs in order.
///
/// Useful when the DB contains mixed formats (absolute URL, filename, or legacy paths),

class _FallbackNetworkImage extends StatefulWidget {
  final List<String> urls;
  final BoxFit fit;
  final Widget fallback;

  const _FallbackNetworkImage({
    required this.urls,
    required this.fallback,
    this.fit = BoxFit.cover,
  });

  @override
  State<_FallbackNetworkImage> createState() => _FallbackNetworkImageState();
}

class _FallbackNetworkImageState extends State<_FallbackNetworkImage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final urls = widget.urls
        .map((u) => u.trim())
        .where((u) => u.isNotEmpty)
        .toList(growable: false);
    if (urls.isEmpty) return widget.fallback;

    // Clamp index in case urls list changes between rebuilds.
    if (_index >= urls.length) _index = urls.length - 1;
    final url = urls[_index];

    return Image.network(
      url,
      fit: widget.fit,
      errorBuilder: (_, __, ___) {
        if (_index < urls.length - 1) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _index++);
          });
        }
        return widget.fallback;
      },
    );
  }
}

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool expanded;

  const _MetaPill({
    required this.icon,
    required this.text,
    this.expanded = false,
  });

  static const String _font = 'VarelaRound';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.05),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Row(
        mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.black.withOpacity(0.55)),
          const SizedBox(width: 6),
          if (expanded)
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: _font,
                  fontWeight: FontWeight.w900,
                  fontSize: 12.5,
                  color: Colors.black.withOpacity(0.70),
                ),
              ),
            )
          else
            Text(
              text,
              style: TextStyle(
                fontFamily: _font,
                fontWeight: FontWeight.w900,
                fontSize: 12.5,
                color: Colors.black.withOpacity(0.70),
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

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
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
        ],
      ),
    );
  }
}
