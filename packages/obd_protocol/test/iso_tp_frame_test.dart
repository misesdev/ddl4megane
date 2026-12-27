import 'package:obd_protocol/obd_protocol.dart';
import 'package:test/test.dart';

void main() {
  const encoder = IsoTpEncoder();

  group('IsoTpEncoder', () {
    test('payload curto vira um unico quadro ("single frame")', () {
      final frames = encoder.encode([0x10, 0xC0]);
      expect(frames, hasLength(1));
      expect(frames.first.sublist(0, 2), [0x02, 0x10]);
      expect(frames.first[2], 0xC0);
      expect(frames.first, hasLength(8));
    });

    test('payload de 10 bytes vira primeiro quadro + 1 consecutivo', () {
      final payload = List.generate(10, (i) => i + 1);
      final frames = encoder.encode(payload);
      expect(frames, hasLength(2));

      expect(frames[0][0] & 0xF0, 0x10);
      expect(((frames[0][0] & 0xF) << 8) | frames[0][1], 10);
      expect(frames[0].sublist(2), payload.sublist(0, 6));

      expect(frames[1][0], 0x21);
      expect(frames[1].sublist(1, 5), payload.sublist(6, 10));
    });

    test('quadro de controle de fluxo padrao', () {
      final fc = encoder.flowControlFrame();
      expect(fc[0], 0x30);
      expect(fc[1], 0x00);
      expect(fc[2], 0x00);
    });
  });

  group('IsoTpDecoder', () {
    test('remonta um unico quadro', () {
      final decoder = IsoTpDecoder();
      final result = decoder.addFrame([0x03, 0x41, 0x00, 0xBE, 0, 0, 0, 0]);
      expect(result, [0x41, 0x00, 0xBE]);
    });

    test('remonta primeiro quadro + consecutivos, na ordem certa', () {
      final payload = List.generate(10, (i) => i + 1);
      final frames = encoder.encode(payload);

      final decoder = IsoTpDecoder();
      expect(decoder.addFrame(frames[0]), isNull);
      final result = decoder.addFrame(frames[1]);
      expect(result, payload);
    });

    test('remonta mensagem com varios quadros consecutivos', () {
      final payload = List.generate(20, (i) => i + 1);
      final frames = encoder.encode(payload);
      expect(frames, hasLength(3)); // 1 first (6) + 2 consecutivos (7+7=14)

      final decoder = IsoTpDecoder();
      List<int>? result;
      for (final frame in frames) {
        result = decoder.addFrame(frame) ?? result;
      }
      expect(result, payload);
    });

    test('lanca excecao se a sequencia vier fora de ordem', () {
      final payload = List.generate(20, (i) => i + 1);
      final frames = encoder.encode(payload);

      final decoder = IsoTpDecoder();
      decoder.addFrame(frames[0]);
      // pula o quadro consecutivo de sequencia 1 e manda o de sequencia 2
      expect(() => decoder.addFrame(frames[2]), throwsA(isA<IsoTpException>()));
    });

    test('quadro consecutivo sem primeiro quadro lanca excecao', () {
      final decoder = IsoTpDecoder();
      expect(() => decoder.addFrame([0x21, 1, 2, 3, 4, 5, 6, 7]),
          throwsA(isA<IsoTpException>()));
    });
  });
}
