import 'package:material_ui/material_ui.dart';

class TradeColors {
  TradeColors._();

  // Brand & accents — editorial finance palette (inspired by midnight teal & emerald)
  static const Color accent = Color(0xFF0E7C61);
  static const Color accentLight = Color(0xFF14C39A);
  static const Color sandAccent = Color(0xFFF3E7B3);
  static const Color gain = Color(0xFF0E8A5F);
  static const Color gainDark = Color(0xFF2DD4BF);
  static const Color loss = Color(0xFFC0392B);
  static const Color lossDark = Color(0xFFF87171);
  static const Color warning = Color(0xFFB45309);
  static const Color warningDark = Color(0xFFFBBF24);
  static const Color info = Color(0xFF1D4ED8);
  static const Color infoDark = Color(0xFF60A5FA);

  // Light surfaces (warm editorial neutral)
  static const Color lightBg = Color(0xFFF6F5F1);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFEEECE6);
  static const Color lightBorder = Color(0xFFE0DDD4);
  static const Color lightInk = Color(0xFF111827);
  static const Color lightMuted = Color(0xFF5B6472);

  // Dark surfaces (deep midnight teal / slate-ink)
  static const Color darkBg = Color(0xFF091418);
  static const Color darkSurface = Color(0xFF0F2026);
  static const Color darkSurfaceAlt = Color(0xFF162B33);
  static const Color darkBorder = Color(0xFF213A44);
  static const Color darkInk = Color(0xFFF1F5F9);
  static const Color darkMuted = Color(0xFF8EA7B1);
}

class TradeSemanticColors extends ThemeExtension<TradeSemanticColors> {
  const TradeSemanticColors({
    required this.gain,
    required this.loss,
    required this.warning,
    required this.info,
    required this.surfaceAlt,
    required this.border,
    required this.muted,
  });

  final Color gain;
  final Color loss;
  final Color warning;
  final Color info;
  final Color surfaceAlt;
  final Color border;
  final Color muted;

  static const light = TradeSemanticColors(
    gain: TradeColors.gain,
    loss: TradeColors.loss,
    warning: TradeColors.warning,
    info: TradeColors.info,
    surfaceAlt: TradeColors.lightSurfaceAlt,
    border: TradeColors.lightBorder,
    muted: TradeColors.lightMuted,
  );

  static const dark = TradeSemanticColors(
    gain: TradeColors.gainDark,
    loss: TradeColors.lossDark,
    warning: TradeColors.warningDark,
    info: TradeColors.infoDark,
    surfaceAlt: TradeColors.darkSurfaceAlt,
    border: TradeColors.darkBorder,
    muted: TradeColors.darkMuted,
  );

  @override
  TradeSemanticColors copyWith({
    Color? gain,
    Color? loss,
    Color? warning,
    Color? info,
    Color? surfaceAlt,
    Color? border,
    Color? muted,
  }) =>
      TradeSemanticColors(
        gain: gain ?? this.gain,
        loss: loss ?? this.loss,
        warning: warning ?? this.warning,
        info: info ?? this.info,
        surfaceAlt: surfaceAlt ?? this.surfaceAlt,
        border: border ?? this.border,
        muted: muted ?? this.muted,
      );

  @override
  TradeSemanticColors lerp(ThemeExtension<TradeSemanticColors>? other, double t) {
    if (other is! TradeSemanticColors) return this;
    return TradeSemanticColors(
      gain: Color.lerp(gain, other.gain, t)!,
      loss: Color.lerp(loss, other.loss, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      info: Color.lerp(info, other.info, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      border: Color.lerp(border, other.border, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
    );
  }
}

extension TradeThemeX on BuildContext {
  TradeSemanticColors get tc =>
      Theme.of(this).extension<TradeSemanticColors>() ?? TradeSemanticColors.light;
  TextTheme get tt => Theme.of(this).textTheme;
  ColorScheme get cs => Theme.of(this).colorScheme;
}

class AppTheme {
  AppTheme._();

  static const tabular = [FontFeature.tabularFigures()];

  static TextStyle mono(TextStyle base) => base.copyWith(fontFeatures: tabular);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final bg = isDark ? TradeColors.darkBg : TradeColors.lightBg;
    final surface = isDark ? TradeColors.darkSurface : TradeColors.lightSurface;
    final surfaceAlt =
        isDark ? TradeColors.darkSurfaceAlt : TradeColors.lightSurfaceAlt;
    final border = isDark ? TradeColors.darkBorder : TradeColors.lightBorder;
    final ink = isDark ? TradeColors.darkInk : TradeColors.lightInk;
    final muted = isDark ? TradeColors.darkMuted : TradeColors.lightMuted;
    final primary = isDark ? TradeColors.accentLight : TradeColors.accent;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: Colors.white,
      primaryContainer: primary.withValues(alpha: isDark ? 0.22 : 0.12),
      onPrimaryContainer: isDark ? const Color(0xFF99F6E4) : const Color(0xFF064E3B),
      secondary: isDark ? const Color(0xFF64748B) : const Color(0xFF334155),
      onSecondary: Colors.white,
      error: isDark ? TradeColors.lossDark : TradeColors.loss,
      onError: Colors.white,
      surface: surface,
      onSurface: ink,
      onSurfaceVariant: muted,
      outline: border,
      outlineVariant: border.withValues(alpha: 0.6),
      surfaceContainerHighest: surfaceAlt,
    );

    final baseText = Typography.material2021().black.apply(
          bodyColor: ink,
          displayColor: ink,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      extensions: [isDark ? TradeSemanticColors.dark : TradeSemanticColors.light],
      textTheme: baseText.copyWith(
        headlineMedium: baseText.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
          fontSize: 26,
        ),
        titleLarge: baseText.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          fontSize: 20,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
        titleSmall: baseText.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
          fontSize: 13,
          letterSpacing: 0.2,
        ),
        bodyMedium: baseText.bodyMedium?.copyWith(fontSize: 14, height: 1.4),
        bodySmall: baseText.bodySmall?.copyWith(fontSize: 12, color: muted, height: 1.35),
        labelSmall: baseText.labelSmall?.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
          color: muted,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: ink,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: primary.withValues(alpha: isDark ? 0.24 : 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? primary : muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? primary : muted, size: 22);
        }),
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceAlt,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          side: BorderSide(color: border),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: primary.withValues(alpha: isDark ? 0.24 : 0.14),
        checkmarkColor: primary,
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: ink),
        secondaryLabelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: primary),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
