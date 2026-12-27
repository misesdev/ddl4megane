import 'package:material_ui/material_ui.dart';
import 'package:obd_protocol/obd_protocol.dart';

import '../app_theme.dart';
import '../services/diagnostic_models.dart';
import '../services/diagnostic_service.dart';
import 'abs_esp_live_screen.dart';
import 'ac_live_screen.dart';
import 'airbag_crash_screen.dart';
import 'dtc_reading_screen.dart';
import 'eps_calibration_screen.dart';
import 'motor_live_data_screen.dart';
import 'report_screen.dart';
import 'widgets/disconnect_action.dart';

/// Terceira tela: identifica cada central do catalogo, uma por vez, com
/// tempo limite - uma central sem resposta nao trava as outras.
class EcuIdentificationScreen extends StatefulWidget {
  const EcuIdentificationScreen({super.key, required this.service});

  final DiagnosticService service;

  @override
  State<EcuIdentificationScreen> createState() => _EcuIdentificationScreenState();
}

class _EcuIdentificationScreenState extends State<EcuIdentificationScreen> {
  List<EcuIdentificationResult>? _results;

  @override
  void initState() {
    super.initState();
    _identificar();
  }

  Future<void> _identificar() async {
    setState(() => _results = null);
    final results = await widget.service.identifyEcus();
    if (!mounted) return;
    setState(() => _results = results);
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Identificacao das centrais'),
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
        child: results == null
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _identificar,
                child: ListView.builder(
                  itemCount: results.length,
                  itemBuilder: (context, index) => _buildTile(context, results[index]),
                ),
              ),
      ),
    );
  }

  Widget _buildTile(BuildContext context, EcuIdentificationResult r) {
    final respondeu = r.respondeu;
    final icon = respondeu ? Icons.check_circle : Icons.cancel;
    final color = respondeu ? StatusColors.ok : StatusColors.erro;
    final speedLabel = switch (r.speedFound) {
      null => 'sem resposta',
      CanBusSpeed.kbps500 => '500 kbps',
      CanBusSpeed.kbps250 => '250 kbps',
    };

    Widget? atalho;
    if (respondeu && r.central.id == 'EPS') {
      atalho = IconButton(
        tooltip: 'Calibracao / dados ao vivo da EPS',
        icon: const Icon(Icons.settings_suggest_outlined),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => EpsCalibrationScreen(service: widget.service)),
        ),
      );
    } else if (respondeu && r.central.id == 'Motor') {
      atalho = IconButton(
        tooltip: 'Dados ao vivo do motor',
        icon: const Icon(Icons.speed),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => MotorLiveDataScreen(service: widget.service)),
        ),
      );
    } else if (respondeu && r.central.id == 'Airbag') {
      atalho = IconButton(
        tooltip: 'Dados de colisao do airbag',
        icon: const Icon(Icons.history),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => AirbagCrashScreen(service: widget.service)),
        ),
      );
    } else if (respondeu && r.central.id == 'AbsEsp') {
      atalho = IconButton(
        tooltip: 'Dados ao vivo do ABS/ESP',
        icon: const Icon(Icons.speed),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => AbsEspLiveScreen(service: widget.service)),
        ),
      );
    } else if (respondeu && r.central.id == 'ArCondicionado') {
      atalho = IconButton(
        tooltip: 'Dados ao vivo do ar-condicionado',
        icon: const Icon(Icons.ac_unit),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => AcLiveScreen(service: widget.service)),
        ),
      );
    }

    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(r.central.nome),
      subtitle: Text('${r.central.enderecoEnvio} -> ${r.central.enderecoResposta}  -  $speedLabel'),
      trailing: respondeu
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ?atalho,
                const Icon(Icons.chevron_right),
              ],
            )
          : null,
      onTap: respondeu
          ? () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => DtcReadingScreen(service: widget.service, central: r.central),
                ),
              )
          : null,
    );
  }
}
