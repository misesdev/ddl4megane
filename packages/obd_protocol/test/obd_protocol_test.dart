import 'dart:async';

import 'package:obd_protocol/obd_protocol.dart';
import 'package:test/test.dart';

/// Transporte falso para testar o [Elm327Driver] sem nenhum hardware real.
class FakeTransport implements ObdTransport {
  FakeTransport(this.scriptedResponses);

  /// Fila de respostas que o "adaptador" vai devolver, na ordem em que os
  /// comandos chegarem. `null` simula ausencia de resposta (timeout).
  final List<String?> scriptedResponses;
  final List<String> sentCommands = [];

  @override
  Future<String> sendRaw(String command, {Duration timeout = const Duration(seconds: 2)}) async {
    sentCommands.add(command);
    if (scriptedResponses.isEmpty) return '';
    final next = scriptedResponses.removeAt(0);
    return next ?? '';
  }

  @override
  Future<void> close() async {}
}

void main() {
  group('Elm327Driver.testAdapter', () {
    test('classifica aceito, recusado e sem resposta', () async {
      final transport = FakeTransport(['OK\r\r>', '?\r\r>', '']);
      final driver = Elm327Driver(transport);

      final results = await driver.testAdapter(commands: const [
        AtCommand('ATE0', AtCommandCategory.formatoResposta, 'teste 1'),
        AtCommand('ATXX', AtCommandCategory.formatoResposta, 'teste 2'),
        AtCommand('ATYY', AtCommandCategory.formatoResposta, 'teste 3'),
      ]);

      expect(results[0].outcome, AtCommandOutcome.accepted);
      expect(results[1].outcome, AtCommandOutcome.rejected);
      expect(results[2].outcome, AtCommandOutcome.noResponse);
    });
  });

  group('Elm327Driver.connectToCanEcu', () {
    test('acha a velocidade certa quando a primeira falha', () async {
      final transport = FakeTransport([
        'OK\r>', // ATSP6
        'OK\r>', // ATSH7E0
        'OK\r>', // ATCRA7E8
        'OK\r>', // ATFCSH7E0
        'OK\r>', // ATFCSD300000
        'OK\r>', // ATFCSM1
        'UNABLE TO CONNECT\r\r>', // 10C0 em 500k falha
        'OK\r>', // ATSP8
        'OK\r>', // ATSH7E0
        'OK\r>', // ATCRA7E8
        'OK\r>', // ATFCSH7E0
        'OK\r>', // ATFCSD300000
        'OK\r>', // ATFCSM1
        '50 C0\r\r>', // 10C0 em 250k funciona
      ]);
      final driver = Elm327Driver(transport);

      final speed = await driver.connectToCanEcu(txId: '7E0', rxId: '7E8');
      expect(speed, CanBusSpeed.kbps250);
    });

    test('devolve null se nenhuma velocidade responder (nao trava)', () async {
      final transport = FakeTransport(List.generate(14, (_) => 'UNABLE TO CONNECT\r\r>'));
      final driver = Elm327Driver(transport);

      final speed = await driver.connectToCanEcu(txId: '742', rxId: '762');
      expect(speed, isNull);
    });

    test('configura o controle de fluxo (SH/SD/SM) antes de pedir a sessao - clones descartam '
        'respostas de varios quadros CAN sem isso', () async {
      final transport = FakeTransport(['OK\r>', 'OK\r>', 'OK\r>', 'OK\r>', 'OK\r>', 'OK\r>', '50 C0\r\r>']);
      final driver = Elm327Driver(transport);

      await driver.connectToCanEcu(txId: '7E0', rxId: '7E8', speedsToTry: const [CanBusSpeed.kbps500]);

      expect(transport.sentCommands, [
        'ATSP6',
        'ATSH7E0',
        'ATCRA7E8',
        'ATFCSH7E0',
        'ATFCSD300000',
        'ATFCSM1',
        '10C0',
      ]);
    });
  });

  group('Elm327Driver.sendKwpRequest', () {
    test('resposta positiva direta', () async {
      final transport = FakeTransport(['61 80 01 02\r\r>']);
      final driver = Elm327Driver(transport);

      final result = await driver.sendKwpRequest([0x21, 0x80]);
      expect(result, isA<ObdExchangeOk>());
      final ok = result as ObdExchangeOk;
      expect(ok.kwp, isA<KwpPositiveResponse>());
    });

    test('resposta pendente seguida da resposta real', () async {
      final transport = FakeTransport([
        '7F 17 78\r\r>', // pedido original: pendente
        '57 01 94 02 08\r\r>', // nova leitura: resposta real
      ]);
      final driver = Elm327Driver(transport);

      final result = await driver.sendKwpRequest([0x17, 0xFF, 0x00]);
      expect(result, isA<ObdExchangeOk>());
      final ok = result as ObdExchangeOk;
      expect(ok.kwp, isA<KwpPositiveResponse>());
    });

    test('erro de transporte (NO DATA) e repassado sem virar excecao', () async {
      final transport = FakeTransport(['NO DATA\r\r>']);
      final driver = Elm327Driver(transport);

      final result = await driver.sendKwpRequest([0x17, 0xFF, 0x00]);
      expect(result, isA<ObdExchangeTransportError>());
      expect((result as ObdExchangeTransportError).kind, AdapterErrorKind.noData);
    });

    test('resposta negativa (7F) nao e tratada como erro de transporte', () async {
      final transport = FakeTransport(['7F 17 31\r\r>']);
      final driver = Elm327Driver(transport);

      final result = await driver.sendKwpRequest([0x17, 0xFF, 0x00]);
      expect(result, isA<ObdExchangeOk>());
      expect((result as ObdExchangeOk).kwp, isA<KwpNegativeResponse>());
    });
  });
}
