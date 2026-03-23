import 'package:flutter/material.dart';

/// Tokens de color fijos — usar como const directamente.
class ChapaColors extends ThemeExtension<ChapaColors> {
  // Brand (instancia — cambia según tema)
  final Color primary;
  final Color primaryDark;
  final Color primaryLight;

  const ChapaColors({
    required this.primary,
    required this.primaryDark,
    required this.primaryLight,
  });

  // ── Neutros (static const) ──────────────────────────────
  static const background   = Color(0xFFF8FAFC);
  static const surface      = Color(0xFFFFFFFF);
  static const border       = Color(0xFFF1F5F9);
  static const borderMid    = Color(0xFFE2E8F0);
  static const borderStrong = Color(0xFFCBD5E1);

  // ── Texto ───────────────────────────────────────────────
  static const textPrimary   = Color(0xFF1E293B);
  static const textSecondary = Color(0xFF64748B);
  static const textMuted     = Color(0xFF94A3B8);

  // ── Semánticos ──────────────────────────────────────────
  static const success       = Color(0xFF16A34A);
  static const successLight  = Color(0xFFF0FDF4);
  static const successBorder = Color(0xFF86EFAC);

  static const warning       = Color(0xFFD97706);
  static const warningLight  = Color(0xFFFFF7ED);
  static const warningBorder = Color(0xFFFED7AA);

  static const error         = Color(0xFFDC2626);
  static const errorLight    = Color(0xFFFFF5F5);
  static const errorBorder   = Color(0xFFFECACA);

  static const info          = Color(0xFF0EA5E9);
  static const infoLight     = Color(0xFFE0F2FE);

  // ── Estado de jobs ──────────────────────────────────────
  static const statusPending    = Color(0xFF94A3B8);
  static const statusAssigned   = Color(0xFF0EA5E9);
  static const statusInProgress = Color(0xFFD97706);
  static const statusCompleted  = Color(0xFF16A34A);
  static const statusPaid       = Color(0xFF7C3AED);

  // ── Default brand: Acero (gris azulado industrial) ──────
  static const defaultTheme = ChapaColors(
    primary:      Color(0xFF334155),
    primaryDark:  Color(0xFF1E293B),
    primaryLight: Color(0xFFF1F5F9),
  );

  @override
  ChapaColors copyWith({Color? primary, Color? primaryDark, Color? primaryLight}) {
    return ChapaColors(
      primary:      primary ?? this.primary,
      primaryDark:  primaryDark ?? this.primaryDark,
      primaryLight: primaryLight ?? this.primaryLight,
    );
  }

  @override
  ChapaColors lerp(ChapaColors? other, double t) {
    if (other == null) return this;
    return ChapaColors(
      primary:      Color.lerp(primary, other.primary, t)!,
      primaryDark:  Color.lerp(primaryDark, other.primaryDark, t)!,
      primaryLight: Color.lerp(primaryLight, other.primaryLight, t)!,
    );
  }

  static ThemeData buildTheme(ChapaColors colors) {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: ChapaColors.background,
      colorScheme: ColorScheme.fromSeed(seedColor: colors.primary),
      extensions: [colors],
    );
  }
}
