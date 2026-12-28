import 'diagnostic_level.dart';

/// Resultado de uma verificacao da trava de seguranca: diz se o comando
/// pode seguir para o adaptador e por que (ou por que nao).
class SecurityDecision {
  const SecurityDecision({required this.allowed, required this.reason});

  final bool allowed;
  final String reason;
}

/// Identificadores de servico (primeiro byte do pedido KWP2000/UDS) sem
/// nenhum uso implementado no programa - sempre recusados, para qualquer
/// central, em qualquer nivel, independente de lista de permitidos.
///
/// 0x2E WriteDataByIdentifier (gravar dado generico)
/// 0x30 InputOutputControlByIdentifier (forcar atuador)
/// 0x3B WriteDataByLocalIdentifier (gravar dado, variante KWP - inclui a
///      gravacao do "tuning" da EPS, que nao esta implementada)
/// 0x27 SecurityAccess (desbloqueio de seguranca)
///
/// 0x14 (ClearDiagnosticInformation), 0x31 (RoutineControl) e 0x11
/// (ECUReset) NAO estao mais aqui - tem uso implementado (apagar codigos,
/// calibracao da EPS, reset de aprendizados do motor), mas so passam pela
/// lista de permitidos abaixo, nunca de forma generica.
const Set<int> kBlockedServiceIds = {0x2E, 0x30, 0x3B, 0x27};

/// Lista de permitidos valida para qualquer central: comando exato (hex,
/// sem espacos, maiusculo) -> nivel ao qual ele pertence. So entra aqui
/// comando com fonte confirmada (ver docs/protocolo.md). Comando fora
/// desta lista e sempre recusado.
const Map<String, DiagnosticLevel> kAllowedCommands = {
  '10C0': DiagnosticLevel.ler, // abrir sessao
  '2180': DiagnosticLevel.ler, // identificacao
  '17FF00': DiagnosticLevel.ler, // ler codigos de falha
  '14FF00': DiagnosticLevel.apagar, // apagar codigos (ClearDiagnosticInformation, grupo "todos")
};

/// Comandos que so fazem sentido numa central especifica - nao entram na
/// lista generica acima para nao correr o risco de serem aceitos, por
/// engano, em outra central.
const Map<String, Map<String, DiagnosticLevel>> kEcuScopedCommands = {
  'EPS': {
    '310100': DiagnosticLevel.gravar, // SRBLID - Angle Calibration (execucao)
    '310101': DiagnosticLevel.gravar, // SRBLID - Calibration Status (consulta)
    '2101': DiagnosticLevel.ler, // RDBLI - System Frame (dados ao vivo, so leitura)
  },
  'Motor': {
    '11FF': DiagnosticLevel.aprender, // ECUReset - Reinit des Apprentissages, modo 255 "todos"
    '21A0': DiagnosticLevel.ler, // Trame 01: Parametres generaux (dados ao vivo, so leitura)
    '21A7': DiagnosticLevel.ler, // Trame 08: Usine (status flex-fuel, so leitura)
    '1200040000': DiagnosticLevel.ler, // Trame de contexte 1 (contadores da falha)
    '1201040000': DiagnosticLevel.ler, // Trame de contexte 2 (snapshot no instante da falha)
    '1202040000': DiagnosticLevel.ler, // Trame de contexte 3 (snapshot 512ms antes)
    '1203040000': DiagnosticLevel.ler, // Trame de contexte 4 (snapshot 1024ms antes)
  },
  'Airbag': {
    '2102': DiagnosticLevel.ler, // Synthese etat UCE (resumo rapido, so leitura)
    '21A2': DiagnosticLevel.ler, // Telegramme de crash 1 (so leitura)
    '21A3': DiagnosticLevel.ler, // Telegramme de crash 2 (so leitura)
    // EXPERIMENTAL - nao confirmados para esta central ainda. O pedido
    // generico `17 FF 00` (ReadStatusOfDiagnosticTroubleCodes) usado nas
    // outras 6 centrais devolve `7F 17 11` (servico nao suportado) so no
    // Airbag - conferido byte a byte contra a referencia do DDT4ALL
    // (ACU4_X84_MK2.json e ACU4_B_C_X84.json: as duas so definem 17FF00,
    // sem alternativa). Estes candidatos vem de servicos KWP2000/ISO
    // 14230-3 publicos e padronizados (nao exclusivos da Renault) para o
    // mesmo proposito (ler codigos de falha), usados so pela tela de
    // diagnostico experimental (AirbagDtcProbeScreen) ate confirmar qual
    // (se algum) esta central realmente aceita. So leitura, nenhum deles
    // grava nada. Depois de confirmado, isto deve virar a implementacao
    // definitiva (ver docs/protocolo.md, secao 14) e esta lista some.
    '13': DiagnosticLevel.ler, // ReadDiagnosticTroubleCodes (0x13), sem parametro de grupo
    '13FF00': DiagnosticLevel.ler, // ReadDiagnosticTroubleCodes (0x13), mesmo sentinela FF00 do 0x17/0x14 desta Renault
    '1802FF00': DiagnosticLevel.ler, // ReadDiagnosticTroubleCodesByStatus (0x18): PID 02 "Stored DTC (KWP2000)", grupo FF=todos
    '1803FF00': DiagnosticLevel.ler, // ReadDiagnosticTroubleCodesByStatus (0x18): PID 03 "Supported DTC (KWP2000)", grupo FF=todos
    '18FF00': DiagnosticLevel.ler, // ReadDiagnosticTroubleCodesByStatus (0x18), formato curto (mesmo padrao do 17FF00)
  },
  'AbsEsp': {
    '2104': DiagnosticLevel.ler, // SpeedsFrame (velocidade de cada roda, so leitura)
    '2106': DiagnosticLevel.ler, // SystemStatusFrame (so leitura)
    '2107': DiagnosticLevel.ler, // VehicleDynamicFrame, so ESP (so leitura)
    '2101': DiagnosticLevel.ler, // VehicleConfiguration (so leitura)
  },
  'ArCondicionado': {
    '21C0': DiagnosticLevel.ler, // Lecture Configuration systeme (so leitura)
    '21C1': DiagnosticLevel.ler, // Informations Systeme n1 (so leitura)
    '21C2': DiagnosticLevel.ler, // Informations systeme n2 (so leitura)
  },
};

