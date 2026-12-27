import 'package:material_ui/material_ui.dart';

import '../logging/exchange_log.dart';
import '../logging/report_writer.dart';
import '../services/diagnostic_service.dart';
import 'widgets/disconnect_action.dart';

/// Quinta tela: o relatorio em texto da sessao inteira, para salvar e
/// mandar.
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, required this.log, this.logFilePath, this.service});

  final ExchangeLog log;

  /// Caminho do arquivo onde cada comando/resposta ja esta sendo gravado
  /// em tempo real desde que a conexao abriu (ver `SessionFileLogger`).
  final String? logFilePath;

  /// So para mostrar o botao "Desconectar" - `null` so em teste/tela
  /// isolada sem conexao de verdade.
  final DiagnosticService? service;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  String? _caminhoSalvo;
  bool _salvando = false;

  Future<void> _salvar() async {
    setState(() => _salvando = true);
    try {
      final file = await const ReportWriter().save(widget.log, titulo: 'Relatorio de diagnostico - Megane II');
      if (!mounted) return;
      setState(() => _caminhoSalvo = file.path);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texto = widget.log.exportAsText(titulo: 'Relatorio de diagnostico - Megane II');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Relatorio'),
        actions: [
          if (widget.service != null) DisconnectAction(service: widget.service!),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (widget.logFilePath != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Text(
                  'Log automatico desta sessao (gravado comando a comando): ${widget.logFilePath}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: SelectableText(
                  texto.isEmpty ? 'Nenhum comando registrado ainda.' : texto,
                  style: const TextStyle(fontFamily: 'monospace'),
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    if (_caminhoSalvo != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text('Salvo em: $_caminhoSalvo', textAlign: TextAlign.center),
                      ),
                    FilledButton.icon(
                      onPressed: _salvando ? null : _salvar,
                      icon: _salvando
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.save),
                      label: const Text('Salvar relatorio em arquivo'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
