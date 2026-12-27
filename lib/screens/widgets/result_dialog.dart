import 'package:material_ui/material_ui.dart';

import '../../app_theme.dart';

/// Dialogo padrao para mostrar o resultado de uma acao (sucesso/erro): um
/// icone colorido ao lado do titulo, o detalhe e, se houver, a resposta
/// bruta - usado em qualquer tela que dispare uma acao (apagar, calibrar,
/// resetar). So um botao "OK", sem risco do bug de layout de
/// `confirmAction` (ver `confirm_action_dialog.dart`), mas com o mesmo
/// `actionsPadding` para ficar visualmente consistente.
void showResultDialog(
  BuildContext context, {
  required String titulo,
  required bool sucesso,
  required String detalhe,
  String? rawResponse,
}) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Row(
        children: [
          Icon(sucesso ? Icons.check_circle : Icons.error, color: sucesso ? StatusColors.ok : StatusColors.erro),
          const SizedBox(width: 8),
          Expanded(child: Text(titulo)),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(detalhe),
            if (rawResponse != null && rawResponse.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Resposta bruta: $rawResponse', style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}
