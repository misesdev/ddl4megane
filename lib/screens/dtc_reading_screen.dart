import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../catalog/catalog.dart';
import '../services/diagnostic_models.dart';
import '../services/diagnostic_service.dart';
import 'eps_calibration_screen.dart';
import 'motor_live_data_screen.dart';
import 'report_screen.dart';
import 'widgets/confirm_action_dialog.dart';
import 'widgets/disconnect_action.dart';

/// Quarta tela: le os codigos de falha de uma central, mostrando a
/// descricao do catalogo (ou "sem descricao") ao lado da resposta bruta.
/// Tambem reune, para a central certa, as acoes que mexem de verdade no
/// carro: apagar codigos (qualquer central), calibrar a EPS (so EPS) e
/// resetar os aprendizados do motor (so Motor).
class DtcReadingScreen extends StatefulWidget {
  const DtcReadingScreen({super.key, required this.service, required this.central});

  final DiagnosticService service;
  final CentralInfo central;

  @override
  State<DtcReadingScreen> createState() => _DtcReadingScreenState();
}

class _DtcReadingScreenState extends State<DtcReadingScreen> {
  DtcReadResult? _result;
  bool _executandoAcao = false;

  @override
  void initState() {
    super.initState();
    _ler();
  }

  Future<void> _ler() async {
    setState(() => _result = null);
    final result = await widget.service.readDtc(widget.central);
    if (!mounted) return;
    setState(() => _result = result);
  }

