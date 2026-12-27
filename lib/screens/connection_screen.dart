import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:obd_protocol/obd_protocol.dart';

import '../catalog/catalog_service.dart';
import '../connection/connection_exceptions.dart';
import '../connection/serial/serial_port_info.dart';
import '../connection/serial/serial_transport.dart';
import '../connection/simulator/simulator_scenario.dart';
import '../connection/simulator/simulator_transport.dart';
import '../logging/exchange_log.dart';
import '../logging/session_file_logger.dart';
import '../services/diagnostic_service.dart';
import 'adapter_test_screen.dart';
import 'report_history_screen.dart';

enum _ConnectionMode { simulador, serial }

/// Primeira tela: escolher porta COM/Bluetooth classico ou o simulador,
/// com estado claro (conectando, erro).
class ConnectionScreen extends StatefulWidget {
  const ConnectionScreen({super.key});

  /// So para teste: evita que o log automatico grave de verdade na pasta
  /// onde o executavel de teste esta rodando (ex: cache do SDK Flutter)
  /// - fora de teste, isto fica sempre `null` e o log vai para a pasta
  /// de instalacao de verdade.
  @visibleForTesting
  static Directory? debugInstallDirectoryOverride;

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  _ConnectionMode _mode = _ConnectionMode.simulador;
  SimulatorScenario _scenario = SimulatorScenario.tudoNormal;
  List<SerialPortInfo> _ports = const [];
  SerialPortInfo? _selectedPort;
  bool _conectando = false;
  String? _erro;

  // So procura portas quando o usuario escolhe o modo serial - evita
  // depender da biblioteca nativa de porta serial quando o simulador
  // basta (e evita travar caso essa biblioteca nao esteja disponivel).
  void _atualizarPortas() {
    List<SerialPortInfo> ports;
    try {
      ports = listAvailableSerialPorts();
    } catch (_) {
      ports = const [];
    }
    setState(() {
      _ports = ports;
      if (!_ports.contains(_selectedPort)) {
        _selectedPort = _ports.isEmpty ? null : _ports.first;
      }
    });
  }

  Future<void> _conectar() async {
    setState(() {
      _conectando = true;
      _erro = null;
    });

    ObdTransport? transport;
    try {
      if (_mode == _ConnectionMode.simulador) {
        transport = SimulatorTransport(scenario: _scenario);
      } else {
        final portInfo = _selectedPort;
        if (portInfo == null) {
          throw ConnectionLostException('Escolha uma porta antes de conectar.');
        }
        final serial = SerialTransport(portInfo.name);
        await serial.open();
        transport = serial;
      }

      // Log automatico em arquivo: grava cada comando/resposta no disco
      // na hora, sobrevive a uma queda de conexao ou travamento - nao
      // depende do usuario lembrar de salvar o relatorio depois.
      final fileLogger = await SessionFileLogger.open(
        installDirectoryOverride: ConnectionScreen.debugInstallDirectoryOverride,
      );
      final log = ExchangeLog(onEntry: fileLogger.logEntry);

      final catalog = await const CatalogService().load();
      final driver = Elm327Driver(transport);
      final service = DiagnosticService(driver: driver, catalog: catalog, log: log, logFilePath: fileLogger.path);
      await service.initializeAdapter();

      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => AdapterTestScreen(service: service)),
      );
    } catch (e) {
      // Se algo deu errado depois de abrir a porta de verdade, fecha ela
      // antes de mostrar o erro - senao a proxima tentativa de conectar
      // pode falhar achando que a porta ainda esta em uso.
      await transport?.close();
      setState(() => _erro = _mensagemDeErro(e));
    } finally {
      if (mounted) setState(() => _conectando = false);
    }
  }

  String _mensagemDeErro(Object e) {
    if (e is ConnectionLostException) return e.message;
    return 'Nao foi possivel conectar: $e';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Conectar ao carro')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Renault Megane II - X84', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Etapa 1: somente leitura de codigos de falha.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            RadioGroup<_ConnectionMode>(
              groupValue: _mode,
              onChanged: (v) {
                setState(() => _mode = v!);
                if (_mode == _ConnectionMode.serial) _atualizarPortas();
              },
              child: Column(
                children: [
                  const Card(
                    child: RadioListTile<_ConnectionMode>(
                      title: Text('Simulador (sem carro)'),
                      subtitle: Text('Pratique e teste o aplicativo com dados gravados.'),
                      value: _ConnectionMode.simulador,
                    ),
                  ),
                  if (_mode == _ConnectionMode.simulador)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: DropdownButtonFormField<SimulatorScenario>(
                        initialValue: _scenario,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Cenario do simulador'),
                        items: SimulatorScenario.values
                            .map((s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s.descricao, overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _scenario = v!),
                      ),
                    ),
                  const Card(
                    child: RadioListTile<_ConnectionMode>(
                      title: Text('Porta COM / Bluetooth classico'),
                      subtitle: Text('O adaptador pareado aparece como porta COM no Windows.'),
                      value: _ConnectionMode.serial,
                    ),
                  ),
                  if (_mode == _ConnectionMode.serial) _buildSerialPicker(context),
                ],
              ),
            ),
            const SizedBox(height: 24),
            if (_erro != null)
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(_erro!, style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer)),
                ),
              ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _conectando ? null : _conectar,
              icon: _conectando
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.link),
              label: Text(_conectando ? 'Conectando...' : 'Conectar'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ReportHistoryScreen()),
              ),
              icon: const Icon(Icons.history),
              label: const Text('Ver relatorios anteriores'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSerialPicker(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Portas disponiveis', style: Theme.of(context).textTheme.titleSmall)),
              IconButton(onPressed: _atualizarPortas, icon: const Icon(Icons.refresh), tooltip: 'Atualizar lista'),
            ],
          ),
          if (_ports.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('Nenhuma porta encontrada. Pareie o Bluetooth do adaptador ou ligue o cabo.'),
            )
          else
            RadioGroup<SerialPortInfo>(
              groupValue: _selectedPort,
              onChanged: (v) => setState(() => _selectedPort = v),
              child: Column(
                children: _ports
                    .map(
                      (port) => RadioListTile<SerialPortInfo>(
                        title: Text(port.rotulo),
                        subtitle: port.isBluetooth ? const Text('Bluetooth classico') : null,
                        value: port,
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }
}
