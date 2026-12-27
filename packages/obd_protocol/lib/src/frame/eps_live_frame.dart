import 'frame_field.dart';

/// Pedido do quadro de dados ao vivo da EPS: `21 01` ("RDBLI - System
/// Frame", `minbytes: 17`). Fonte: `DAE_X84_Serie_V1.json` (DDT4ALL),
/// secao `requests` + secao `data` (formulas/listas de cada campo
/// citadas abaixo, campo por campo).
const String kEpsLiveFrameRequestHex = '2101';

/// Campos do quadro `21 01` da EPS. Os 4 ultimos campos (bits do byte
/// 17) sao categoricos - a tabela de valores vem do proprio arquivo.
final List<FrameField> kEpsLiveFrameFields = [
  const FrameField(
    nome: 'Tensao de alimentacao',
    firstByte: 3,
    bitsCount: 16,
    signed: true,
    divideBy: 256,
    unidade: 'V',
  ),
  const FrameField(
    nome: 'Torque no sensor',
    firstByte: 5,
    bitsCount: 8,
    signed: true,
    divideBy: 10,
    unidade: 'N.m',
  ),
  const FrameField(
    nome: 'Angulo do sensor',
    firstByte: 6,
    bitsCount: 16,
    signed: true,
    divideBy: 10,
    unidade: 'graus',
  ),
  const FrameField(
    nome: 'Velocidade angular da direcao',
    firstByte: 8,
    bitsCount: 16,
    signed: true,
    divideBy: 10,
    unidade: 'graus/s',
  ),
  const FrameField(
    nome: 'Corrente de assistencia do motor',
    firstByte: 10,
    bitsCount: 8,
    signed: true,
    unidade: 'A',
    // Sem step/divideby documentado no arquivo - valor bruto mostrado
    // como esta (escalaConfirmada = false).
  ),
  const FrameField(
    nome: 'Corrente de assistencia consignada',
    firstByte: 11,
    bitsCount: 8,
    signed: true,
    unidade: 'A',
  ),
  const FrameField(
    nome: 'Torque de assistencia consignado',
    firstByte: 12,
    bitsCount: 8,
    signed: true,
    divideBy: 10,
    unidade: 'N.m',
  ),
  const FrameField(
    nome: 'Temperatura da EPS',
    firstByte: 13,
    bitsCount: 8,
    unidade: 'C',
  ),
  const FrameField(
    nome: 'Nivel de reducao de assistencia (derating)',
    firstByte: 14,
    bitsCount: 8,
    unidade: '%',
  ),
  const FrameField(
    nome: 'Velocidade do veiculo (lida pela EPS)',
    firstByte: 15,
    bitsCount: 16,
    unidade: 'km/h',
  ),
  FrameField(
    nome: 'Indicador de falha',
    firstByte: 17,
    bitOffset: 0,
    bitsCount: 2,
    lista: const {
      0: 'Modo normal',
      1: 'Defeito menor',
      2: 'Defeito maior',
      3: 'Modo diagnostico',
    },
  ),
  FrameField(
    nome: 'Estado do motor (assistencia)',
    firstByte: 17,
    bitOffset: 2,
    bitsCount: 2,
    lista: const {
      0: 'Motor parado',
      1: 'Motor calado',
      2: 'Motor girando',
      3: 'Motor arrancando',
    },
  ),
  FrameField(
    nome: 'Status de calibracao',
    firstByte: 17,
    bitOffset: 4,
    bitsCount: 2,
    lista: const {
      0: 'Nao calibrado e nao indexado',
      1: 'Nao calibrado mas indexado',
      2: 'Calibrado mas nao inicializado',
      3: 'Calibrado e inicializado',
    },
  ),
  FrameField(
    nome: 'Marcha a re',
    firstByte: 17,
    bitOffset: 6,
    bitsCount: 2,
    lista: const {
      0: 'Nao engatada',
      1: 'Engatada',
      2: 'Invalido',
      3: 'Reservado',
    },
  ),
];
