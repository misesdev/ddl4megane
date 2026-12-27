import 'package:material_ui/material_ui.dart';

import '../services/diagnostic_models.dart';
import '../services/diagnostic_service.dart';
import 'report_screen.dart';
import 'widgets/disconnect_action.dart';
import 'widgets/live_frame_section.dart';

/// Tela de dados de colisao do airbag: resumo rapido (ja disparou? a
/// central precisa ser trocada?) e os 2 telegramas de crash guardados.
/// So leitura.
class AirbagCrashScreen extends StatefulWidget {
  const AirbagCrashScreen({super.key, required this.service});

  final DiagnosticService service;

  @override
  State<AirbagCrashScreen> createState() => _AirbagCrashScreenState();
}

class _AirbagCrashScreenState extends State<AirbagCrashScreen> {
  LiveFrameResult? _resumo;
  LiveFrameResult? _telegrama1;
  LiveFrameResult? _telegrama2;

  @override
  void initState() {
    super.initState();
    _atualizar();
  }

  Future<void> _atualizar() async {
    setState(() {
      _resumo = null;
      _telegrama1 = null;
      _telegrama2 = null;
    });
    final resumo = await widget.service.readAirbagStatusSummary();
    final telegrama1 = await widget.service.readAirbagCrashTelegram(numero: 1);
    final telegrama2 = await widget.service.readAirbagCrashTelegram(numero: 2);
    if (!mounted) return;
    setState(() {
      _resumo = resumo;
      _telegrama1 = telegrama1;
      _telegrama2 = telegrama2;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Airbag - dados de colisao'),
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
              LiveFrameSection(titulo: 'Resumo (disparou? precisa trocar?)', resultado: _resumo),
              const SizedBox(height: 8),
              LiveFrameSection(titulo: 'Telegrama de colisao 1', resultado: _telegrama1),
              const SizedBox(height: 8),
              LiveFrameSection(titulo: 'Telegrama de colisao 2', resultado: _telegrama2),
              const SizedBox(height: 16),
              const Text(
                'Nao foi possivel decodificar com seguranca quais linhas pirotecnicas dispararam '
                '(o arquivo de origem nao documenta o significado dos bits) - essa informacao nao '
                'esta nesta tela para nao arriscar um palpite.',
                style: TextStyle(fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
