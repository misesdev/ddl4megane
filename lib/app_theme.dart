import 'package:material_ui/material_ui.dart';

/// Tema do aplicativo: letras grandes e bom contraste, pensado para ser
/// usado dentro do carro (sol forte, de relance), em claro e escuro.
ThemeData buildAppTheme(Brightness brightness) {
  final colorScheme = ColorScheme.fromSeed(seedColor: const Color(0xFF00695C), brightness: brightness);
  final base = ThemeData(colorScheme: colorScheme, useMaterial3: true);

  return base.copyWith(
    // Transicao simples entre telas: evita o efeito "zoom" com captura de
    // tela (SnapshotWidget) do Material 3 padrao, desnecessario para um
    // aplicativo so de desktop e que pode nao se resolver sob renderizacao
    // via software (ex: em teste automatizado).
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.fuchsia: FadeUpwardsPageTransitionsBuilder(),
    }),
    appBarTheme: base.appBarTheme.copyWith(
      centerTitle: false,
      titleTextStyle: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
    ),
    listTileTheme: base.listTileTheme.copyWith(
      titleTextStyle: base.textTheme.bodyLarge,
      subtitleTextStyle: base.textTheme.bodyMedium,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        textStyle: base.textTheme.titleMedium,
      ),
    ),
    cardTheme: base.cardTheme.copyWith(
      elevation: 1,
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
    ),
  );
}

/// Cores de status usadas em varias telas (ok / atencao / erro), com
/// contraste suficiente em claro e escuro.
class StatusColors {
  const StatusColors._();

  static const Color ok = Color(0xFF2E7D32);
  static const Color atencao = Color(0xFFEF6C00);
  static const Color erro = Color(0xFFC62828);
}
