import 'package:obd_protocol/obd_protocol.dart';
import 'package:test/test.dart';

void main() {
  group('parseKwpResponse', () {
    test('resposta positiva: SID + 0x40 e os dados (inclui sub-funcao ecoada)', () {
      final result = parseKwpResponse([0x61, 0x80, 0x01, 0x02]);
      expect(result, isA<KwpPositiveResponse>());
      final positive = result as KwpPositiveResponse;
      expect(positive.serviceId, 0x21);
      expect(positive.data, [0x80, 0x01, 0x02]);
    });

    test('resposta negativa generica (7F, NRC conhecido)', () {
      final result = parseKwpResponse([0x7F, 0x17, 0x31]);
      expect(result, isA<KwpNegativeResponse>());
      final negative = result as KwpNegativeResponse;
      expect(negative.requestedServiceId, 0x17);
      expect(negative.nrc, 0x31);
      expect(negative.description, isNotNull);
    });

    test('resposta negativa com NRC desconhecido nao inventa descricao', () {
      final result = parseKwpResponse([0x7F, 0x17, 0x99]) as KwpNegativeResponse;
      expect(result.description, isNull);
    });

    test('resposta pendente (NRC 0x78) vira KwpPending', () {
      final result = parseKwpResponse([0x7F, 0x17, 0x78]);
      expect(result, isA<KwpPending>());
      expect((result as KwpPending).requestedServiceId, 0x17);
    });

    test('resposta vazia lanca excecao', () {
      expect(() => parseKwpResponse([]), throwsArgumentError);
    });
  });

  group('KwpRequest', () {
    test('monta bytes e hex a partir de SID + dados', () {
      final request = KwpRequest(0x17, [0xFF, 0x00]);
      expect(request.toBytes(), [0x17, 0xFF, 0x00]);
      expect(request.toHex(), '17FF00');
    });

    test('fromBytes separa SID do resto', () {
      final request = KwpRequest.fromBytes([0x21, 0x80]);
      expect(request.serviceId, 0x21);
      expect(request.data, [0x80]);
    });
  });
}
