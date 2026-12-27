import 'frame_field.dart';

/// `21 A7` - "Trame 08: Usine" do motor - so os 4 bits (byte 23) sobre o
/// algoritmo de reconhecimento de alcool/gasolina do Hi-Flex (nao ha
/// sensor fisico de etanol neste motor - e tudo inferido por software
/// via sonda lambda). Fonte: `S3000_AD_CAN_3_X84_FLEXFUEL.json`
/// (DDT4ALL).
const String kMotorFlexFrameRequestHex = '21A7';

final List<FrameField> kMotorFlexFrameFields = [
  FrameField(
    nome: 'Configuracao flex-fuel (versao alcool)',
    firstByte: 23,
    bitOffset: 0,
    bitsCount: 1,
    lista: const {0: 'Sem', 1: 'Com'},
  ),
  FrameField(
    nome: 'Aprendizado do teor de alcool em andamento',
    firstByte: 23,
    bitOffset: 1,
    bitsCount: 1,
    lista: const {0: 'Nao', 1: 'Sim'},
  ),
  FrameField(
    nome: 'Aprendizado do teor de alcool ja concluido',
    firstByte: 23,
    bitOffset: 2,
    bitsCount: 1,
    lista: const {0: 'Nao', 1: 'Sim'},
  ),
  FrameField(
    nome: 'Comando do rele da bomba do reservatorio adicional',
    firstByte: 23,
    bitOffset: 3,
    bitsCount: 1,
    lista: const {0: 'Inativo', 1: 'Ativo'},
  ),
];
