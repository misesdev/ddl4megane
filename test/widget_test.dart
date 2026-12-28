import 'dart:io';

import 'package:ddl4megane/app.dart';
import 'package:ddl4megane/screens/connection_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _FakePathProviderPlatform extends PathProviderPlatform {
  @override
  Future<String?> getApplicationSupportPath() async {
    return Directory.systemTemp.createTempSync('ddl4megane_test_').path;
  }

  @override
  Future<String?> getApplicationDocumentsPath() async {
    return Directory.systemTemp.createTempSync('ddl4megane_test_docs_').path;
  }
}

void main() {
  setUp(() {
    PathProviderPlatform.instance = _FakePathProviderPlatform();
    // Evita que o log automatico (SessionFileLogger) escreva de verdade
    // na pasta onde o executavel de teste esta rodando (ex: cache do
    // SDK Flutter) - ver ConnectionScreen.debugInstallDirectoryOverride.
    ConnectionScreen.debugInstallDirectoryOverride = Directory.systemTemp.createTempSync('ddl4megane_test_install_');
  });

  tearDown(() {
    ConnectionScreen.debugInstallDirectoryOverride = null;
  });

  testWidgets('fluxo completo pelo simulador: conectar -> testar adaptador -> identificar -> ler codigos', (tester) async {
    await tester.pumpWidget(const DdlMeganeApp());
    await tester.pumpAndSettle();

    expect(find.text('Conectar ao carro'), findsOneWidget);
    expect(find.text('Simulador (sem carro)'), findsOneWidget);

    // O botao "Conectar" dispara leitura/escrita real em disco (catalogo
    // editavel via path_provider) - precisa do ambiente assincrono de
    // verdade (runAsync), nao so do relogio falso do pump().
    await tester.runAsync(() async {
      await tester.tap(find.widgetWithText(FilledButton, 'Conectar'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();

    expect(find.text('Teste do adaptador'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Testar adaptador'));
    await tester.pumpAndSettle();
    expect(find.text('ATI'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Continuar: identificar centrais'));
    await tester.pumpAndSettle();

    expect(find.text('Identificacao das centrais'), findsOneWidget);
    expect(find.text('Motor (injecao eletronica)'), findsOneWidget);

    await tester.tap(find.text('Motor (injecao eletronica)'));
    await tester.pumpAndSettle();

    expect(find.text('P0120'), findsOneWidget);
    expect(find.textContaining('Potenciometro da borboleta'), findsOneWidget);

    // Apagar codigos do motor.
    final apagarButton = find.widgetWithText(OutlinedButton, 'Apagar codigos desta central');
    await tester.scrollUntilVisible(apagarButton, 300);
    await tester.tap(apagarButton);
    await tester.pumpAndSettle();

    expect(find.text('Apagar codigos de Motor (injecao eletronica)?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Confirmar'));
    await tester.pumpAndSettle();

    expect(find.text('Codigos apagados'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Dados ao vivo do motor.
    final dadosVivoButton = find.widgetWithText(OutlinedButton, 'Ver dados ao vivo do motor');
    await tester.scrollUntilVisible(dadosVivoButton, 300);
    await tester.tap(dadosVivoButton);
    await tester.pumpAndSettle();

    expect(find.text('Dados ao vivo - Motor'), findsOneWidget);
    expect(find.text('Rotacao do motor'), findsOneWidget);
    expect(find.textContaining('800 rpm'), findsWidgets);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    // Resetar aprendizados do motor.
    final resetarButton = find.widgetWithText(FilledButton, 'Resetar todos os aprendizados do motor');
    await tester.scrollUntilVisible(resetarButton, 300);
    await tester.tap(resetarButton);
    await tester.pumpAndSettle();

    expect(find.text('Resetar TODOS os aprendizados do motor?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Resetar'));
    await tester.pumpAndSettle();

    expect(find.text('Aprendizados resetados'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Volta e vai para a EPS para calibrar a direcao.
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Direcao eletrica assistida'));
    await tester.pumpAndSettle();

    final abrirEpsButton = find.widgetWithText(FilledButton, 'Abrir calibracao / dados ao vivo da EPS');
    await tester.scrollUntilVisible(abrirEpsButton, 300);
    await tester.tap(abrirEpsButton);
    await tester.pumpAndSettle();

    expect(find.text('Direcao eletrica (EPS)'), findsOneWidget);
    expect(find.text('Status de calibracao'), findsWidgets);
    expect(find.text('Calibrado e inicializado'), findsWidgets);

    final calibrarButton = find.widgetWithText(FilledButton, 'Calibrar direcao eletrica (angulo)');
    await tester.scrollUntilVisible(calibrarButton, 300);
    await tester.tap(calibrarButton);
    await tester.pumpAndSettle();

    expect(find.text('Calibrar a direcao eletrica?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Calibrar'));
    await tester.pumpAndSettle();

    expect(find.text('Resultado da calibracao'), findsOneWidget);
    expect(
      find.text(
        'Rotina terminada OK\n\n'
        'Nao esqueca os passos 3 e 4: desligue a ignicao, espere 15 segundos, ligue de novo e gire o '
        'volante ate as duas batentes antes de considerar terminado.\n\n'
        'Os dados ao vivo foram atualizados abaixo.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Volta para a lista de centrais (sai da tela de calibracao e da
    // tela de codigos da EPS) e abre os atalhos novos.
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Dados de colisao do airbag'));
    await tester.pumpAndSettle();
    expect(find.text('Airbag - dados de colisao'), findsOneWidget);
    expect(find.text('Crash detectado'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Dados ao vivo do ABS/ESP'));
    await tester.pumpAndSettle();
    expect(find.text('ABS/ESP - dados ao vivo'), findsOneWidget);
    expect(find.textContaining('K4M'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Dados ao vivo do ar-condicionado'));
    await tester.pumpAndSettle();
    expect(find.text('Ar-condicionado - dados ao vivo'), findsOneWidget);
    final compressorField = find.text('Compressor');
    await tester.scrollUntilVisible(compressorField, 300);
    expect(compressorField, findsOneWidget);
    expect(find.text('Desligado'), findsWidgets);
  });
}
