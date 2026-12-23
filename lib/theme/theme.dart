import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

/// 明暗两套主题（适配一加 13 / ColorOS 15 水生设计风格）。
///
/// - 浅色：柔灰画布 `#F5F6F8` + 纯白无边框大圆角卡片 `#FFFFFF`
/// - 深色：AMOLED 纯黑 `#000000` + 深石墨卡片 `#181A1D`
/// - 控件：胶囊化按钮/输入框/筛选条 + 24dp 顶部圆角抽屉
abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);

  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final generated = ColorScheme.fromSeed(
      seedColor: AppTokens.seedColor,
      brightness: brightness,
    );
    final scheme = generated.copyWith(
      surface: isLight ? const Color(0xFFF5F6F8) : const Color(0xFF000000),
      surfaceContainerLowest: isLight
          ? const Color(0xFFFFFFFF)
          : const Color(0xFF181A1D),
      surfaceContainer: isLight
          ? const Color(0xFFEEF1F4)
          : const Color(0xFF202328),
      surfaceContainerHighest: isLight
          ? const Color(0xFFE7EBEF)
          : const Color(0xFF2A2E35),
      outlineVariant: isLight
          ? const Color(0xFFE3E7EC)
          : const Color(0xFF2C3037),
    );

    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: _textTheme,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: AppTokens.s16,
        toolbarHeight: 64,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isLight ? Brightness.dark : Brightness.light,
          statusBarBrightness: isLight ? Brightness.light : Brightness.dark,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: isLight
              ? Brightness.dark
              : Brightness.light,
        ),
        titleTextStyle: _textTheme.headlineSmall?.copyWith(
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.r16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isLight
            ? const Color(0xFFFFFFFF)
            : scheme.surfaceContainerLowest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.r16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.r16),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: isLight ? 0.55 : 0.4),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.r16),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.s16,
          vertical: AppTokens.s12,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          minimumSize: const Size(0, AppTokens.minTouchTarget),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.r24),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, AppTokens.minTouchTarget),
          side: BorderSide(color: scheme.outlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.r24),
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.r24),
          ),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 2,
        highlightElevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.r16),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: scheme.primary.withValues(alpha: isLight ? 0.14 : 0.24),
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.r24),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: AppTokens.f12,
            fontWeight: selected ? AppTokens.wSemibold : AppTokens.wRegular,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        modalBackgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        modalElevation: 8,
        shadowColor: scheme.shadow.withValues(alpha: 0.16),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTokens.r24),
          ),
        ),
        constraints: const BoxConstraints(maxWidth: 640),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shadowColor: scheme.shadow.withValues(alpha: 0.14),
        menuPadding: const EdgeInsets.symmetric(vertical: AppTokens.s8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.r16),
        ),
        textStyle: _textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: scheme.shadow.withValues(alpha: 0.2),
        barrierColor: Colors.black54,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.s16,
          vertical: AppTokens.s24,
        ),
        constraints: const BoxConstraints(
          minWidth: AppTokens.dialogMinWidth,
          maxWidth: AppTokens.dialogMaxWidth,
        ),
        actionsPadding: const EdgeInsets.fromLTRB(
          AppTokens.s16,
          AppTokens.s8,
          AppTokens.s16,
          AppTokens.s12,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.r20),
        ),
        titleTextStyle: _textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
        ),
        contentTextStyle: _textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: _textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.r16),
        ),
        insetPadding: const EdgeInsets.fromLTRB(
          AppTokens.s16,
          0,
          AppTokens.s16,
          AppTokens.s16,
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.rFull),
        ),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.55),
        thickness: 0.5,
      ),
      listTileTheme: const ListTileThemeData(
        minVerticalPadding: AppTokens.s8,
        contentPadding: EdgeInsets.symmetric(horizontal: AppTokens.s16),
      ),
    );
  }

  /// 六档字号，三档字重，KPI 与金额采用等宽数字。
  static const TextTheme _textTheme = TextTheme(
    // f24　页面主标题
    headlineSmall: TextStyle(
      fontSize: AppTokens.f24,
      fontWeight: AppTokens.wSemibold,
      letterSpacing: AppTokens.letterSpacing,
      fontFeatures: [FontFeature.tabularFigures()],
    ),
    // f20　区块标题
    titleLarge: TextStyle(
      fontSize: AppTokens.f20,
      fontWeight: AppTokens.wSemibold,
      letterSpacing: AppTokens.letterSpacing,
      fontFeatures: [FontFeature.tabularFigures()],
    ),
    // f16　正文、客户名称
    titleMedium: TextStyle(
      fontSize: AppTokens.f16,
      fontWeight: AppTokens.wMedium,
      letterSpacing: AppTokens.letterSpacing,
    ),
    bodyLarge: TextStyle(
      fontSize: AppTokens.f16,
      fontWeight: AppTokens.wRegular,
      letterSpacing: AppTokens.letterSpacing,
    ),
    // f14　次要信息
    bodyMedium: TextStyle(
      fontSize: AppTokens.f14,
      fontWeight: AppTokens.wRegular,
      letterSpacing: AppTokens.letterSpacing,
    ),
    // f12　辅助信息、时间戳
    bodySmall: TextStyle(
      fontSize: AppTokens.f12,
      fontWeight: AppTokens.wRegular,
      letterSpacing: AppTokens.letterSpacing,
    ),
    // f10　标记内文字
    labelSmall: TextStyle(
      fontSize: AppTokens.f10,
      fontWeight: AppTokens.wMedium,
      letterSpacing: AppTokens.letterSpacing,
    ),
  );
}
