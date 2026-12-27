import 'negative_response_codes.dart';

/// Um pedido de servico KWP2000/UDS: identificador de servico (SID) mais
/// os bytes de dados (ex: sub-funcao).
///
/// Os bytes concretos usados pelo aplicativo (ex: `10 C0`, `21 80`,
/// `17 FF 00`) vem sempre do catalogo/trava de seguranca, nunca sao
/// inventados aqui - esta classe so sabe montar/interpretar o formato
/// generico do protocolo.
class KwpRequest {
  const KwpRequest(this.serviceId, this.data);

  factory KwpRequest.fromBytes(List<int> bytes) {
    if (bytes.isEmpty) {
      throw ArgumentError('Pedido KWP vazio');
    }
    return KwpRequest(bytes.first, bytes.skip(1).toList());
  }

  final int serviceId;
  final List<int> data;

  List<int> toBytes() => [serviceId, ...data];

  String toHex() => toBytes().map((b) => b.toRadixString(16).padLeft(2, '0')).join().toUpperCase();
}

/// Resultado da interpretacao de uma resposta KWP2000/UDS.
sealed class KwpResult {
  const KwpResult();
}

/// Resposta positiva: SID do pedido + 0x40, seguido dos dados.
final class KwpPositiveResponse extends KwpResult {
  const KwpPositiveResponse(this.serviceId, this.data);

  final int serviceId;
  final List<int> data;
}

/// Resposta negativa (`7F <sid> <nrc>`), exceto o caso "resposta pendente"
/// que vira [KwpPending].
final class KwpNegativeResponse extends KwpResult {
  const KwpNegativeResponse(this.requestedServiceId, this.nrc);

  final int requestedServiceId;
  final int nrc;

  /// Descricao publica do NRC (ISO 14230-3 / ISO 14229), ou `null` se o
  /// codigo nao estiver na tabela conhecida - nesse caso mostre o valor
  /// bruto, nunca um palpite.
  String? get description => describeNegativeResponseCode(nrc);
}

/// A central pediu mais tempo para responder (NRC `0x78`). Quem chamou deve
/// aguardar e tentar ler de novo, sem repetir o pedido original.
final class KwpPending extends KwpResult {
  const KwpPending(this.requestedServiceId);

  final int requestedServiceId;
}

/// Interpreta os bytes brutos de uma resposta KWP2000/UDS.
KwpResult parseKwpResponse(List<int> bytes) {
  if (bytes.length >= 3 && bytes[0] == 0x7F) {
    final requestedServiceId = bytes[1];
    final nrc = bytes[2];
    if (nrc == kResponsePendingNrc) {
      return KwpPending(requestedServiceId);
    }
    return KwpNegativeResponse(requestedServiceId, nrc);
  }
  if (bytes.isEmpty) {
    throw ArgumentError('Resposta KWP vazia');
  }
  final serviceId = bytes.first - 0x40;
  return KwpPositiveResponse(serviceId, bytes.skip(1).toList());
}
