import 'package:material_ui/material_ui.dart';
import 'package:obd_protocol/obd_protocol.dart';

import '../app_theme.dart';
import '../services/diagnostic_service.dart';
import 'ecu_identification_screen.dart';
import 'report_screen.dart';
import 'widgets/disconnect_action.dart';

/// Segunda tela: envia os comandos AT de configuracao (nenhum que grave
/// no adaptador) e mostra quais o adaptador aceita, recusa ou nao
/// responde.
class AdapterTestScreen extends StatefulWidget {
  const AdapterTestScreen({super.key, required this.service});

  final DiagnosticService service;

  @override
  State<AdapterTestScreen> createState() => _AdapterTestScreenState();
}

class _AdapterTestScreenState extends State<AdapterTestScreen> {
  List<AtCommandTestResult>? _results;
  bool _rodando = false;

  Future<void> _testar() async {
    setState(() => _rodando = true);
    final results = await widget.service.testAdapter();
    if (!mounted) return;
    setState(() {
      _results = results;
      _rodando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Teste do adaptador'),
        actions: [
          IconButton(
            tooltip: 'Ver relatorio',
            icon: const Icon(Icons.description_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ReportScreen(log: widget.service.log, logFilePath: widget.service.logFilePath, service: widget.service)),
            ),
          ),
          DisconnectAction(service: widget.service),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Envia comandos AT de cabecalho, filtro, controle de fluxo e mensagens longas. '
                'Nenhum deles grava nada no adaptador.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            if (_results == null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  onPressed: _rodando ? null : _testar,
                  icon: _rodando
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.play_arrow),
                  label: const Text('Testar adaptador'),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: _results!.length,
                  itemBuilder: (context, index) => _buildResultTile(_results![index]),
                ),
              ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => EcuIdentificationScreen(service: widget.service)),
                  ),
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Continuar: identificar centrais'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultTile(AtCommandTestResult r) {
    final (icon, color, label) = switch (r.outcome) {
      AtCommandOutcome.accepted => (Icons.check_circle, StatusColors.ok, 'Aceito'),
      AtCommandOutcome.rejected => (Icons.help, StatusColors.atencao, 'Recusado'),
      AtCommandOutcome.noResponse => (Icons.error, StatusColors.erro, 'Sem resposta'),
    };
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(r.command.command),
      subtitle: Text('${r.command.description}\nResposta: ${r.rawResponse}'),
      isThreeLine: true,
      trailing: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
    );
  }
}
