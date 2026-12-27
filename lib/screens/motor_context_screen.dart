import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../services/diagnostic_models.dart';
import '../services/diagnostic_service.dart';
import 'report_screen.dart';
import 'widgets/disconnect_action.dart';
import 'widgets/live_frame_view.dart';

/// Contexto da ultima falha do motor registrada ("freeze frame"
/// proprietario Renault): quantas vezes ocorreu, ha quantos km, e como
/// estava o motor agora / 512ms antes / 1024ms antes da falha. So
/// leitura.
class MotorContextScreen extends StatefulWidget {
  const MotorContextScreen({super.key, required this.service});

  final DiagnosticService service;

  @override
  State<MotorContextScreen> createState() => _MotorContextScreenState();
}

class _MotorContextScreenState extends State<MotorContextScreen> {
  ContextFrameResult? _contadores;
  ContextFrameResult? _agora;
  ContextFrameResult? _antes512;
  ContextFrameResult? _antes1024;

  @override
  void initState() {
    super.initState();
    _atualizar();
  }

  Future<void> _atualizar() async {
    setState(() {
      _contadores = null;
      _agora = null;
      _antes512 = null;
      _antes1024 = null;
    });
    final contadores = await widget.service.readMotorContextCounters();
    final agora = await widget.service.readMotorContextSnapshot(MotorContextSnapshotMoment.agora);
    final antes512 = await widget.service.readMotorContextSnapshot(MotorContextSnapshotMoment.antes512ms);
    final antes1024 = await widget.service.readMotorContextSnapshot(MotorContextSnapshotMoment.antes1024ms);
    if (!mounted) return;
    setState(() {
      _contadores = contadores;
      _agora = agora;
      _antes512 = antes512;
      _antes1024 = antes1024;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contexto da ultima falha - Motor'),
        actions: [
          IconButton(tooltip: 'Atualizar', icon: const Icon(Icons.refresh), onPressed: _atualizar),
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
        child: RefreshIndicator(
          onRefresh: _atualizar,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildSection(context, 'Contadores (quando/quantas vezes)', _contadores),
              const SizedBox(height: 8),
              _buildSection(context, 'Motor agora (no instante da falha)', _agora),
              const SizedBox(height: 8),
              _buildSection(context, 'Motor 512ms antes da falha', _antes512),
              const SizedBox(height: 8),
              _buildSection(context, 'Motor 1024ms antes da falha', _antes1024),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, String titulo, ContextFrameResult? resultado) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(titulo, style: Theme.of(context).textTheme.titleMedium),
            ),
            if (resultado?.codigoFalha != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('Codigo de falha: ${resultado!.codigoFalha!.code}', style: Theme.of(context).textTheme.bodyMedium),
              ),
            const SizedBox(height: 4),
            if (resultado == null)
              const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))
            else if (!resultado.sucesso)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: StatusColors.erro),
                    const SizedBox(width: 8),
                    Expanded(child: Text(resultado.erro ?? 'Erro desconhecido.')),
                  ],
                ),
              )
            else
              LiveFrameView(leituras: resultado.leituras),
          ],
        ),
      ),
    );
  }
}
