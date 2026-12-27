import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/diagnostic_models.dart';
import '../services/diagnostic_service.dart';
import 'motor_context_screen.dart';
import 'report_screen.dart';
import 'widgets/disconnect_action.dart';
import 'widgets/live_frame_section.dart';

/// Tela de dados ao vivo do motor (`21 A0`) - rotacao, temperaturas,
/// pressoes, etc - e o status do aprendizado flex-fuel (`21 A7`). So
/// leitura. Pode atualizar manualmente ou ligar a atualizacao automatica
/// (a cada 1,5s) enquanto a tela estiver aberta.
class MotorLiveDataScreen extends StatefulWidget {
  const MotorLiveDataScreen({super.key, required this.service});

  final DiagnosticService service;

  @override
  State<MotorLiveDataScreen> createState() => _MotorLiveDataScreenState();
}

class _MotorLiveDataScreenState extends State<MotorLiveDataScreen> {
  LiveFrameResult? _dadosGerais;
  LiveFrameResult? _flexFuel;
  bool _carregando = false;
  bool _autoAtualizar = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _atualizar();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _atualizar() async {
    if (_carregando) return;
    setState(() => _carregando = true);
    final dadosGerais = await widget.service.readMotorLiveFrame();
    final flexFuel = await widget.service.readMotorFlexStatus();
    if (!mounted) return;
    setState(() {
      _dadosGerais = dadosGerais;
      _flexFuel = flexFuel;
      _carregando = false;
    });
  }

  void _alternarAutoAtualizar(bool ligar) {
    setState(() => _autoAtualizar = ligar);
    _timer?.cancel();
    if (ligar) {
      _timer = Timer.periodic(const Duration(milliseconds: 1500), (_) => _atualizar());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dados ao vivo - Motor'),
        actions: [
          IconButton(
            tooltip: 'Atualizar agora',
            icon: const Icon(Icons.refresh),
            onPressed: _carregando ? null : _atualizar,
          ),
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
            SwitchListTile(
              title: const Text('Atualizar automaticamente'),
              subtitle: const Text('A cada 1,5 segundo, enquanto esta tela estiver aberta'),
              value: _autoAtualizar,
              onChanged: _alternarAutoAtualizar,
            ),
            const Divider(height: 1),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _atualizar,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    LiveFrameSection(titulo: 'Parametros gerais', resultado: _dadosGerais),
                    const SizedBox(height: 8),
                    LiveFrameSection(titulo: 'Status flex-fuel (alcool/gasolina)', resultado: _flexFuel),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => MotorContextScreen(service: widget.service)),
                      ),
                      icon: const Icon(Icons.history),
                      label: const Text('Ver contexto da ultima falha (freeze frame)'),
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
