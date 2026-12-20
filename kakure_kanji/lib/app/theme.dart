import 'package:material_ui/material_ui.dart';

/// 大正ロマンの配色（2026-12-20 ユーザー確認済みの見本に合わせる）。
abstract final class Taisho {
  /// 海老茶：主役・ボタン
  static const ebicha = Color(0xFF7A2E2A);
  static const ebichaDark = Color(0xFF4E1B18);

  /// 紺：見出しの帯
  static const kon = Color(0xFF1D2A4A);

  /// 生成り：地の色
  static const kinari = Color(0xFFF6EFDF);
  static const paper = Color(0xFFFFFAF0);

  /// 金：縁取り・正解
  static const kin = Color(0xFFC9A24A);
  static const kinLight = Color(0xFFF3DD9B);

  /// 朱：選んだ画
  static const shu = Color(0xFFD1502F);

  /// 桜色：紙吹雪
  static const sakura = Color(0xFFE8A7A7);

  /// 墨：字の色
  static const sumi = Color(0xFF2A2320);

  /// 見出し用の明朝体（画面の文言だけ。ゲームの漢字は画データで描く）。
  static const mincho = 'ShipporiMincho';

  /// 本文・ボタン用のゴシック体。
  static const gothic = 'ZenKakuGothic';
}

ThemeData buildTaishoTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Taisho.ebicha,
    primary: Taisho.ebicha,
    onPrimary: Taisho.kinari,
    secondary: Taisho.kon,
    onSecondary: Taisho.kinLight,
    tertiary: Taisho.kin,
    surface: Taisho.kinari,
    onSurface: Taisho.sumi,
    outline: Taisho.ebicha.withValues(alpha: 0.55),
    outlineVariant: Taisho.ebicha.withValues(alpha: 0.3),
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
  const label = TextStyle(
    fontFamily: Taisho.gothic,
    fontWeight: FontWeight.w700,
    fontSize: 16,
  );
  final base = ThemeData(colorScheme: scheme, fontFamily: Taisho.gothic);
  return base.copyWith(
    scaffoldBackgroundColor: Taisho.kinari,
    textTheme: base.textTheme.apply(
      bodyColor: Taisho.sumi,
      displayColor: Taisho.sumi,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Taisho.kon,
      foregroundColor: Taisho.kinari,
      centerTitle: false,
      elevation: 0,
      shape: Border(bottom: BorderSide(color: Taisho.kin, width: 4)),
      titleTextStyle: TextStyle(
        fontFamily: Taisho.mincho,
        fontWeight: FontWeight.w800,
        fontSize: 21,
        color: Taisho.kinari,
        letterSpacing: 1.5,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Taisho.ebicha,
        foregroundColor: Taisho.kinari,
        disabledBackgroundColor: Taisho.ebicha.withValues(alpha: 0.25),
        disabledForegroundColor: Taisho.kinari.withValues(alpha: 0.8),
        minimumSize: const Size(64, 46),
        textStyle: label,
        shape: shape.copyWith(
          side: const BorderSide(color: Taisho.kin, width: 2),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: Taisho.paper,
        foregroundColor: Taisho.kon,
        minimumSize: const Size(64, 46),
        textStyle: label,
        side: const BorderSide(color: Taisho.kon, width: 2),
        shape: shape,
      ),
    ),
    cardTheme: CardThemeData(
      color: Taisho.paper,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Taisho.ebicha.withValues(alpha: 0.25)),
      ),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: Taisho.kinLight,
      unselectedLabelColor: Taisho.kinari,
      indicatorColor: Taisho.kin,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Taisho.kinari,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Taisho.kin, width: 3),
      ),
    ),
  );
}
