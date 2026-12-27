import 'package:material_ui/material_ui.dart';

/// Dialogo de confirmacao reutilizavel para acoes que mexem de verdade na
/// central (apagar, calibrar, resetar aprendizados) - nunca dispara a
/// acao sem o usuario confirmar explicitamente, e sempre mostra as
/// precondicoes conhecidas antes de perguntar.
Future<bool> confirmAction(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  List<String> precondicoes = const [],
  String textoConfirmar = 'Confirmar',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titulo),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(mensagem),
            if (precondicoes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Antes de continuar:', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 4),
              ...precondicoes.map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('- $p'),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(textoConfirmar)),
      ],
    ),
  );
  return result ?? false;
}
