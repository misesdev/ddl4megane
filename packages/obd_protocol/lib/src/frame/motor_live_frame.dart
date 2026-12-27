import 'frame_field.dart';

/// Pedido do quadro de dados ao vivo do motor: `21 A0` ("Trame 01:
/// Parametres generaux", `minbytes: 28`). Fonte:
/// `S3000_AD_CAN_3_X84_FLEXFUEL.json` (DDT4ALL), secoes `requests` +
/// `data`.
///
/// Este motor (K4M FlexFuel do X84) nao responde a PIDs padrao OBD-II
/// modo 01 - so a este formato proprietario Renault (confirmado: o
/// arquivo nao tem nenhum request `01xx`).
///
/// O campo "Correctif du temps d'injection fonction du taux de carburant
/// exotique" (byte 25, bit 6, 10 bits cruzando para o byte 26) foi
/// deixado de fora: e um campo sem unidade documentada e que cruza dois
/// bytes de forma que o decodificador generico deste pacote nao cobre -
/// melhor nao decodificar errado do que arriscar um valor inventado.
const String kMotorLiveFrameRequestHex = '21A0';

final List<FrameField> kMotorLiveFrameFields = [
  const FrameField(
    nome: 'Tensao da bateria',
    firstByte: 3,
    bitsCount: 8,
    step: 0.032,
    offset: 8.0,
    unidade: 'V',
  ),
  const FrameField(
    nome: 'Temperatura do ar de admissao',
    firstByte: 5,
    bitsCount: 8,
    step: 0.625,
    offset: -40.0,
    unidade: 'C',
  ),
  const FrameField(
    nome: 'Pressao absoluta no coletor',
    firstByte: 6,
    bitsCount: 16,
    step: 0.0578125,
    offset: 103.0,
    unidade: 'mb',
  ),
  const FrameField(
    nome: 'Depressao altimetrica',
    firstByte: 8,
    bitsCount: 8,
    step: 3.7,
    unidade: 'mb',
  ),
  const FrameField(
    nome: 'Rotacao do motor',
    firstByte: 9,
    bitsCount: 16,
    unidade: 'rpm',
    // Sem step documentado - o arquivo so da a unidade (tr/min); valor
    // bruto mostrado como esta.
  ),
  const FrameField(
    nome: 'Rotacao de consigna da marcha lenta',
    firstByte: 11,
    bitsCount: 16,
    unidade: 'rpm',
  ),
  const FrameField(
    nome: 'Correcao da rotacao de marcha lenta',
    firstByte: 13,
    bitsCount: 8,
    step: 16.0,
    unidade: 'rpm',
  ),
  const FrameField(
    nome: 'Velocidade do veiculo',
    firstByte: 14,
    bitsCount: 8,
    unidade: 'km/h',
  ),
  const FrameField(
    nome: 'Pressao de sobrealimentacao',
    firstByte: 16,
    bitsCount: 16,
    step: 0.0578125,
    offset: 103.0,
    unidade: 'mb',
  ),
  const FrameField(
    nome: 'Avanco de ignicao',
    firstByte: 18,
    bitsCount: 8,
    step: 0.375,
    offset: -23.625,
    unidade: 'graus',
  ),
  const FrameField(
    nome: 'Correcao de avanco por detonacao (maxima)',
    firstByte: 19,
    bitsCount: 8,
    step: 0.375,
    unidade: 'graus',
  ),
  const FrameField(
    nome: 'Comando da valvula wastegate',
    firstByte: 20,
    bitsCount: 8,
    step: 100.0,
    divideBy: 256.0,
    unidade: '%',
  ),
  const FrameField(
    nome: 'Pressao do circuito de ar-condicionado',
    firstByte: 21,
    bitsCount: 8,
    step: 0.2,
    unidade: 'bar',
  ),
  const FrameField(
    nome: 'Temperatura do liquido de arrefecimento',
    firstByte: 22,
    bitsCount: 16,
    step: 0.3125,
    offset: -40.0,
    unidade: 'C',
  ),
  const FrameField(
    nome: 'PWM da valvula de combustivel adicional',
    firstByte: 24,
    bitsCount: 8,
    step: 100.0,
    divideBy: 256.0,
    unidade: '%',
  ),
  const FrameField(
    nome: 'Correcao adaptativa de combustivel exotico',
    firstByte: 27,
    bitsCount: 16,
    step: 100.0,
    divideBy: 65535.0,
    unidade: '%',
  ),
];
