/// Velocidades de barramento CAN 11 bits suportadas pelo ELM327
/// (`AT SP 6` = 500 kbps, `AT SP 8` = 250 kbps - documentado na folha de
/// dados publica do chip ELM327, nao especifico da Renault).
///
/// O DDT4ALL trata a velocidade de algumas centrais do X84 (ex: airbag,
/// ar-condicionado) como desconhecida e sonda automaticamente entre essas
/// duas - por isso o driver tenta ambas em vez de supor um valor fixo.
enum CanBusSpeed {
  kbps500('ATSP6'),
  kbps250('ATSP8');

  const CanBusSpeed(this.atCommand);

  final String atCommand;
}
