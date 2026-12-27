import 'package:obd_protocol/obd_protocol.dart';
import 'package:test/test.dart';

void main() {
  group('parseAdapterResponse', () {
    final cases = <String, AdapterErrorKind>{
      'NO DATA': AdapterErrorKind.noData,
      'CAN ERROR': AdapterErrorKind.canError,
      'BUS ERROR': AdapterErrorKind.busError,
      'BUFFER FULL': AdapterErrorKind.bufferFull,
      'UNABLE TO CONNECT': AdapterErrorKind.unableToConnect,
      'STOPPED': AdapterErrorKind.stopped,
      '<RX ERROR': AdapterErrorKind.rxError,
    };

    cases.forEach((raw, expectedKind) {
      test('reconhece "$raw"', () {
        final result = parseAdapterResponse('$raw\r\r>');
        expect(result, isA<AdapterError>());
        expect((result as AdapterError).kind, expectedKind);
      });
    });

    test('reconhece "?" como nao suportado', () {
      final result = parseAdapterResponse('?\r\r>');
      expect(result, isA<AdapterError>());
      expect((result as AdapterError).kind, AdapterErrorKind.unsupported);
    });

    test('resposta vazia vira timeout', () {
      final result = parseAdapterResponse('');
      expect(result, isA<AdapterError>());
      expect((result as AdapterError).kind, AdapterErrorKind.timeout);
    });

    test('dados validos viram AdapterData com as linhas', () {
      final result = parseAdapterResponse('41 00 BE 1F B8 10\r\r>');
      expect(result, isA<AdapterData>());
      expect((result as AdapterData).lines, ['41 00 BE 1F B8 10']);
    });

    test('multiplas linhas de dados sao preservadas', () {
      final result = parseAdapterResponse('7F 17 78\r50 C0\r\r>');
      expect(result, isA<AdapterData>());
      expect((result as AdapterData).lines, ['7F 17 78', '50 C0']);
    });

    group('remonta resposta CAN de varios quadros (bug real do primeiro teste no carro)', () {
      // Formato documentado do chip ELM327 para respostas CAN com mais de 7
      // bytes de dados: 1a linha = contagem total em hex, linhas seguintes
      // "<indice>:<dados>" - sem isso, toda tela de dados ao vivo dava
      // "(erro: unknown)" porque cada linha falhava sozinha como hex invalido.
      test('EPS - dados ao vivo (3 quadros, com preenchimento no ultimo)', () {
        final result = parseAdapterResponse(
          '011\r0:61010C1D02FF\r1:C60000FFFFFF1E\r2:630000CC000000\r\r>',
        );
        expect(result, isA<AdapterData>());
        expect((result as AdapterData).lines, ['61010C1D02FFC60000FFFFFF1E630000CC']);
      });

      test('Airbag - resumo de status (4 quadros)', () {
        final result = parseAdapterResponse(
          '018\r0:61020308040A\r1:02004000305AC3\r2:3D000000008B00\r3:00000000008B00\r\r>',
        );
        expect(result, isA<AdapterData>());
        expect(
          (result as AdapterData).lines,
          ['61020308040A02004000305AC33D000000008B0000000000'],
        );
      });

      test('identificacao do Airbag (4 quadros, caso real do log)', () {
        final result = parseAdapterResponse(
          '01A\r0:618082009624\r1:00143231390000\r2:00000000210000\r3:11110200000000\r\r>',
        );
        expect(result, isA<AdapterData>());
        expect(
          (result as AdapterData).lines,
          ['6180820096240014323139000000000000210000111102000000'],
        );
      });

      test('nao remonta quando os indices nao comecam em 0 ou pulam numero', () {
        final result = parseAdapterResponse('010\r1:61010C1D02FF\r2:C60000FFFFFF1E\r\r>');
        expect(result, isA<AdapterData>());
        expect((result as AdapterData).lines, ['010', '1:61010C1D02FF', '2:C60000FFFFFF1E']);
      });

      test('nao remonta quando a contagem total e maior que os dados recebidos', () {
        final result = parseAdapterResponse('0FF\r0:61010C1D02FF\r\r>');
        expect(result, isA<AdapterData>());
        expect((result as AdapterData).lines, ['0FF', '0:61010C1D02FF']);
      });
    });
  });
}
