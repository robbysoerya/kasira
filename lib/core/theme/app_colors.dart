import 'package:material_ui/material_ui.dart';

/// "Swiss Ink & Cobalt" color palette — razor-sharp neutrals, stark ink
/// primary actions, and electric cobalt accents (Stripe Terminal / Apple Pay
/// precision).
abstract final class AppColors {
  // Neutral canvas & elevated surfaces
  static const Color background = Color(0xFFF5F5F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSecondary = Color(0xFFEBEBEF);
  static const Color surfaceTertiary = Color(0xFFE2E2E8);
  static const Color border = Color(0xFFE5E5EA);
  static const Color borderStrong = Color(0xFFD1D1D6);
  static const Color divider = Color(0xFFECECF0);

  // Stark Ink (primary CTA, active tabs, cart dock)
  static const Color ink = Color(0xFF0A0A0B);
  static const Color inkMuted = Color(0xFF3A3A40);

  // Electric Cobalt accent (selection rings, active counts, interactive links)
  static const Color primary = Color(0xFF0066FF);
  static const Color primaryHover = Color(0xFF0052CC);
  static const Color primarySoft = Color(0xFFEAF2FF);
  static const Color primaryBorder = Color(0xFFBFDBFE);

  // Semantic accents + soft tonal containers
  static const Color success = Color(0xFF15803D);
  static const Color successSoft = Color(0xFFECFDF3);
  static const Color successBorder = Color(0xFFBBF7D0);

  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFFFBEB);
  static const Color warningBorder = Color(0xFFFDE68A);

  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color dangerBorder = Color(0xFFFECACA);

  static const Color qris = Color(0xFF0066FF);
  static const Color qrisSoft = Color(0xFFEAF2FF);
  static const Color qrisBorder = Color(0xFFBFDBFE);

  // Text hierarchy
  static const Color textPrimary = Color(0xFF0A0A0B);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textTertiary = Color(0xFF9CA3AF);
}
