import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'screens/connection_screen.dart';

class DdlMeganeApp extends StatelessWidget {
  const DdlMeganeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Diagnostico Megane II',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      // Letras maiores que o padrao: o app e pensado para ser lido de
      // relance dentro do carro.
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(textScaler: const TextScaler.linear(1.15)),
          child: child!,
        );
      },
      home: const ConnectionScreen(),
    );
  }
}
