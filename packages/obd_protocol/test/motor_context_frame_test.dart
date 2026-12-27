import 'package:obd_protocol/obd_protocol.dart';
import 'package:test/test.dart';

/// Monta um array de dados (convencao "sem SID", igual a resposta do
/// driver) com [length] bytes, todos zero, e depois aplica [overrides]
/// (indice 0-based dentro do array `data`, nao o `firstbyte` da fonte).
List<int> _dataOfLength(int length, Map<int, int> overrides) {
  final data = List<int>.filled(length, 0);
  overrides.forEach((index, value) => data[index] = value);
  return data;
}

void main() {
  group('quadro de contadores de contexto (12 00 04 00 00)', () {
    test('decodifica contadores e o DTC associado', () {
      final data = _dataOfLength(13, {
        1: 0x05, // status da falha
        2: 0x00, 3: 0x03, // numero de aparicoes = 3
        4: 0x00, 5: 0x64, // km desde memorizacao = 100
        6: 0x00, 7: 0x01, // resets motor girando = 1
        8: 0x00, 9: 0x02, // resets a quente = 2
        11: 0x01, 12: 0x20, // DTC bruto = 0x0120 -> P0120
      });

      final readings = readFrame(kMotorContextCountersFields, data);
      double valorDe(String nome) => readings.firstWhere((r) => r.field.nome == nome).valorNumerico!;
      expect(valorDe('Numero de vezes desde a memorizacao'), 3);
      expect(valorDe('Quilometragem desde a memorizacao'), 100);

      final dtcBytes = extractRawField(data, firstByte: kMotorContextCountersDtcFirstByte, bitsCount: 16);
      final dtc = DtcCode.fromBytes((dtcBytes >> 8) & 0xFF, dtcBytes & 0xFF);
      expect(dtc.code, 'P0120');
    });
  });

  group('quadro de snapshot do motor (12 01/02/03 04 00 00)', () {
    test('decodifica temperaturas, rpm e pedais - mesmo layout nos 3 pedidos', () {
      final data = _dataOfLength(26, {});
      // Indice = firstbyte - 2, para bater com kMotorContextSnapshotFields.
      data[2] = 0x00; // pressao coletor (firstByte 4)
      data[3] = 0x00; // pressao sobrealimentacao (firstByte 5)
      data[4] = 104; // temp agua (firstByte 6) = 25C
      data[5] = 104; // temp ar (firstByte 7) = 25C
      data[6] = 188; // tensao bateria (firstByte 8) = 14.016V
      data[7] = 25; // rotacao (firstByte 9) = 800 rpm
      data[8] = 0x00; // velocidade (firstByte 10)
      data[13] = 90; // avanco cartografico (firstByte 15) = 10.125 graus
      data[14] = 90; // avanco aplicado (firstByte 16) = 10.125 graus
      data[21] = 0x80; // pedal de freio (firstByte 23, bit7=1) = "Sim"
      data[22] = 0x00; // pedal de embreagem (firstByte 24, bit7=0) = "Nao"
      data[24] = 0x01; // DTC alto (firstByte 26)
      data[25] = 0x20; // DTC baixo

      final readings = readFrame(kMotorContextSnapshotFields, data);
      double valorDe(String nome) => readings.firstWhere((r) => r.field.nome == nome).valorNumerico!;
      String categoriaDe(String nome) => readings.firstWhere((r) => r.field.nome == nome).valorCategorico!;

      expect(valorDe('Temperatura da agua'), closeTo(25.0, 0.001));
      expect(valorDe('Rotacao do motor'), closeTo(800.0, 0.001));
      expect(valorDe('Avanco cartografico'), closeTo(10.125, 0.001));
      expect(categoriaDe('Pedal de freio pressionado'), 'Sim');
      expect(categoriaDe('Pedal de embreagem pressionado'), 'Nao');

      final dtcBytes = extractRawField(data, firstByte: kMotorContextSnapshotDtcFirstByte, bitsCount: 16);
      final dtc = DtcCode.fromBytes((dtcBytes >> 8) & 0xFF, dtcBytes & 0xFF);
      expect(dtc.code, 'P0120');
    });
  });

  group('quadro flex-fuel (21 A7)', () {
    test('decodifica os 4 bits do byte 23', () {
      // firstByte 23 -> indice 21. bit0=1 (com alcool), bit1=1
      // (aprendendo), bit2=0 (nao concluido), bit3=1 (rele ativo).
      final data = _dataOfLength(22, {21: 0x0B});
      final readings = readFrame(kMotorFlexFrameFields, data);
      String categoriaDe(String nome) => readings.firstWhere((r) => r.field.nome == nome).valorCategorico!;

      expect(categoriaDe('Configuracao flex-fuel (versao alcool)'), 'Com');
      expect(categoriaDe('Aprendizado do teor de alcool em andamento'), 'Sim');
      expect(categoriaDe('Aprendizado do teor de alcool ja concluido'), 'Nao');
      expect(categoriaDe('Comando do rele da bomba do reservatorio adicional'), 'Ativo');
    });
  });
}
