/// Quadros de contexto do motor no momento de uma falha ("freeze frame"
/// proprietario Renault, servico `0x12` ReadFreezeFrameData - nao e o
/// `0x21` ReadDataByLocalIdentifier usado nos outros quadros, mas segue a
/// mesma convencao de `firstbyte` contando o SID como byte 1).
///
/// Fonte: `S3000_AD_CAN_3_X84_FLEXFUEL.json` (DDT4ALL).
library;

import 'frame_field.dart';

/// `12 00 04 00 00` - "Trame de contexte 1": contadores sobre a falha
/// memorizada (nao o snapshot do motor em si). Varios campos nao tem
/// unidade nem fator de escala documentados no arquivo - aparecem como
/// valor bruto, nunca com conversao inventada.
const String kMotorContextCountersRequestHex = '1200040000';

final List<FrameField> kMotorContextCountersFields = [
  const FrameField(nome: 'Status da falha', firstByte: 3, bitsCount: 8),
  const FrameField(nome: 'Numero de vezes desde a memorizacao', firstByte: 4, bitsCount: 16),
  const FrameField(nome: 'Quilometragem desde a memorizacao', firstByte: 6, bitsCount: 16),
  const FrameField(nome: 'Numero de resets com motor girando', firstByte: 8, bitsCount: 16),
  const FrameField(nome: 'Numero de resets a quente', firstByte: 10, bitsCount: 16),
];

/// Posicao do codigo de falha (2 bytes brutos, convertidos com
/// `DtcCode.fromBytes`) dentro da resposta de `12 00 04 00 00` - tratado
/// a parte porque nao e um valor numerico/categorico comum.
const int kMotorContextCountersDtcFirstByte = 13;

/// `12 01 04 00 00` / `12 02 04 00 00` / `12 03 04 00 00` - snapshot do
/// motor agora / 512ms antes / 1024ms antes da falha. Mesmo layout de
/// bytes nos 3 pedidos - so muda o instante amostrado.
const String kMotorContextSnapshotNowRequestHex = '1201040000';
const String kMotorContextSnapshot512msRequestHex = '1202040000';
const String kMotorContextSnapshot1024msRequestHex = '1203040000';

final List<FrameField> kMotorContextSnapshotFields = [
  const FrameField(nome: 'Status da falha', firstByte: 3, bitsCount: 8),
  const FrameField(nome: 'Pressao no coletor', firstByte: 4, bitsCount: 8, step: 14.8, offset: 103.0, unidade: 'mb'),
  const FrameField(nome: 'Pressao de sobrealimentacao', firstByte: 5, bitsCount: 8, step: 14.8, offset: 103.0, unidade: 'mb'),
  const FrameField(nome: 'Temperatura da agua', firstByte: 6, bitsCount: 8, step: 0.625, offset: -40.0, unidade: 'C'),
  const FrameField(nome: 'Temperatura do ar', firstByte: 7, bitsCount: 8, step: 0.625, offset: -40.0, unidade: 'C'),
  const FrameField(nome: 'Tensao da bateria', firstByte: 8, bitsCount: 8, step: 0.032, offset: 8.0, unidade: 'V'),
  const FrameField(nome: 'Rotacao do motor', firstByte: 9, bitsCount: 8, step: 32.0, unidade: 'rpm'),
  const FrameField(nome: 'Velocidade do veiculo', firstByte: 10, bitsCount: 8, unidade: 'km/h'),
  const FrameField(nome: 'Abertura da borboleta', firstByte: 11, bitsCount: 8, step: 100.0, divideBy: 255.0, unidade: '%'),
  const FrameField(nome: 'Consigna da borboleta', firstByte: 12, bitsCount: 8, step: 100.0, divideBy: 255.0, unidade: '%'),
  const FrameField(nome: 'Pressao no pedal', firstByte: 13, bitsCount: 8, step: 100.0, divideBy: 255.0, unidade: '%'),
  const FrameField(nome: 'Tempo de injecao', firstByte: 14, bitsCount: 8, step: 1024.0, unidade: 'us'),
  const FrameField(nome: 'Avanco cartografico', firstByte: 15, bitsCount: 8, step: 0.375, offset: -23.625, unidade: 'graus'),
  const FrameField(nome: 'Avanco aplicado', firstByte: 16, bitsCount: 8, step: 0.375, offset: -23.625, unidade: 'graus'),
  const FrameField(nome: 'Angulo VVT', firstByte: 17, bitsCount: 8, step: 0.375, unidade: 'graus'),
  const FrameField(nome: 'Correcao da mistura', firstByte: 18, bitsCount: 8, step: 100.0, divideBy: 255.0, unidade: '%'),
  const FrameField(nome: 'Correcao anti-detonacao cilindro 1', firstByte: 19, bitsCount: 8, step: 0.375, unidade: 'graus'),
  const FrameField(nome: 'Correcao anti-detonacao cilindro 2', firstByte: 20, bitsCount: 8, step: 0.375, unidade: 'graus'),
  const FrameField(nome: 'Correcao anti-detonacao cilindro 3', firstByte: 21, bitsCount: 8, step: 0.375, unidade: 'graus'),
  const FrameField(nome: 'Correcao anti-detonacao cilindro 4', firstByte: 22, bitsCount: 8, step: 0.375, unidade: 'graus'),
  FrameField(
    nome: 'Pedal de freio pressionado',
    firstByte: 23,
    bitOffset: 7,
    bitsCount: 1,
    lista: const {0: 'Nao', 1: 'Sim'},
  ),
  FrameField(
    nome: 'Pedal de embreagem pressionado',
    firstByte: 24,
    bitOffset: 7,
    bitsCount: 1,
    lista: const {0: 'Nao', 1: 'Sim'},
  ),
];

/// Posicao do codigo de falha (2 bytes) dentro dos quadros de snapshot.
const int kMotorContextSnapshotDtcFirstByte = 26;
