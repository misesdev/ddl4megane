import 'package:obd_protocol/obd_protocol.dart';
import 'package:test/test.dart';

List<int> _dataOfLength(int length, Map<int, int> overrides) {
  final data = List<int>.filled(length, 0);
  overrides.forEach((index, value) => data[index] = value);
  return data;
}

void main() {
  group('resumo de status do airbag (21 02)', () {
    test('decodifica crash detectado e contadores', () {
      final data = _dataOfLength(22, {
        1: 0x20, // byte3: bit5 (crash detectado) = 1 -> 0x20
        5: 0x05, // byte7: numero de falhas presentes = 5
      });
      final readings = readFrame(kAirbagStatusSummaryFields, data);
      String categoriaDe(String nome) => readings.firstWhere((r) => r.field.nome == nome).valorCategorico!;
      double valorDe(String nome) => readings.firstWhere((r) => r.field.nome == nome).valorNumerico!;

      expect(categoriaDe('Crash detectado'), 'Sim');
      expect(valorDe('Numero de falhas presentes'), 5);
    });
  });

  group('telegrama de crash do airbag (21 A2)', () {
    test('decodifica velocidade e freio no momento do crash', () {
      final data = _dataOfLength(49, {});
      data[27] = 0x27; data[28] = 0x10; // velocidade em t = 0x2710=10000/100=100km/h
      data[33] = 0x01; // freio em t = acionado
      final readings = readFrame(kAirbagCrashTelegramFields, data);
      expect(readings.firstWhere((r) => r.field.nome == 'Velocidade do veiculo (t)').valorNumerico, closeTo(100.0, 0.001));
      expect(readings.firstWhere((r) => r.field.nome == 'Freio (t)').valorCategorico, 'Freio acionado');
    });
  });

  group('velocidades de roda do ABS/ESP (21 04)', () {
    test('decodifica as 4 rodas + veiculo', () {
      final data = _dataOfLength(11, {});
      data[1] = 0x1F; data[2] = 0x40; // 0x1F40=8000/100=80km/h
      final readings = readFrame(kAbsEspSpeedsFields, data);
      expect(readings.first.valorNumerico, closeTo(80.0, 0.001));
    });
  });

  group('dinamica do ESP (21 07)', () {
    test('decodifica angulo do volante', () {
      final data = _dataOfLength(8, {1: 0x80, 2: 0x63}); // 0x8063=32867 -> (32867-32767)/10=10.0
      final readings = readFrame(kEspDynamicsFields, data);
      expect(readings.first.valorNumerico, closeTo(10.0, 0.001));
    });
  });

  group('variante do veiculo ABS/ESP (21 01)', () {
    test('K4M + cambio manual = codigo 7', () {
      final data = _dataOfLength(2, {1: 7});
      final readings = readFrame(kAbsEspVehicleVariantFields, data);
      expect(readings.first.valorCategorico, contains('K4M'));
    });
  });

  group('ar-condicionado (21 C1 / 21 C2)', () {
    test('decodifica temperaturas', () {
      final data = _dataOfLength(12, {4: 104, 6: 104}); // temp agua/evaporador ~25C-ish
      final readings = readFrame(kAcInfo1Fields, data);
      expect(readings.firstWhere((r) => r.field.nome == 'Temperatura da agua').valorNumerico, closeTo(64.0, 0.001));
    });

    test('decodifica estado do compressor', () {
      final data = _dataOfLength(21, {4: 0x04}); // byte6: bit2-3 = 01 -> ligado
      final readings = readFrame(kAcInfo2Fields, data);
      expect(readings.firstWhere((r) => r.field.nome == 'Compressor').valorCategorico, 'Ligado');
    });
  });
}
