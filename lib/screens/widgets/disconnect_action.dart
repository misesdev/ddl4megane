import 'package:material_ui/material_ui.dart';

import '../../services/diagnostic_service.dart';

/// Botao de "desconectar": libera a porta serial de verdade (fecha a
/// conexao) e volta para a tela de conectar. Sem isto, a porta pode
/// continuar "presa" e a proxima tentativa de conectar falhar.
class DisconnectAction extends StatelessWidget {
  const DisconnectAction({super.key, required this.service});

  final DiagnosticService service;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Desconectar',
      icon: const Icon(Icons.link_off),
      onPressed: () async {
        final navigator = Navigator.of(context);
        await service.dispose();
        navigator.popUntil((route) => route.isFirst);
      },
    );
  }
}
