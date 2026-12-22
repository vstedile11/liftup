import 'package:material_ui/material_ui.dart';

/// Liftup — sistema visual.
/// Preto absoluto, superfícies grafite, tipografia branca e um único accent
/// (branco) para ações. A cor fica por conta do conteúdo (fotos, logo, gráfico).
class L {
  static const bg = Color(0xFF000000);
  static const surface = Color(0xFF121214);
  static const surfaceHigh = Color(0xFF1C1C1F);
  static const line = Color(0xFF2A2A2E);
  static const ink = Color(0xFFFFFFFF);
  static const soft = Color(0xFF9A9AA1);
  static const faint = Color(0xFF63636A);
  static const accent = Color(0xFFFFFFFF);
  static const danger = Color(0xFFFF453A);
  static const positive = Color(0xFF32D74B);
  /// Verde das séries concluídas (linha + check) e azul de acento do header.
  static const doneGreen = Color(0xFF2E7D32);
  static const doneRow = Color(0xFF16301A);
  static const blue = Color(0xFF3B9BFF);
}

class LiftTheme {
  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: L.ink,
      onPrimary: L.bg,
      secondary: L.ink,
      onSecondary: L.bg,
      surface: L.bg,
      onSurface: L.ink,
      error: L.danger,
      onError: L.bg,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: L.bg,
      splashFactory: InkSparkle.splashFactory,
      fontFamily: 'Roboto',
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: L.ink,
        displayColor: L.ink,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: L.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: L.ink,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      dividerTheme: const DividerThemeData(color: L.line, thickness: 1, space: 1),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: L.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: L.surfaceHigh,
        contentTextStyle: const TextStyle(color: L.ink, fontSize: 14),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: L.ink,
          foregroundColor: L.bg,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: -0.2),
        ),
      ),
    );
  }
}

/// Tipografia com tracking negativo, no espírito do iOS/Hevy.
class T {
  static const display = TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.8, height: 1.1);
  static const title = TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.5);
  static const headline = TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.35);
  static const body = TextStyle(fontSize: 15, fontWeight: FontWeight.w500, letterSpacing: -0.1);
  static const bodyStrong = TextStyle(fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: -0.2);
  static const small = TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: L.soft);
  static const tiny = TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: L.faint, letterSpacing: 0.1);
  static const number = TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.5);
}

/// Cartão padrão do app (evita colidir com o Card do Material).
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color, this.onTap, this.radius = 18});
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final VoidCallback? onTap;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? L.surface,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: content,
      ),
    );
  }
}