/// Centrais onde GRAVAR fica bloqueado no codigo, sem opcao na tela para
/// liberar, mesmo que um comando GRAVAR exista na lista de permitidos
/// para outra central.
const Set<String> kEcusWithGravarPermanentlyBlocked = {'Airbag'};

/// Trava de seguranca: todo comando que vai para o adaptador passa por
/// aqui antes. Usa lista de permitidos (nunca lista de proibidos).
class SecurityLock {
  const SecurityLock();

  SecurityDecision checkCommand({
    required String commandHex,
    required DiagnosticLevel level,
    String? ecuId,
  }) {
    final normalized = commandHex.toUpperCase().replaceAll(RegExp(r'\s+'), '');

    if (normalized.isEmpty || normalized.length < 2) {
      return const SecurityDecision(allowed: false, reason: 'Comando vazio ou invalido.');
    }

    final int serviceId;
    try {
      serviceId = int.parse(normalized.substring(0, 2), radix: 16);
    } on FormatException {
      return const SecurityDecision(allowed: false, reason: 'Comando nao e hexadecimal valido.');
    }

    if (level == DiagnosticLevel.gravar && ecuId != null && kEcusWithGravarPermanentlyBlocked.contains(ecuId)) {
      return SecurityDecision(
        allowed: false,
        reason: 'Gravacao em $ecuId bloqueada no codigo, sem opcao de liberar pela tela.',
      );
    }

    if (kBlockedServiceIds.contains(serviceId)) {
      return SecurityDecision(
        allowed: false,
        reason: 'Servico 0x${serviceId.toRadixString(16).toUpperCase()} nao tem uso implementado - bloqueado.',
      );
    }

    if (!(kDiagnosticLevelEnabled[level] ?? false)) {
      return SecurityDecision(allowed: false, reason: 'Nivel "${level.rotulo}" esta desligado.');
    }

    final Map<String, DiagnosticLevel>? ecuScoped = ecuId == null ? null : kEcuScopedCommands[ecuId];
    final DiagnosticLevel? allowedLevel = ecuScoped?[normalized] ?? kAllowedCommands[normalized];
    if (allowedLevel == null) {
      return SecurityDecision(allowed: false, reason: 'Comando $normalized nao esta na lista de permitidos.');
    }

    if (allowedLevel != level) {
      return SecurityDecision(
        allowed: false,
        reason: 'Comando $normalized pertence ao nivel "${allowedLevel.rotulo}", nao a "${level.rotulo}".',
      );
    }

    return const SecurityDecision(allowed: true, reason: 'Permitido.');
  }
}
