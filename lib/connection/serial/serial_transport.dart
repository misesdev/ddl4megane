import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_libserialport/flutter_libserialport.dart';
import 'package:obd_protocol/obd_protocol.dart';

import '../connection_exceptions.dart';

/// Implementacao de [ObdTransport] sobre porta serial de verdade.
///
/// Serve tanto para porta COM comum quanto para Bluetooth classico
/// pareado: no Windows, um dispositivo Bluetooth SPP pareado tambem
/// aparece como porta COM do sistema, entao e a mesma implementacao por
/// baixo (decisao tomada com o usuario para esta etapa).
class SerialTransport implements ObdTransport {
  SerialTransport(this.portName, {this.baudRate = 38400});

  final String portName;
  final int baudRate;

  SerialPort? _port;
  SerialPortReader? _reader;
  StreamSubscription<Uint8List>? _subscription;
  final List<int> _incoming = [];
  Completer<String>? _pending;

  bool get isOpen => _port?.isOpen ?? false;

  /// Abre a porta e comeca a escutar. Lanca [ConnectionLostException] se
  /// nao conseguir abrir (porta ocupada, removida, etc.).
  Future<void> open() async {
    final port = SerialPort(portName);
    if (!port.openReadWrite()) {
      port.dispose();
      throw ConnectionLostException('Nao foi possivel abrir a porta $portName.');
    }

    final config = SerialPortConfig()
      ..baudRate = baudRate
      ..bits = 8
      ..parity = SerialPortParity.none
      ..stopBits = 1
      ..setFlowControl(SerialPortFlowControl.none);
    port.config = config;

    _port = port;
    _reader = SerialPortReader(port);
    _subscription = _reader!.stream.listen(_onData, onError: _onError);
  }

  void _onData(Uint8List chunk) {
    _incoming.addAll(chunk);
    final text = latin1.decode(_incoming);
    if (text.contains('>')) {
      _incoming.clear();
      _pending?.complete(text);
      _pending = null;
    }
  }

  void _onError(Object error, StackTrace stackTrace) {
    _pending?.completeError(ConnectionLostException('Erro na porta serial: $error'));
    _pending = null;
  }

  @override
  Future<String> sendRaw(String command, {Duration timeout = const Duration(seconds: 2)}) async {
    final port = _port;
    if (port == null || !port.isOpen) {
      throw ConnectionLostException('Porta serial nao esta aberta.');
    }
    if (_pending != null) {
      throw StateError('Ja existe um comando aguardando resposta nesta porta.');
    }

    final completer = Completer<String>();
    _pending = completer;

    try {
      final bytes = Uint8List.fromList(latin1.encode('$command\r'));
      port.write(bytes, timeout: 500);
    } catch (e) {
      // Se a escrita falhar (ex: Bluetooth caiu no meio), nao deixa o
      // `_pending` travado para sempre - sem isso, toda tentativa
      // seguinte batia no erro "ja existe um comando aguardando
      // resposta", mesmo depois de reconectar.
      _pending = null;
      _incoming.clear();
      throw ConnectionLostException('Erro ao escrever na porta serial: $e');
    }

    return completer.future.timeout(
      timeout,
      onTimeout: () {
        _pending = null;
        _incoming.clear();
        return '';
      },
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    _subscription = null;
    _reader?.close();
    _reader = null;
    _port?.close();
    _port?.dispose();
    _port = null;
  }
}
