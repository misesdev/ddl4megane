import '../kwp/kwp_message.dart';
import 'adapter_response.dart';
import 'adapter_test_result.dart';
import 'at_command.dart';
import 'can_bus_speed.dart';
import 'hex.dart';
import 'obd_transport.dart';

/// Resultado de uma troca pedido/resposta com uma central, ja separando o
/// que foi erro de transporte (adaptador/barramento) do que foi resposta
/// KWP2000 (positiva, negativa ou pendente).
sealed class ObdExchangeResult {
  const ObdExchangeResult(this.rawResponse);

  final String rawResponse;
}

final class ObdExchangeOk extends ObdExchangeResult {
  const ObdExchangeOk(super.rawResponse, this.kwp);

  final KwpResult kwp;
}

final class ObdExchangeTransportError extends ObdExchangeResult {
  const ObdExchangeTransportError(super.rawResponse, this.kind);

  final AdapterErrorKind kind;
}

/// Orquestra a conversa com o adaptador ELM327: inicializacao, teste de
/// capacidade, conexao a uma central (com sondagem de velocidade CAN) e
/// envio de pedidos KWP2000/UDS.
///
/// Classe pura em Dart: nao sabe se o transporte por baixo e porta COM,
/// Bluetooth classico ou o simulador.
class Elm327Driver {
  Elm327Driver(this._transport);

  final ObdTransport _transport;

  static const Duration _defaultTimeout = Duration(seconds: 2);

  Future<String> _send(String command, {Duration timeout = _defaultTimeout}) {
    return _transport.sendRaw(command, timeout: timeout);
  }

  /// Libera a conexao de verdade por baixo (porta serial, etc). Chame ao
  /// desconectar ou ao abandonar esta sessao.
  Future<void> close() => _transport.close();

  /// Reseta o adaptador e aplica a configuracao basica usada em toda a
  /// sessao (eco desligado, sem espacos extras, formatacao automatica CAN
  /// ligada, mensagens longas permitidas, controle de fluxo automatico).
  Future<void> resetAndBasicInit() async {
    await _send('ATZ', timeout: const Duration(seconds: 3));
    for (final cmd in ['ATE0', 'ATL0', 'ATS0', 'ATH0', 'ATCAF1', 'ATAL', 'ATCFC1']) {
      await _send(cmd);
    }
  }

  /// Executa a lista de comandos AT do teste de adaptador e classifica
  /// cada resposta como aceita (`OK`), recusada (`?`) ou sem resposta.
  Future<List<AtCommandTestResult>> testAdapter({
    List<AtCommand> commands = kAdapterTestCommands,
  }) async {
    final results = <AtCommandTestResult>[];
    for (final cmd in commands) {
      final raw = await _send(cmd.command);
      final parsed = parseAdapterResponse(raw);
      final outcome = switch (parsed) {
        AdapterError(kind: AdapterErrorKind.unsupported) => AtCommandOutcome.rejected,
        AdapterError(kind: AdapterErrorKind.timeout) => AtCommandOutcome.noResponse,
        AdapterError() => AtCommandOutcome.rejected,
        AdapterData() => AtCommandOutcome.accepted,
      };
      results.add(AtCommandTestResult(cmd, outcome, parsed.raw));
    }
    return results;
  }

  /// Tenta conectar a uma central CAN identificada por [txId] (endereco de
  /// envio, ex: `7E0`) / [rxId] (endereco de resposta, ex: `7E8`),
  /// sondando cada velocidade de [speedsToTry] ate uma responder a sessao
  /// de diagnostico [sessionRequestHex] (por padrao `10C0`, a unica
  /// permitida nesta etapa).
  ///
  /// Devolve a velocidade que funcionou, ou `null` se a central nao
  /// respondeu em nenhuma delas (sem travar a identificacao de outras
  /// centrais - quem chama decide o que fazer a seguir).
  ///
  /// Se [onAttempt] for passado, e chamado para CADA velocidade tentada
  /// com o resultado bruto daquela tentativa - use isto para logar a
  /// resposta bruta mesmo quando nenhuma velocidade funciona (sem isso,
  /// so se sabe "sem resposta", nunca o texto bruto que veio, o que
  /// dificulta analisar depois um "central nao responde" que na verdade
  /// era uma resposta nao reconhecida).
  Future<CanBusSpeed?> connectToCanEcu({
    required String txId,
    required String rxId,
    List<CanBusSpeed> speedsToTry = const [CanBusSpeed.kbps500, CanBusSpeed.kbps250],
    String sessionRequestHex = '10C0',
    Duration timeout = _defaultTimeout,
    void Function(CanBusSpeed speed, ObdExchangeResult result)? onAttempt,
  }) async {
    for (final speed in speedsToTry) {
      await _send(speed.atCommand);
      await _send('ATSH$txId');
      await _send('ATCRA$rxId');
      // Configura o controle de fluxo para esta central antes de pedir
      // qualquer coisa - sem isto, clones ELM327 tendem a descartar
      // quadros CAN de varios frames (qualquer resposta maior que 7
      // bytes) depois do primeiro, porque nao sabem para onde mandar o
      // quadro "pode continuar" nem com que dado. Documentado como
      // problema comum de clones (nao e so deste adaptador).
      await _send('ATFCSH$txId');
      await _send('ATFCSD300000');
      await _send('ATFCSM1');

      final result = await sendKwpRequest(hexToBytes(sessionRequestHex), timeout: timeout);
      onAttempt?.call(speed, result);
      if (result is ObdExchangeOk && result.kwp is KwpPositiveResponse) {
        return speed;
      }
    }
    return null;
  }

  /// Envia um pedido KWP2000/UDS ja em bytes e devolve o resultado
  /// classificado. Trata "resposta pendente" (NRC `0x78`) esperando e
  /// tentando ler de novo, ate [maxPendingRetries] vezes.
  Future<ObdExchangeResult> sendKwpRequest(
    List<int> requestBytes, {
    Duration timeout = _defaultTimeout,
    int maxPendingRetries = 3,
  }) async {
    final raw = await _send(bytesToHex(requestBytes), timeout: timeout);
    return _interpretExchange(raw, requestBytes, maxPendingRetries);
  }

  Future<ObdExchangeResult> _interpretExchange(
    String raw,
    List<int> requestBytes,
    int remainingPendingRetries,
  ) async {
    final parsed = parseAdapterResponse(raw);
    if (parsed is AdapterError) {
      return ObdExchangeTransportError(parsed.raw, parsed.kind);
    }

    final data = parsed as AdapterData;
    for (final line in data.lines) {
      final List<int> bytes;
      try {
        bytes = hexToBytes(line);
      } on FormatException {
        continue;
      }
      if (bytes.isEmpty) continue;

      final kwp = parseKwpResponse(bytes);
      if (kwp is KwpPending) {
        if (remainingPendingRetries <= 0) {
          return ObdExchangeOk(data.raw, kwp);
        }
        final retryRaw = await _send('', timeout: const Duration(seconds: 2));
        return _interpretExchange(retryRaw, requestBytes, remainingPendingRetries - 1);
      }
      return ObdExchangeOk(data.raw, kwp);
    }

    return ObdExchangeTransportError(data.raw, AdapterErrorKind.unknown);
  }
}
