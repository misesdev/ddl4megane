import 'package:material_ui/material_ui.dart';

import '../logging/findings_report_writer.dart';
import '../services/diagnostic_models.dart';
import '../services/diagnostic_service.dart';
import 'widgets/disconnect_action.dart';
import 'widgets/dtc_findings_list.dart';
import 'widgets/open_file_button.dart';

/// Quinta tela: nao mostra mais o log bruto (ele ja esta sendo gravado em
/// tempo real em [logFilePath] - so o caminho + um botao para abrir).
/// Mostra as falhas encontradas em cada central visitada nesta sessao
/// (`service.ultimosResultadosPorCentral`) e deixa extrair um relatorio em
/// texto com os codigos + informacoes de cada um, para pesquisar ou levar
/// a uma oficina.
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, required this.service, this.logFilePath});

  final DiagnosticService service;

  /// Caminho do arquivo onde cada comando/resposta ja esta sendo gravado
  /// em tempo real desde que a conexao abriu (ver `SessionFileLogger`).
  final String? logFilePath;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  String? _caminhoExtraido;
  bool _extraindo = false;

  Future<void> _extrairRelatorio() async {
    setState(() => _extraindo = true);
    try {
      final file = await const FindingsReportWriter().save(
        catalog: widget.service.catalog,
        resultadosPorCentral: widget.service.ultimosResultadosPorCentral,
      );
      if (!mounted) return;
      setState(() => _caminhoExtraido = file.path);
    } finally {
      if (mounted) setState(() => _extraindo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final resultados = widget.service.ultimosResultadosPorCentral;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Relatorio'),
        actions: [DisconnectAction(service: widget.service)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.logFilePath != null) ...[
              _buildLogCard(context, widget.logFilePath!),
              const SizedBox(height: 20),
            ],
            Text('Falhas encontradas nesta sessao', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (resultados.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Nenhuma central foi lida ainda nesta sessao.'),
                ),
              )
            else
              ...resultados.entries.map((e) => _buildCentralSection(context, e.key, e.value)),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _extraindo ? null : _extrairRelatorio,
              icon: _extraindo
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.summarize_outlined),
              label: const Text('Extrair relatorio'),
            ),
            if (_caminhoExtraido != null) ...[
              const SizedBox(height: 12),
              Text('Salvo em: $_caminhoExtraido', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              Center(child: OpenFileButton(path: _caminhoExtraido!, label: 'Abrir relatorio extraido')),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLogCard(BuildContext context, String logFilePath) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.description_outlined, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Log desta sessao (gravado comando a comando)', style: Theme.of(context).textTheme.titleSmall),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(logFilePath, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            OpenFileButton(path: logFilePath, label: 'Abrir arquivo de log'),
          ],
        ),
      ),
    );
  }

  Widget _buildCentralSection(BuildContext context, String centralId, DtcReadResult resultado) {
    final nome = widget.service.catalog.buscarCentral(centralId)?.nome ?? centralId;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(nome, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          if (!resultado.sucesso)
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Nao foi possivel ler esta central: ${resultado.erro ?? 'erro desconhecido'}',
                  style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
                ),
              ),
            )
          else
            DtcFindingsList(findings: resultado.findings),
        ],
      ),
    );
  }
}
