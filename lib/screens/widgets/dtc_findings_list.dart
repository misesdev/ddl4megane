import 'package:material_ui/material_ui.dart';

import '../../app_theme.dart';
import '../../services/diagnostic_models.dart';

/// Lista de codigos de falha encontrados, cada um com a descricao/fonte
/// do catalogo (ou "sem descricao confirmada") ao lado do byte de status
/// bruto - usado tanto na leitura de uma central (`DtcReadingScreen`)
/// quanto no resumo por modulo da tela de Relatorio.
class DtcFindingsList extends StatelessWidget {
  const DtcFindingsList({
    super.key,
    required this.findings,
    this.emptyMessage = 'Nenhum codigo de falha encontrado.',
  });

  final List<DtcFinding> findings;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (findings.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.check_circle, color: StatusColors.ok),
              const SizedBox(width: 8),
              Expanded(child: Text(emptyMessage)),
            ],
          ),
        ),
      );
    }

    return Column(
      children: findings.map((f) => _buildCard(context, f)).toList(),
    );
  }

  Widget _buildCard(BuildContext context, DtcFinding f) {
    final catalogo = f.catalogo;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(f.entry.code.code, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              catalogo?.descricao ?? 'Sem descricao confirmada para este codigo.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            if (catalogo != null && catalogo.fonte != null) ...[
              const SizedBox(height: 4),
              Text('Fonte: ${catalogo.fonte}', style: Theme.of(context).textTheme.bodySmall),
            ],
            if (catalogo?.observacao != null) ...[
              const SizedBox(height: 4),
              Text(catalogo!.observacao!, style: Theme.of(context).textTheme.bodySmall),
            ],
            const Divider(height: 24),
            Text(
              'Byte de status bruto: 0x${f.entry.statusByte.toRadixString(16).padLeft(2, '0').toUpperCase()}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
