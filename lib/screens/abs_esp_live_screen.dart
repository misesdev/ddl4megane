import 'package:material_ui/material_ui.dart';

import '../services/diagnostic_models.dart';
import '../services/diagnostic_service.dart';
import 'report_screen.dart';
import 'widgets/disconnect_action.dart';
import 'widgets/live_frame_section.dart';

/// Tela de dados ao vivo do ABS/ESP: velocidade de cada roda, status
/// geral, dinamica (so se tiver ESP) e a variante configurada. So
/// leitura.
class AbsEspLiveScreen extends StatefulWidget {
  const AbsEspLiveScreen({super.key, required this.service});

  final DiagnosticService service;

  @override
  State<AbsEspLiveScreen> createState() => _AbsEspLiveScreenState();
}

class _AbsEspLiveScreenState extends State<AbsEspLiveScreen> {
  LiveFrameResult? _variante;
  LiveFrameResult? _velocidades;
  LiveFrameResult? _status;
  LiveFrameResult? _dinamica;

  @override
  void initState() {
    super.initState();
    _atualizar();
  }

  Future<void> _atualizar() async {
    setState(() {
      _variante = null;
      _velocidades = null;
      _status = null;
      _dinamica = null;
    });
    final variante = await widget.service.readAbsEspVehicleVariant();
    final velocidades = await widget.service.readAbsEspSpeeds();
    final status = await widget.service.readAbsEspSystemStatus();
    final dinamica = await widget.service.readEspDynamics();
    if (!mounted) return;
    setState(() {
      _variante = variante;
      _velocidades = velocidades;
      _status = status;
      _dinamica = dinamica;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ABS/ESP - dados ao vivo'),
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
              LiveFrameSection(titulo: 'Variante do veiculo configurada', resultado: _variante),
              const SizedBox(height: 8),
              LiveFrameSection(titulo: 'Velocidade das rodas', resultado: _velocidades),
              const SizedBox(height: 8),
              LiveFrameSection(titulo: 'Status geral (ABS/ESP/freio)', resultado: _status),
              const SizedBox(height: 8),
              LiveFrameSection(titulo: 'Dinamica do veiculo (so se tiver ESP)', resultado: _dinamica),
              const SizedBox(height: 16),
              const Text(
                'Rotinas de sangria de freio, teste de circuito hidraulico e calibracao do sensor '
                'de guinada nao estao implementadas nesta etapa - mexem fisicamente no sistema de '
                'freio.',
                style: TextStyle(fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
