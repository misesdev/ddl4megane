/// Tabela publica de codigos de resposta negativa (NRC) do KWP2000/UDS.
///
/// Fonte: ISO 14230-3 / ISO 14229 Anexo A (tabela padrao de industria,
/// usada por qualquer ferramenta de diagnostico compativel, nao e um
/// segredo da Renault nem foi copiada do DDT4ALL).
const Map<int, String> kNegativeResponseCodes = {
  0x10: 'Rejeitado de forma generica',
  0x11: 'Servico nao suportado pela central',
  0x12: 'Sub-funcao nao suportada',
  0x13: 'Tamanho da mensagem incorreto ou formato invalido',
  0x21: 'Central ocupada, repita o pedido',
  0x22: 'Condicoes atuais nao permitem o pedido',
  0x23: 'Central ainda nao esta pronta (apos reset)',
  0x24: 'Pedido fora de sequencia',
  0x31: 'Pedido fora da faixa permitida',
  0x33: 'Acesso negado por seguranca',
  0x35: 'Chave de seguranca invalida',
  0x36: 'Numero de tentativas de seguranca excedido',
  0x37: 'Tempo minimo entre tentativas de seguranca nao respeitado',
  0x78: 'Resposta pendente: a central esta processando o pedido',
  0x7E: 'Sub-funcao nao suportada na sessao atual',
  0x7F: 'Servico nao suportado na sessao atual',
};

/// Codigo de resposta pendente ("aguarde, estou processando").
const int kResponsePendingNrc = 0x78;

/// Devolve a descricao em portugues de um NRC, ou `null` se nao estiver na
/// tabela publica (nesse caso o chamador deve mostrar o valor bruto, nunca
/// um palpite).
String? describeNegativeResponseCode(int nrc) => kNegativeResponseCodes[nrc];
