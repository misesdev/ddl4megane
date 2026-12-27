/// Dados de colisao do airbag - fonte: `ACU4_X84_MK2.json` (DDT4ALL).
/// So leitura (a trava bloqueia GRAVAR no airbag de qualquer forma).
///
/// Campos com significado de bit incerto (ex: quais linhas pirotecnicas
/// dispararam em `21 A2`/`21 A3`, ou `21 0B`) foram deixados de fora - o
/// arquivo nao documenta se 0/1 significa "disparou"/"nao disparou" para
/// esses bits especificos, so o nome do componente. Preferi nao inventar
/// esse significado.
library;

import 'frame_field.dart';

/// `21 02` - "Synthese etat UCE": resumo rapido de status, sem precisar
/// ler o telegrama de colisao inteiro.
const String kAirbagStatusSummaryRequestHex = '2102';

final List<FrameField> kAirbagStatusSummaryFields = [
  FrameField(
    nome: 'Crash detectado',
    firstByte: 3,
    bitOffset: 5,
    bitsCount: 1,
    lista: const {0: 'Nao', 1: 'Sim'},
  ),
  FrameField(
    nome: 'Central precisa ser trocada (defeito interno ou crash)',
    firstByte: 4,
    bitOffset: 6,
    bitsCount: 1,
    lista: const {0: 'Nao', 1: 'Sim'},
  ),
  FrameField(
    nome: 'Falhas presentes agora',
    firstByte: 3,
    bitOffset: 7,
    bitsCount: 1,
    lista: const {0: 'Nao', 1: 'Sim'},
  ),
  FrameField(
    nome: 'Falhas memorizadas',
    firstByte: 3,
    bitOffset: 6,
    bitsCount: 1,
    lista: const {0: 'Nao', 1: 'Sim'},
  ),
  const FrameField(nome: 'Numero de falhas presentes', firstByte: 7, bitsCount: 8),
  const FrameField(nome: 'Numero de falhas memorizadas', firstByte: 8, bitsCount: 8),
  const FrameField(nome: 'Quilometragem quando a luz do airbag acendeu', firstByte: 11, bitsCount: 24, unidade: 'km'),
  const FrameField(nome: 'Quilometragem quando a luz do airbag apagou', firstByte: 14, bitsCount: 24, unidade: 'km'),
];

/// `21 A2` ("Telegramme de crash 1") e `21 A3` ("Telegramme de crash 2",
/// mesmo layout confirmado) - so os campos sem ambiguidade de
/// interpretacao: velocidade/frenagem antes do crash, quilometragem e
/// hora do crash, se foi detectado, e o codigo de fim de registro.
const String kAirbagCrashTelegram1RequestHex = '21A2';
const String kAirbagCrashTelegram2RequestHex = '21A3';

final List<FrameField> kAirbagCrashTelegramFields = [
  FrameField(
    nome: 'Crash detectado (antes deste registro)',
    firstByte: 38,
    bitOffset: 0,
    bitsCount: 1,
    lista: const {0: 'Nao', 1: 'Sim'},
  ),
  FrameField(
    nome: 'Codigo de fim de registro',
    firstByte: 40,
    bitsCount: 8,
    lista: const {238: 'Telegrama de crash escrito completamente'},
  ),
  const FrameField(nome: 'Hora do crash', firstByte: 12, bitsCount: 24, step: 2.0, unidade: 's'),
  const FrameField(nome: 'Quilometragem no momento do crash', firstByte: 26, bitsCount: 24, unidade: 'km'),
  const FrameField(nome: 'Velocidade do veiculo (t)', firstByte: 29, bitsCount: 16, divideBy: 100.0, unidade: 'km/h'),
  const FrameField(nome: 'Velocidade do veiculo (t-1)', firstByte: 31, bitsCount: 16, divideBy: 100.0, unidade: 'km/h'),
  const FrameField(nome: 'Velocidade do veiculo (t-2)', firstByte: 33, bitsCount: 16, divideBy: 100.0, unidade: 'km/h'),
  FrameField(
    nome: 'Freio (t)',
    firstByte: 35,
    bitsCount: 8,
    lista: const {0: 'Freio nao acionado', 1: 'Freio acionado', 2: 'Reservado', 3: 'Invalido'},
  ),
  FrameField(
    nome: 'Freio (t-1)',
    firstByte: 36,
    bitsCount: 8,
    lista: const {0: 'Freio nao acionado', 1: 'Freio acionado', 2: 'Reservado', 3: 'Invalido'},
  ),
  FrameField(
    nome: 'Freio (t-2)',
    firstByte: 37,
    bitsCount: 8,
    lista: const {0: 'Freio nao acionado', 1: 'Freio acionado', 2: 'Reservado', 3: 'Invalido'},
  ),
];
