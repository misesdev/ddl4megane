import 'package:material_ui/material_ui.dart';

import '../services/diagnostic_models.dart';
import '../services/diagnostic_service.dart';
import 'report_screen.dart';
import 'widgets/disconnect_action.dart';
import 'widgets/live_frame_section.dart';

/// Tela de dados ao vivo do ar-condicionado: configuracao e status de
/// funcionamento. So leitura.
class AcLiveScreen extends StatefulWidget {
  const AcLiveScreen({super.key, required this.service});

  final DiagnosticService service;

  @override
  State<AcLiveScreen> createState() => _AcLiveScreenState();
}

class _AcLiveScreenState extends State<AcLiveScreen> {
  LiveFrameResult? _config;
  LiveFrameResult? _info1;
  LiveFrameResult? _info2;

  @override
  void initState() {
    super.initState();
    _atualizar();
  }

  Future<void> _atualizar() async {
    setState(() {
      _config = null;
      _info1 = null;
      _info2 = null;
    });
    final config = await widget.service.readAcConfig();
    final info1 = await widget.service.readAcInfo1();
    final info2 = await widget.service.readAcInfo2();
    if (!mounted) return;
    setState(() {
      _config = config;
      _info1 = info1;
      _info2 = info2;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ar-condicionado - dados ao vivo'),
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
              LiveFrameSection(titulo: 'Configuracao', resultado: _config),
              const SizedBox(height: 8),
              LiveFrameSection(titulo: 'Temperaturas e tensao', resultado: _info1),
              const SizedBox(height: 8),
              LiveFrameSection(titulo: 'Status de funcionamento', resultado: _info2),
            ],
          ),
        ),
      ),
    );
  }
}
