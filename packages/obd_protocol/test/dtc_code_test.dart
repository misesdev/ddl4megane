import 'package:obd_protocol/obd_protocol.dart';
import 'package:test/test.dart';

void main() {
  group('DtcCode.fromRawHex', () {
    test('9402 -> B1402 (confirmado pelo usuario, central do painel)', () {
      expect(DtcCode.fromRawHex('9402').code, 'B1402');
    });

    test('5602 -> C1602 (confirmado pelo usuario, central da direcao)', () {
      expect(DtcCode.fromRawHex('5602').code, 'C1602');
    });

    test('bits 00 geram letra P (powertrain)', () {
      // 0000 0000 0100 0000 -> P0040
      expect(DtcCode.fromRawHex('0040').code, 'P0040');
    });

    test('bits 11 geram letra U (network)', () {
      // 1100 0000 0000 0001 -> U0001
      expect(DtcCode.fromRawHex('C001').code, 'U0001');
    });

    test('digitos hexadecimais (A-F) sao preservados', () {
      final code = DtcCode.fromBytes(0x0A, 0xBC);
      expect(code.code, 'P0ABC');
    });
  });

  group('DtcCode.fromDigits', () {
    test('monta P0120 e bate com o codigo do catalogo', () {
      final code = DtcCode.fromDigits(DtcSystem.powertrain, 0, 1, 2, 0);
      expect(code.code, 'P0120');
    });
  });

  group('DtcCode.toBytes', () {
    test('e o inverso exato de fromBytes para B1402', () {
      final code = DtcCode.fromRawHex('9402');
      final (high, low) = code.toBytes();
      expect(high, 0x94);
      expect(low, 0x02);
    });

    test('e o inverso exato de fromBytes para C1602', () {
      final code = DtcCode.fromRawHex('5602');
      final (high, low) = code.toBytes();
      expect(high, 0x56);
      expect(low, 0x02);
    });
  });

  group('DtcSystem.fromBits', () {
    test('mapeia os 4 valores possiveis', () {
      expect(DtcSystem.fromBits(0).letter, 'P');
      expect(DtcSystem.fromBits(1).letter, 'C');
      expect(DtcSystem.fromBits(2).letter, 'B');
      expect(DtcSystem.fromBits(3).letter, 'U');
    });
  });
}
