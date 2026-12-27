import 'package:obd_protocol/obd_protocol.dart';
import 'package:test/test.dart';

void main() {
  group('parseReadDtcResponseData', () {
    test('sem falhas', () {
      expect(parseReadDtcResponseData([0x00]), isEmpty);
    });

    test('uma falha (B1402, status 0x08)', () {
      final entries = parseReadDtcResponseData([0x01, 0x94, 0x02, 0x08]);
      expect(entries, hasLength(1));
      expect(entries.first.code.code, 'B1402');
      expect(entries.first.statusByte, 0x08);
    });

    test('duas falhas', () {
      final entries = parseReadDtcResponseData(
        [0x02, 0x94, 0x02, 0x08, 0x56, 0x02, 0x04],
      );
      expect(entries, hasLength(2));
      expect(entries[0].code.code, 'B1402');
      expect(entries[1].code.code, 'C1602');
    });

    test('dados truncados nao estouram, so param antes', () {
      final entries = parseReadDtcResponseData([0x02, 0x94, 0x02, 0x08]);
      expect(entries, hasLength(1));
    });
  });
}
