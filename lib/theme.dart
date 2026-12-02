import 'package:material_ui/material_ui.dart';

/// 厨师端配色：青绿主色 + 冷调白底，和客户端同一套圆角语言、不同人格。
class AppColors {
  static const teal = Color(0xFF0E9C83);
  static const tealDeep = Color(0xFF08705C);
  static const mint = Color(0xFF2ED3B0);
  static const tealSoft = Color(0xFFE6F5F1);
  static const sun = Color(0xFFFFB020);
  static const sunSoft = Color(0xFFFFF6E3);
  static const ink = Color(0xFF16211F);
  static const inkSoft = Color(0xFF38443F);
  static const muted = Color(0xFF7E8B87);
  static const line = Color(0xFFE8F0EE);
  static const mist = Color(0xFFE6F6F1);
  static const peach = Color(0xFFFFEDE6);
  static const coral = Color(0xFFF4623F);
  static const bg = Color(0xFFF7FBFA);
  static const danger = Color(0xFFDC3D43);
}

class AppRadius {
  static const double surface = 28;
  static const double card = 20;
  static const double chip = 14;
  static const double pill = 999;
}

class AppShadows {
  static List<BoxShadow> soft = [
    BoxShadow(
      color: const Color(0xFF0B2620).withValues(alpha: 0.05),
      blurRadius: 18,
      offset: const Offset(0, 8),
    ),
  ];
  static List<BoxShadow> lifted = [
    BoxShadow(
      color: const Color(0xFF0B2620).withValues(alpha: 0.10),
      blurRadius: 26,
      offset: const Offset(0, 12),
    ),
  ];
}

ThemeData buildChefTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.teal,
        surface: AppColors.bg,
      ).copyWith(
        primary: AppColors.teal,
        secondary: AppColors.mint,
        surface: AppColors.bg,
        onSurface: AppColors.ink,
        outline: AppColors.line,
        error: AppColors.danger,
      );

  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    splashFactory: InkSparkle.splashFactory,
    textTheme: base.textTheme
        .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink)
        .copyWith(
          displaySmall: base.textTheme.displaySmall?.copyWith(
            fontSize: 29,
            height: 1.18,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
            color: AppColors.ink,
          ),
          headlineSmall: base.textTheme.headlineSmall?.copyWith(
            fontSize: 21,
            height: 1.25,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: AppColors.ink,
          ),
          titleLarge: base.textTheme.titleLarge?.copyWith(
            fontSize: 17.5,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
          titleMedium: base.textTheme.titleMedium?.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
          bodyMedium: base.textTheme.bodyMedium?.copyWith(
            fontSize: 14,
            height: 1.5,
            color: AppColors.inkSoft,
          ),
          bodySmall: base.textTheme.bodySmall?.copyWith(
            fontSize: 12.5,
            color: AppColors.muted,
          ),
        ),
    cardTheme: const CardThemeData(
      elevation: 0,
      color: Colors.white,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 70,
      elevation: 0,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.tealSoft,
      indicatorShape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
      ),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 23,
          color: states.contains(WidgetState.selected)
              ? AppColors.teal
              : AppColors.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 11.5,
          letterSpacing: 0.2,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? AppColors.teal
              : AppColors.muted,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.teal,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        elevation: 0,
        textStyle: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        minimumSize: const Size(0, 44),
        side: const BorderSide(color: AppColors.line),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.teal,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.chip + 2),
      ),
      contentTextStyle: const TextStyle(fontSize: 14, color: Colors.white),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(26)),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.line,
      thickness: 1,
      space: 1,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.teal,
      strokeWidth: 2.6,
    ),
  );
}
