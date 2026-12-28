import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../services/diagnostic_models.dart';
import '../services/diagnostic_service.dart';
import 'widgets/disconnect_action.dart';

/// Tela EXPERIMENTAL: o pedido padrao de leitura de codigos (`17 FF 00`)
/// devolve "servico nao suportado" so na central do Airbag (ver
/// docs/protocolo.md, secao 14) - aqui o usuario testa, um de cada vez,
/// servicos KWP2000/ISO 14230-3 publicos alternativos
/// (`DiagnosticService.kAirbagDtcReadCandidates`) ate achar qual (se
/// algum) esta central realmente aceita. So leitura, nenhum grava nada -
/// mas nenhum deles tem fonte confirmada especificamente para esta
/// central ainda, por isso ficam fora da leitura normal de codigos.
class AirbagDtcProbeScreen extends StatefulWidget {
  const AirbagDtcProbeScreen({super.key, required this.service});

  final DiagnosticService service;

  @override
  State<AirbagDtcProbeScreen> createState() => _AirbagDtcProbeScreenState();
}

class _AirbagDtcProbeScreenState extends State<AirbagDtcProbeScreen> {
  final Map<String, RoutineResult?> _resultados = {};
  String? _testando;

  Future<void> _testar(String commandHex) async {
    setState(() => _testando = commandHex);
    final result = await widget.service.tryAirbagDtcReadCandidate(commandHex);
    if (!mounted) return;
    setState(() {
      _resultados[commandHex] = result;
      _testando = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Airbag - comandos experimentais'),
        actions: [DisconnectAction(service: widget.service)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: Theme.of(context).colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.science_outlined, color: Theme.of(context).colorScheme.onSecondaryContainer),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Nenhum destes comandos tem fonte confirmada para esta central - sao servicos padrao '
                        'KWP2000/ISO 14230-3 usados em outros fabricantes para o mesmo proposito (ler codigos de '
                        'falha). Toque em "Testar" um de cada vez e compare a resposta bruta. So leitura, nenhum '
                        'grava nada no carro.',
                        style: TextStyle(color: Theme.of(context).colorScheme.onSecondaryContainer),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ...DiagnosticService.kAirbagDtcReadCandidates.map((c) => _buildCandidato(context, c.$1, c.$2)),
          ],
        ),
      ),
    );
  }

  Widget _buildCandidato(BuildContext context, String hex, String descricao) {
    final resultado = _resultados[hex];
    final testandoEste = _testando == hex;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(hex, style: Theme.of(context).textTheme.titleMedium),
                      Text(descricao, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _testando != null ? null : () => _testar(hex),
                  child: testandoEste
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Testar'),
                ),
              ],
            ),
            if (resultado != null) ...[
              const Divider(height: 24),
              Row(
                children: [
                  Icon(
                    resultado.sucesso ? Icons.check_circle : Icons.error_outline,
                    color: resultado.sucesso ? StatusColors.ok : StatusColors.erro,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(resultado.sucesso ? 'Resposta positiva' : (resultado.erro ?? 'Erro desconhecido.'))),
                ],
              ),
              const SizedBox(height: 4),
              Text('Resposta bruta: ${resultado.rawResponse}', style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
