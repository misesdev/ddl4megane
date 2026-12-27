/// Categoria de um comando AT, usada para agrupar o relatorio do teste de
/// adaptador (item "Teste do adaptador" da etapa 1).
enum AtCommandCategory {
  identificacao,
  reset,
  formatoResposta,
  cabecalho,
  filtro,
  controleDeFluxo,
  mensagensLongas,
  protocolo,
  leituraSomente,
}

/// Um comando AT candidato a ser testado no adaptador.
///
/// Nenhum comando desta lista grava nada na memoria do adaptador (sem
/// `AT PP`, sem `AT BRD`, sem `AT WM`): todos alteram apenas o estado
/// volatil da sessao atual, que se perde ao desligar o adaptador.
class AtCommand {
  const AtCommand(this.command, this.category, this.description);

  final String command;
  final AtCommandCategory category;
  final String description;
}

/// Lista de comandos usados no "teste do adaptador". Os que dependem de um
/// endereco CAN usam o endereco do motor (7E0 envio / 7E8 resposta), que e
/// o unico confirmado de forma independente (e o endereco padrao OBD-II
/// ISO 15765-4, usado tambem pelo DDT4ALL para o X84).
const List<AtCommand> kAdapterTestCommands = [
  AtCommand('ATI', AtCommandCategory.identificacao, 'Identifica o adaptador'),
  AtCommand('AT@1', AtCommandCategory.identificacao, 'Descricao do dispositivo'),
  AtCommand('ATRV', AtCommandCategory.leituraSomente, 'Le a tensao da bateria'),
  AtCommand('ATDP', AtCommandCategory.protocolo, 'Mostra o protocolo atual'),
  AtCommand('ATE0', AtCommandCategory.formatoResposta, 'Desliga o eco do comando enviado'),
  AtCommand('ATL0', AtCommandCategory.formatoResposta, 'Desliga quebra de linha extra'),
  AtCommand('ATS0', AtCommandCategory.formatoResposta, 'Desliga espacos na resposta'),
  AtCommand('ATH1', AtCommandCategory.cabecalho, 'Liga cabecalho CAN na resposta'),
  AtCommand('ATH0', AtCommandCategory.cabecalho, 'Desliga cabecalho CAN na resposta'),
  AtCommand('ATCAF1', AtCommandCategory.formatoResposta, 'Liga formatacao automatica CAN'),
  AtCommand('ATAL', AtCommandCategory.mensagensLongas, 'Permite respostas CAN maiores que 7 bytes'),
  AtCommand('ATCFC1', AtCommandCategory.controleDeFluxo, 'Liga controle de fluxo automatico'),
  AtCommand('ATSP6', AtCommandCategory.protocolo, 'Seleciona protocolo CAN 11 bits / 500 kbps'),
  AtCommand('ATSH7E0', AtCommandCategory.cabecalho, 'Define cabecalho de envio para o motor (7E0)'),
  AtCommand('ATCRA7E8', AtCommandCategory.filtro, 'Filtra respostas apenas do motor (7E8)'),
  AtCommand('ATFCSH7E0', AtCommandCategory.controleDeFluxo, 'Define destino do quadro de controle de fluxo'),
  AtCommand('ATFCSD300000', AtCommandCategory.controleDeFluxo, 'Define os dados do quadro de controle de fluxo'),
  AtCommand('ATFCSM1', AtCommandCategory.controleDeFluxo, 'Controle de fluxo automatico pelo adaptador'),
];
