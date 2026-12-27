/// Os quatro niveis de operacao do programa (ver seção 2 das regras de
/// seguranca). A seguranca real de cada nivel vem da lista de permitidos
/// (exata, por comando) em `security_lock.dart`, nao deste liga/desliga -
/// ligar um nivel aqui so o torna elegivel; o comando especifico ainda
/// precisa estar na lista de permitidos (global ou por central) para
/// passar.
enum DiagnosticLevel {
  ler,
  apagar,
  aprender,
  gravar;

  String get rotulo => switch (this) {
        DiagnosticLevel.ler => 'Ler',
        DiagnosticLevel.apagar => 'Apagar',
        DiagnosticLevel.aprender => 'Aprender',
        DiagnosticLevel.gravar => 'Gravar',
      };
}

/// Quais niveis estao ligados. Mudar isto exige decisao explicita e,
/// ainda assim, nenhum comando passa sem estar tambem na lista de
/// permitidos - nunca exponha isto como opcao na tela.
const Map<DiagnosticLevel, bool> kDiagnosticLevelEnabled = {
  DiagnosticLevel.ler: true,
  DiagnosticLevel.apagar: true,
  DiagnosticLevel.aprender: true,
  DiagnosticLevel.gravar: true,
};
