import 'package:material_ui/material_ui.dart';

import '../extensions/context_extensions.dart';
import '../theme/app_tokens.dart';

/// Deterministic color-tinted 2-letter monogram tile for products so cashiers
/// recognize items peripherally across Cashier, Cart, and Products screens.
class AppProductAvatar extends StatelessWidget {
  const AppProductAvatar({
    required this.name,
    super.key,
    this.seed,
    this.size = 40,
    this.borderRadius = 12,
  });

  final String name;
  final int? seed;
  final double size;
  final double borderRadius;

  static const List<(Color, Color)> _swatches = <(Color, Color)>[
    (Color(0xFFFEF3C7), Color(0xFF92400E)), // Warm Amber
    (Color(0xFFFFEDD5), Color(0xFF9A3412)), // Soft Terracotta
    (Color(0xFFE0F2FE), Color(0xFF075985)), // Crisp Sky
    (Color(0xFFDCFCE7), Color(0xFF166534)), // Fresh Sage
    (Color(0xFFF3E8FF), Color(0xFF6B21A8)), // Soft Plum
    (Color(0xFFFCE7F3), Color(0xFF9D174D)), // Warm Rose
    (Color(0xFFEAF2FF), Color(0xFF0052CC)), // Swiss Cobalt
    (Color(0xFFF1F5F9), Color(0xFF334155)), // Cool Slate
  ];

  String _initials(String raw) {
    final List<String> words = raw
        .trim()
        .split(RegExp(r'\s+'))
        .where((String w) => w.isNotEmpty)
        .toList(growable: false);
    if (words.isEmpty) return '?';
    if (words.length == 1) {
      final String first = words.first;
      return first.substring(0, first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${words[0][0]}${words[1][0]}'.toUpperCase();
  }

  int _hash(String value) {
    int h = 0;
    for (int i = 0; i < value.length; i++) {
      h = (h * 31 + value.codeUnitAt(i)) & 0x7FFFFFFF;
    }
    return h;
  }

  @override
  Widget build(BuildContext context) {
    final int idx = (seed ?? _hash(name.toLowerCase())).abs() % _swatches.length;
    final (Color bg, Color fg) = _swatches[idx];

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Text(
        _initials(name),
        maxLines: 1,
        style: TextStyle(
          color: fg,
          fontSize: size * 0.33,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
    );
  }
}

/// Clean Apple/Swiss-style pill segmented switcher used across Products tabs
/// and the 2-step Payment Tender method switch.
class AppSegmentedPill<T> extends StatelessWidget {
  const AppSegmentedPill({
    required this.items,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final List<(T, String)> items;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEBEBEF),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: <Widget>[
          for (final (T value, String label) in items)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOut,
                  padding: EdgeInsets.symmetric(
                    horizontal: context.w(6).clamp(4.0, 8.0),
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: value == selected
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    boxShadow: value == selected ? AppShadows.tile : null,
                  ),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: context.sp(13),
                          fontWeight: value == selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: value == selected
                              ? const Color(0xFF0A0A0B)
                              : const Color(0xFF6B7280),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
