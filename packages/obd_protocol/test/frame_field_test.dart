import 'package:obd_protocol/obd_protocol.dart';
import 'package:test/test.dart';

void main() {
  group('extractRawField', () {
    test('campo de 1 byte inteiro', () {
      final data = [0x00, 0x7B]; // data[1] = 123
      final raw = extractRawField(data, firstByte: 3, bitsCount: 8);
      expect(raw, 123);
    });

    test('campo de 2 bytes, big-endian', () {
      final data = [0x00, 0x01, 0x02]; // data[1..2] = 0x0102 = 258
      final raw = extractRawField(data, firstByte: 3, bitsCount: 16);
      expect(raw, 0x0102);
    });

    test('campo de bits dentro de 1 byte', () {
      final data = [0x38]; // 0b00111000
      expect(extractRawField(data, firstByte: 2, bitOffset: 0, bitsCount: 2), 0);
      expect(extractRawField(data, firstByte: 2, bitOffset: 2, bitsCount: 2), 2);
      expect(extractRawField(data, firstByte: 2, bitOffset: 4, bitsCount: 2), 3);
      expect(extractRawField(data, firstByte: 2, bitOffset: 6, bitsCount: 2), 0);
    });
  });

  group('readField', () {
    test('campo numerico com formula (step + offset)', () {
      const field = FrameField(nome: 'teste', firstByte: 3, bitsCount: 8, step: 0.032, offset: 8.0, unidade: 'V');
      final reading = readField(field, [0x00, 188]);
      expect(reading.rawValue, 188);
      expect(reading.valorNumerico, closeTo(14.016, 0.001));
      expect(field.escalaConfirmada, isTrue);
    });

    test('campo com step + offset + divideBy juntos: (bruto*step+offset)/divideBy', () {
      // Angulo do volante do ESP: (bruto - 32767) / 10. bruto=32867 -> 10.0 graus.
      const field = FrameField(nome: 'teste', firstByte: 3, bitsCount: 16, offset: -32767.0, divideBy: 10.0, unidade: 'graus');
      final reading = readField(field, [0x00, 0x80, 0x63]); // 0x8063 = 32867
      expect(reading.valorNumerico, closeTo(10.0, 0.001));
    });

    test('campo com sinal negativo', () {
      const field = FrameField(nome: 'teste', firstByte: 3, bitsCount: 8, signed: true, divideBy: 10, unidade: 'N.m');
      // 0xF6 = -10 em complemento de 2 (8 bits) -> /10 = -1.0
      final reading = readField(field, [0x00, 0xF6]);
      expect(reading.rawValue, -10);
      expect(reading.valorNumerico, closeTo(-1.0, 0.001));
    });

    test('campo sem formula documentada: mostra bruto, escalaConfirmada falsa', () {
      const field = FrameField(nome: 'teste', firstByte: 3, bitsCount: 16, unidade: 'rpm');
      final reading = readField(field, [0x00, 0x03, 0x20]);
      expect(reading.rawValue, 800);
      expect(reading.valorNumerico, 800.0);
      expect(field.escalaConfirmada, isFalse);
    });

    test('campo categorico devolve texto da lista', () {
      final field = FrameField(
        nome: 'teste',
        firstByte: 2,
        bitOffset: 4,
        bitsCount: 2,
        lista: const {0: 'a', 1: 'b', 2: 'c', 3: 'd'},
      );
      final reading = readField(field, [0x38]);
      expect(reading.valorCategorico, 'd');
      expect(reading.valorNumerico, isNull);
    });
  });

  group('quadro ao vivo da EPS (21 01)', () {
    test('decodifica um quadro de exemplo corretamente', () {
      final data = [
        0x01, // LID ecoado
        0x0C, 0x00, // Voltage = 3072 / 256 = 12.0 V
        0x0F, // Torque = 15 / 10 = 1.5 N.m
        0x00, 0x32, // Angle = 50 / 10 = 5.0 graus
        0x00, 0x00, // Velocity Steering = 0
        0x05, // Power assistance = 5 A
        0x05, // Consigned Power = 5 A
        0x0F, // Consigned Torque = 1.5 N.m
        0x23, // EPAS Temperature = 35 C
        0x00, // Derating level = 0%
        0x00, 0x00, // Vehicle speed = 0
        0x38, // bits: fault=0, engine=2, calibration=3, reverse=0
      ];

      final readings = readFrame(kEpsLiveFrameFields, data);
      double valorDe(String nome) => readings.firstWhere((r) => r.field.nome == nome).valorNumerico!;
      String categoriaDe(String nome) => readings.firstWhere((r) => r.field.nome == nome).valorCategorico!;

      expect(valorDe('Tensao de alimentacao'), closeTo(12.0, 0.001));
      expect(valorDe('Torque no sensor'), closeTo(1.5, 0.001));
      expect(valorDe('Angulo do sensor'), closeTo(5.0, 0.001));
      expect(categoriaDe('Status de calibracao'), 'Calibrado e inicializado');
      expect(categoriaDe('Estado do motor (assistencia)'), 'Motor girando');
      expect(categoriaDe('Indicador de falha'), 'Modo normal');
      expect(categoriaDe('Marcha a re'), 'Nao engatada');
    });
  });

  group('quadro ao vivo do motor (21 A0)', () {
    test('decodifica um quadro de exemplo corretamente', () {
      final data = [
        0xA0, // LID ecoado
        188, // tensao bateria
        0x00, // sem campo
        104, // temp ar
        0x3A, 0x98, // pressao coletor
        27, // depressao altimetrica
        0x03, 0x20, // regime motor = 800
        0x03, 0x20, // regime consigna ralenti = 800
        0x00, // correcao regime ralenti
        0x00, // velocidade veiculo
        0x00, // sem campo
        0x3A, 0x98, // pressao sobrealimentacao
        90, // avanco ignicao
        0x00, // correcao avanco detonacao
        0x00, // comando wastegate
        0x00, // pressao climatizacao
        0x01, 0xA0, // temp agua = 416
        0x00, // pwm eletrovalvula
        0x00, 0x00, // campo nao decodificado (correctif exotico)
        0x00, 0x00, // correcao adaptativa combustivel exotico
      ];

      final readings = readFrame(kMotorLiveFrameFields, data);
      double valorDe(String nome) => readings.firstWhere((r) => r.field.nome == nome).valorNumerico!;

      expect(valorDe('Tensao da bateria'), closeTo(14.016, 0.001));
      expect(valorDe('Temperatura do ar de admissao'), closeTo(25.0, 0.001));
      expect(valorDe('Rotacao do motor'), closeTo(800.0, 0.001));
      expect(valorDe('Temperatura do liquido de arrefecimento'), closeTo(90.0, 0.001));
      expect(valorDe('Avanco de ignicao'), closeTo(10.125, 0.001));
    });
  });
}
