import 'package:obd_protocol/obd_protocol.dart';
import 'package:test/test.dart';

void main() {
  test('decodifica os campos de identificacao (21 80)', () {
    final data = <int>[
      0x00, // byte2 (nao usado)
      0x11, 0x22, 0x33, 0x44, 0x55, // N. peca Renault (bytes 3-7)
      0x07, // N. diagnostico (byte 8)
      0x53, 0x41, 0x47, // N. fornecedor ASCII "SAG" (bytes 9-11)
      0xAA, 0xBB, 0xCC, 0xDD, 0xEE, // N. hardware (bytes 12-16)
      0x12, 0x34, // N. programa (bytes 17-18)
      0x56, 0x78, // N. versao software (bytes 19-20)
      0x9A, 0xBC, // N. calibracao (bytes 21-22)
      0x01, // N. calibracao ajuste fino (byte 23)
      0x02, // N. calibracao sistema (byte 24)
    ];

    final info = parseIdentification(data);
    expect(info.numeroPecaRenault, '1122334455');
    expect(info.numeroDiagnostico, 7);
    expect(info.numeroFornecedor, 'SAG');
    expect(info.numeroHardware, 'AABBCCDDEE');
    expect(info.numeroPrograma, '1234');
    expect(info.numeroVersaoSoftware, '5678');
    expect(info.numeroCalibracao, '9ABC');
    expect(info.numeroCalibracaoAjusteFino, 1);
    expect(info.numeroCalibracaoSistema, 2);
  });
}