  void _mostrarResultado(String titulo, {required bool sucesso, required String detalhe, required String rawResponse}) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(sucesso ? Icons.check_circle : Icons.error, color: sucesso ? StatusColors.ok : StatusColors.erro),
            const SizedBox(width: 8),
            Expanded(child: Text(titulo)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(detalhe),
              if (rawResponse.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Resposta bruta: $rawResponse', style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK'))],
      ),
    );
  }

  Future<void> _verIdentificacao() async {
    setState(() => _executandoAcao = true);
    final result = await widget.service.readIdentification(widget.central);
    if (!mounted) return;
    setState(() => _executandoAcao = false);

    if (!result.sucesso || result.info == null) {
      _mostrarResultado('Nao foi possivel ler a identificacao', sucesso: false, detalhe: result.erro ?? 'Erro desconhecido.', rawResponse: result.rawResponse);
      return;
    }

    final info = result.info!;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Identificacao - ${widget.central.nome}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('N. peca Renault: ${info.numeroPecaRenault}'),
              Text('N. hardware: ${info.numeroHardware}'),
              Text('N. programa: ${info.numeroPrograma}'),
              Text('N. versao software: ${info.numeroVersaoSoftware}'),
              Text('N. calibracao: ${info.numeroCalibracao}'),
              Text('N. fornecedor: ${info.numeroFornecedor}'),
              Text('N. diagnostico: ${info.numeroDiagnostico}'),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK'))],
      ),
    );
  }

  Future<void> _apagarCodigos() async {
    final confirmou = await confirmAction(
      context,
      titulo: 'Apagar codigos de ${widget.central.nome}?',
      mensagem: 'Isso apaga todos os codigos de falha guardados nesta central. Nao desfaz a causa do problema - '
          'se a falha ainda existir, o codigo pode voltar.',
    );
    if (!confirmou) return;

    setState(() => _executandoAcao = true);
    final result = await widget.service.eraseDtc(widget.central);
    if (!mounted) return;
    setState(() => _executandoAcao = false);
    _mostrarResultado(
      result.sucesso ? 'Codigos apagados' : 'Nao foi possivel apagar',
      sucesso: result.sucesso,
      detalhe: result.sucesso ? 'A central confirmou o apagamento.' : (result.erro ?? 'Erro desconhecido.'),
      rawResponse: result.rawResponse,
    );
    if (result.sucesso) await _ler();
  }

  Future<void> _resetarAprendizadosMotor() async {
    final confirmou = await confirmAction(
      context,
      titulo: 'Resetar TODOS os aprendizados do motor?',
      mensagem: 'Nao existe, nos arquivos consultados, um comando dedicado so a borboleta. Este comando '
          '(ECUReset, modo 255) reseta ao mesmo tempo: borboleta motorizada, marcha lenta, adaptativos de '
          'mistura (riqueza) e couplemetro. Depois do reset, siga os 2 procedimentos confirmados abaixo (manual '
          'tecnico Renault) para a borboleta e o couplemetro - marcha lenta e mistura nao tem procedimento fixo '
          'documentado, reaprendem sozinhos dirigindo normalmente.',
      precondicoes: const [
        '1. Batentes da borboleta: com a ignicao ligada e o motor DESLIGADO, espere 30 segundos sem tocar no '
            'acelerador - e o tempo que a central leva para gravar as batentes MAXIMA e MINIMA.',
        '2. Alvo do volante do motor/couplemetro: de a partida e, em uma via segura, acelere em 3a marcha ate '
            '4000 rpm e depois solte o acelerador ate o corte de combustivel religar - repita essa sequencia '
            'duas vezes seguidas.',
        '3. Marcha lenta e mistura (riqueza): nao ha procedimento fixo confirmado nas fontes consultadas - a '
            'central reaprende sozinha rodando normalmente, incluindo trechos parado em marcha lenta e '
            'variacoes de aceleracao/desaceleracao nos primeiros quilometros.',
      ],
      textoConfirmar: 'Resetar',
    );
    if (!confirmou) return;

    setState(() => _executandoAcao = true);
    final result = await widget.service.resetMotorLearnings();
    if (!mounted) return;
    setState(() => _executandoAcao = false);
    _mostrarResultado(
      result.sucesso ? 'Aprendizados resetados' : 'Nao foi possivel resetar',
      sucesso: result.sucesso,
      detalhe: result.sucesso
          ? 'A central confirmou o reset. Agora siga os 2 procedimentos (batentes da borboleta e alvo do '
              'couplemetro) descritos antes de confirmar esta acao.'
          : (result.erro ?? 'Erro desconhecido.'),
      rawResponse: result.rawResponse,
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.central.nome),
        actions: [
          IconButton(
            tooltip: 'Ver identificacao',
            icon: const Icon(Icons.badge_outlined),
            onPressed: _verIdentificacao,
          ),
          IconButton(
            tooltip: 'Ver relatorio',
            icon: const Icon(Icons.description_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ReportScreen(log: widget.service.log, logFilePath: widget.service.logFilePath, service: widget.service)),
            ),
          ),
          DisconnectAction(service: widget.service),
        ],
      ),
      body: SafeArea(
        child: result == null
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _ler,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (!result.sucesso) _buildErro(context, result) else _buildSucesso(context, result),
                    const SizedBox(height: 16),
                    _buildAcoes(context),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildAcoes(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Acoes', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _executandoAcao ? null : _apagarCodigos,
          icon: const Icon(Icons.delete_outline),
          label: const Text('Apagar codigos desta central'),
        ),
        if (widget.central.id == 'EPS') ...[
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => EpsCalibrationScreen(service: widget.service)),
            ),
            icon: const Icon(Icons.settings_suggest_outlined),
            label: const Text('Abrir calibracao / dados ao vivo da EPS'),
          ),
        ],
        if (widget.central.id == 'Motor') ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => MotorLiveDataScreen(service: widget.service)),
            ),
            icon: const Icon(Icons.speed),
            label: const Text('Ver dados ao vivo do motor'),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _executandoAcao ? null : _resetarAprendizadosMotor,
            icon: const Icon(Icons.restart_alt),
            label: const Text('Resetar todos os aprendizados do motor'),
          ),
        ],
        if (_executandoAcao) const Padding(
          padding: EdgeInsets.only(top: 12),
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
    );
  }

  Widget _buildErro(BuildContext context, DtcReadResult result) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.error, color: StatusColors.erro),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Nao foi possivel ler esta central',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(result.erro ?? 'Erro desconhecido.'),
            if (result.rawResponse.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Resposta bruta: ${result.rawResponse}', style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSucesso(BuildContext context, DtcReadResult result) {
    if (result.findings.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.check_circle, color: StatusColors.ok),
              const SizedBox(width: 8),
              const Expanded(child: Text('Nenhum codigo de falha encontrado nesta central.')),
            ],
          ),
        ),
      );
    }

    return Column(
      children: result.findings.map((f) => _buildFindingCard(context, f)).toList(),
    );
  }

  Widget _buildFindingCard(BuildContext context, DtcFinding f) {
    final catalogo = f.catalogo;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(f.entry.code.code, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              catalogo?.descricao ?? 'Sem descricao confirmada para este codigo.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            if (catalogo != null && catalogo.fonte != null) ...[
              const SizedBox(height: 4),
              Text('Fonte: ${catalogo.fonte}', style: Theme.of(context).textTheme.bodySmall),
            ],
            if (catalogo?.observacao != null) ...[
              const SizedBox(height: 4),
              Text(catalogo!.observacao!, style: Theme.of(context).textTheme.bodySmall),
            ],
            const Divider(height: 24),
            Text(
              'Byte de status bruto: 0x${f.entry.statusByte.toRadixString(16).padLeft(2, '0').toUpperCase()}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
