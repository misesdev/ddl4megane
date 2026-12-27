/// Dados ao vivo do ar-condicionado - fonte: `Clim_X84_SERIE.json`
/// (DDT4ALL).
library;

import 'frame_field.dart';

const String kAcConfigRequestHex = '21C0';

final List<FrameField> kAcConfigFields = [
  FrameField(
    nome: 'Tipo de carroceria configurado',
    firstByte: 4,
    bitsCount: 8,
    lista: const {0: 'B84 ou equivalente', 1: 'J84 ou equivalente', 2: 'E84'},
  ),
  FrameField(
    nome: 'Sensor de evaporador',
    firstByte: 7,
    bitsCount: 8,
    lista: const {0: 'Sem sonda de evaporador', 1: 'Com sonda de evaporador'},
  ),
];

const String kAcInfo1RequestHex = '21C1';

final List<FrameField> kAcInfo1Fields = [
  const FrameField(nome: 'Temperatura da agua', firstByte: 6, bitsCount: 8, offset: -40.0, unidade: 'C'),
  const FrameField(nome: 'Temperatura do evaporador', firstByte: 8, bitsCount: 8, step: 0.5, offset: -40.0, unidade: 'C'),
  const FrameField(nome: 'Temperatura externa', firstByte: 4, bitsCount: 8, offset: -40.0, unidade: 'C'),
  const FrameField(nome: 'Temperatura interna', firstByte: 9, bitsCount: 8, step: 0.5, offset: -40.0, unidade: 'C'),
  const FrameField(nome: 'Sensor de insolacao', firstByte: 10, bitsCount: 8, step: 3.0, unidade: 'W/m2'),
  const FrameField(nome: 'Tensao da bateria', firstByte: 12, bitsCount: 8, step: 0.078, unidade: 'V'),
];

const String kAcInfo2RequestHex = '21C2';

final List<FrameField> kAcInfo2Fields = [
  const FrameField(nome: 'Velocidade do veiculo (AC)', firstByte: 10, bitsCount: 8, step: 2.56, unidade: 'km/h'),
  FrameField(
    nome: 'Ventilador do habitaculo',
    firstByte: 21,
    bitOffset: 0,
    bitsCount: 2,
    lista: const {0: 'Desligado', 1: 'Ligado', 3: 'Indisponivel'},
  ),
  FrameField(
    nome: 'Compressor',
    firstByte: 6,
    bitOffset: 2,
    bitsCount: 2,
    lista: const {0: 'Desligado', 1: 'Ligado', 3: 'Indisponivel'},
  ),
  FrameField(
    nome: 'Demanda de ar-condicionado',
    firstByte: 17,
    bitOffset: 1,
    bitsCount: 1,
    lista: const {0: 'Desligada', 1: 'Ligada'},
  ),
  FrameField(
    nome: 'Recirculacao de ar',
    firstByte: 21,
    bitOffset: 2,
    bitsCount: 2,
    lista: const {0: 'Ar externo', 1: 'Recirculando', 3: 'Indisponivel'},
  ),
  const FrameField(nome: 'Posicao da veleta de distribuicao', firstByte: 19, bitsCount: 8, unidade: '%'),
  const FrameField(nome: 'Posicao da veleta de mistura', firstByte: 18, bitsCount: 8, unidade: '%'),
  const FrameField(nome: 'Temperatura desejada do ar soprado', firstByte: 16, bitsCount: 8, offset: -40.0, unidade: 'C'),
];
