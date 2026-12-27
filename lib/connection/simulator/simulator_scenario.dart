/// Cenarios prontos do simulador, para exercitar o aplicativo inteiro sem
/// carro (item 8 das regras de qualidade da etapa 1).
enum SimulatorScenario {
  /// Todas as centrais respondem normalmente, com os codigos conhecidos
  /// do catalogo no motor, painel e direcao.
  tudoNormal('Tudo normal (com os codigos conhecidos do carro)'),

  /// O clone recusa alguns comandos AT avancados (como no adaptador real
  /// do usuario) e a direcao devolve uma resposta incompreensivel ao
  /// pedido de leitura de falhas - reproduz o problema relatado.
  cloneComLimitacoes('Clone com limitacoes (recusa comandos; direcao com resposta estranha)'),

  /// O painel nao responde em nenhuma velocidade de barramento.
  painelNaoResponde('Uma central (painel) nao responde'),

  /// A conexao cai no meio da leitura de uma central.
  quedaDeConexao('Queda de conexao no meio da leitura');

  const SimulatorScenario(this.descricao);

  final String descricao;
}
