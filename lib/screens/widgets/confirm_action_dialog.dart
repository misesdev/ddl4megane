import 'package:material_ui/material_ui.dart';

/// Dialogo de confirmacao reutilizavel para acoes que mexem de verdade na
/// central (apagar, calibrar, resetar aprendizados) - nunca dispara a
/// acao sem o usuario confirmar explicitamente, e sempre mostra as
/// precondicoes conhecidas antes de perguntar.
///
/// Os botoes de `actions` tem estilo proprio (`minimumSize` finito) em vez
/// de herdar o tema global de `FilledButton` (`app_theme.dart`): esse tema
/// pede largura infinita (pensado para os botoes de tela, dentro de uma
/// `Column` com `stretch`), o que dentro do `actions` do dialogo (sem
/// stretch) espremia o botao "Cancelar" contra o botao de confirmar.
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
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(Icons.info_outline, size: 18, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 6),
                  Text('Antes de continuar', style: Theme.of(context).textTheme.titleSmall),
                ],
              ),
              const SizedBox(height: 8),
              ...precondicoes.map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(Icons.chevron_right, size: 18),
                      ),
                      const SizedBox(width: 4),
                      Expanded(child: Text(p)),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      actions: [
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        const SizedBox(width: 8),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(textoConfirmar),
        ),
      ],
    ),
  );
  return result ?? false;
}
