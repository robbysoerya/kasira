import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Vector **Kasira — Swiss Receipt Monogram** brand mark rendered natively via
/// [CustomPainter], matching the Android Adaptive Launcher Icon and Android 12+
/// Splash Screen pixel-for-pixel.
class KasiraBrandMark extends StatelessWidget {
  const KasiraBrandMark({
    super.key,
    this.size = 60,
    this.borderRadius,
  });

  final double size;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    final double radius = borderRadius ?? (size * 0.25);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: const CustomPaint(
          painter: _KasiraReceiptPainter(),
        ),
      ),
    );
  }
}

class _KasiraReceiptPainter extends CustomPainter {
  const _KasiraReceiptPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Stark Ink obsidian background
    final Paint bgPaint = Paint()..color = AppColors.ink;
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Map the 108x108 icon viewport onto the widget size with subtle zoom
    // matching the Android squircle badge framing.
    canvas.save();
    final double scale = (size.width / 108.0) * 1.24;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale, scale);
    canvas.translate(-54, -54);

    // Swiss White notched thermal receipt slip
    final Path receipt = Path()
      ..moveTo(37, 25)
      ..lineTo(71, 25)
      ..arcToPoint(const Offset(76, 30), radius: const Radius.circular(5))
      ..lineTo(76, 77.5)
      ..lineTo(68.67, 83)
      ..lineTo(61.33, 77.5)
      ..lineTo(54, 83)
      ..lineTo(46.67, 77.5)
      ..lineTo(39.33, 83)
      ..lineTo(32, 77.5)
      ..lineTo(32, 30)
      ..arcToPoint(const Offset(37, 25), radius: const Radius.circular(5))
      ..close();
    canvas.drawPath(receipt, Paint()..color = Colors.white);

    // Bold geometric Swiss 'K' monogram in Stark Ink
    final Path kGlyph = Path()
      ..moveTo(41.5, 34.5)
      ..lineTo(47.5, 34.5)
      ..lineTo(47.5, 47.2)
      ..lineTo(59.6, 34.5)
      ..lineTo(67.2, 34.5)
      ..lineTo(54.8, 47.8)
      ..lineTo(67.8, 62.5)
      ..lineTo(60.1, 62.5)
      ..lineTo(50.4, 51.2)
      ..lineTo(47.5, 54.2)
      ..lineTo(47.5, 62.5)
      ..lineTo(41.5, 62.5)
      ..close();
    canvas.drawPath(kGlyph, Paint()..color = AppColors.ink);

    // Electric Cobalt total bar + sync pulse dot
    final Paint cobaltPaint = Paint()..color = AppColors.primary;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(41.5, 67.5, 17.5, 4.5),
        const Radius.circular(2.25),
      ),
      cobaltPaint,
    );
    canvas.drawCircle(const Offset(64.25, 69.75), 2.25, cobaltPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
