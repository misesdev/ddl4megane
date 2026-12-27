/// Dados ao vivo do ABS/ESP - fonte: `Abs_X84_Bosch8.0_F05_V2.json` e
/// `Esp_X84_Bosch8.0_F05_V2.json` (DDT4ALL). Mesmo hardware Bosch 8.0;
/// os campos marcados "so ESP" simplesmente nao vem preenchidos (ou a
/// central nem responde ao pedido) se o carro so tiver ABS.
library;

import 'frame_field.dart';

const String kAbsEspSpeedsRequestHex = '2104';

final List<FrameField> kAbsEspSpeedsFields = [
  const FrameField(nome: 'Velocidade roda dianteira esquerda', firstByte: 3, bitsCount: 16, divideBy: 100.0, unidade: 'km/h'),
  const FrameField(nome: 'Velocidade roda dianteira direita', firstByte: 5, bitsCount: 16, divideBy: 100.0, unidade: 'km/h'),
  const FrameField(nome: 'Velocidade roda traseira esquerda', firstByte: 7, bitsCount: 16, divideBy: 100.0, unidade: 'km/h'),
  const FrameField(nome: 'Velocidade roda traseira direita', firstByte: 9, bitsCount: 16, divideBy: 100.0, unidade: 'km/h'),
  const FrameField(nome: 'Velocidade do veiculo (ABS/ESP)', firstByte: 11, bitsCount: 16, divideBy: 100.0, unidade: 'km/h'),
];

/// Status geral + (so ESP) disponibilidade do ESP/MSR e botao ESP.
/// `Etat de la pedale de frein` nao tinha bitoffset explicito na fonte -
/// inferido como bits 0-1 por ser o unico espaco livre no byte 4 ao lado
/// de `Etat ABS et REF` (bits 2-4) e dos 3 bits do ESP (5,6,7) -
/// engenharia reversa por eliminacao, nao um palpite de significado.
const String kAbsEspSystemStatusRequestHex = '2106';

final List<FrameField> kAbsEspSystemStatusFields = [
  const FrameField(nome: 'Tensao de alimentacao', firstByte: 3, bitsCount: 8, step: 0.08, unidade: 'V'),
  FrameField(
    nome: 'Pedal de freio',
    firstByte: 4,
    bitOffset: 0,
    bitsCount: 2,
    lista: const {0: 'Solto', 1: 'Pressionado', 3: 'Invalido/com defeito'},
  ),
  FrameField(
    nome: 'Estado ABS / EBV',
    firstByte: 4,
    bitOffset: 2,
    bitsCount: 3,
    lista: const {
      0: 'ABS e REF indisponiveis',
      1: 'ABS indisponivel, EBV Backup disponivel',
      2: 'ABS indisponivel, EBV disponivel',
      3: 'ABS e EBV Backup disponiveis',
      4: 'ABS Backup disponivel, EBV disponivel',
      7: 'ABS e EBV disponiveis',
    },
  ),
  FrameField(
    nome: 'Estado MSR (so ESP)',
    firstByte: 4,
    bitOffset: 5,
    bitsCount: 1,
    lista: const {0: 'Indisponivel', 1: 'Disponivel'},
  ),
  FrameField(
    nome: 'Estado ESP (so ESP)',
    firstByte: 4,
    bitOffset: 6,
    bitsCount: 1,
    lista: const {0: 'Indisponivel', 1: 'Disponivel'},
  ),
  FrameField(
    nome: 'Botao ESP (so ESP)',
    firstByte: 4,
    bitOffset: 7,
    bitsCount: 1,
    lista: const {0: 'Solto', 1: 'Pressionado'},
  ),
];

/// So central ESP (angulo do volante, aceleracoes, guinada).
const String kEspDynamicsRequestHex = '2107';

final List<FrameField> kEspDynamicsFields = [
  const FrameField(nome: 'Angulo do volante', firstByte: 3, bitsCount: 16, offset: -32767.0, divideBy: 10.0, unidade: 'graus'),
  const FrameField(nome: 'Aceleracao longitudinal', firstByte: 5, bitsCount: 8, step: 5.0, offset: -1000.0, divideBy: 100.0, unidade: 'm/s2'),
  const FrameField(nome: 'Aceleracao transversal', firstByte: 6, bitsCount: 16, step: 4.0, offset: -131068.0, divideBy: 1000.0, unidade: 'g'),
  const FrameField(nome: 'Velocidade de guinada (yaw)', firstByte: 8, bitsCount: 16, step: 2.0, offset: -65534.0, divideBy: 10.0, unidade: 'graus/s'),
];

/// Variante do veiculo - so pra confirmar motor/cambio configurados.
/// Lista completa so documentada no arquivo ESP; o ABS tem o mesmo
/// request/byte mas sem a lista anexada ("A coder" no arquivo) - usamos
/// a mesma lista porque e o mesmo request/byte/veiculo.
const String kAbsEspVehicleVariantRequestHex = '2101';

final List<FrameField> kAbsEspVehicleVariantFields = [
  FrameField(
    nome: 'Variante do veiculo configurada',
    firstByte: 3,
    bitsCount: 8,
    lista: const {
      0: 'Invalido',
      1: 'Carroceria J / Motor F9Q / Cambio manual',
      2: 'Carroceria J / Motor F9Q / Cambio automatico',
      3: 'Carroceria J / Motor F4R / Cambio manual',
      4: 'Carroceria J / Motor F4R / Cambio automatico',
      5: 'Carroceria J / Motor K9K / Cambio manual',
      6: 'Carroceria J / Motor K9K / Cambio automatico',
      7: 'Carroceria J / Motor K4M / Cambio manual',
      8: 'Carroceria J / Motor K4M / Cambio automatico',
      9: 'Carroceria J / Motor K4J / Cambio manual',
      10: 'Carroceria R / Motor K9K ou F9Qt / Cambio manual',
      11: 'Invalido',
      12: 'Carroceria BCLK / Motor K9K ou F9Q / Cambio manual',
      13: 'Carroceria B / Motor K9K / Cambio automatico',
      14: 'Carroceria BCELK / Motor K4M ou F4R / Cambio manual',
      15: 'Carroceria BCELK / Motor K4M ou F4R / Cambio automatico',
      16: 'Carroceria KL / Motor K4J / Cambio manual',
      17: 'Carroceria BC / Motor K4J / Cambio manual',
      18: 'Carroceria R / Motor K4M+ ou F4R / Cambio manual',
      19: 'Carroceria R / Motor K4M+ ou F4R / Cambio automatico',
      20: 'Carroceria R / Motor K9K / Cambio automatico',
    },
  ),
];
