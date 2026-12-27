import 'package:material_ui/material_ui.dart';
import 'package:obd_protocol/obd_protocol.dart';

import '../app_theme.dart';
import '../services/diagnostic_models.dart';
import '../services/diagnostic_service.dart';
import 'report_screen.dart';
import 'widgets/confirm_action_dialog.dart';
import 'widgets/disconnect_action.dart';
import 'widgets/live_frame_view.dart';

/// Tela dedicada da direcao eletrica (EPS): ao abrir, le o quadro de
/// dados ao vivo da central (`21 01`) - so leitura, nunca dispara a
/// calibracao sozinha. Calibrar so acontece se o usuario tocar no botao
/// e confirmar.
class EpsCalibrationScreen extends StatefulWidget {
  const EpsCalibrationScreen({super.key, required this.service});

  final DiagnosticService service;

  @override
  State<EpsCalibrationScreen> createState() => _EpsCalibrationScreenState();
}

class _EpsCalibrationScreenState extends State<EpsCalibrationScreen> {
  LiveFrameResult? _dados;
  bool _carregando = false;

  @override
  void initState() {
    super.initState();
    _atualizar();
  }

  Future<void> _atualizar() async {
    setState(() => _carregando = true);
    final result = await widget.service.readEpsLiveFrame();
    if (!mounted) return;
    setState(() {
      _dados = result;
      _carregando = false;
    });
  }

  FrameFieldReading? _campo(String nome) {
    final dados = _dados;
    if (dados == null || !dados.sucesso) return null;
    for (final l in dados.leituras) {
      if (l.field.nome == nome) return l;
    }
    return null;
  }

  Future<void> _calibrar() async {
    final confirmou = await confirmAction(
      context,
      titulo: 'Calibrar a direcao eletrica?',
      mensagem: 'Executa a rotina de calibracao do angulo da EPS (corrige o DF053/C1602, "configuracao da central, '
          'calibracao nao feita"). O procedimento fisico abaixo e o mesmo descrito no manual tecnico Renault para '
          'esta central (DA Electrique N, software 8341) para a operacao equivalente (CF085, "apprentissage angle '
          'volant") - siga a ordem exata, os passos antes/durante/depois importam.',
      precondicoes: const [
        '1. ANTES de tocar em "Calibrar": com o motor ligado, gire o volante ate a batente esquerda e depois ate a '
            'batente direita, e deixe o carro com as rodas retas e o volante no ponto medio.',
        '2. Toque em "Calibrar" e, ENQUANTO a rotina roda, gire o volante um quarto de volta para a esquerda - e '
            'esse movimento que a central espera para considerar a rotina concluida.',
        '3. DEPOIS que a tela mostrar sucesso: desligue a ignicao e espere 15 segundos antes de ligar de novo (a '
            'central so grava a calibracao nesse intervalo).',
        '4. Ligue a ignicao de novo e gire o volante ate as duas batentes (esquerda e direita) mais uma vez antes '
            'de considerar o procedimento terminado.',
        'Bateria com tensao normal (acima de 12V) - a EPS so reage entre 10V e 18V.',
      ],
      textoConfirmar: 'Calibrar',
    );
    if (!confirmou) return;

    setState(() => _carregando = true);
    final result = await widget.service.calibrateEpsAngle();
    if (!mounted) return;

    await _atualizar();
    if (!mounted) return;

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(result.sucesso ? Icons.check_circle : Icons.error, color: result.sucesso ? StatusColors.ok : StatusColors.erro),
            const SizedBox(width: 8),
            const Expanded(child: Text('Resultado da calibracao')),
          ],
        ),
        content: Text(
          result.sucesso
              ? '${result.status?.rotulo ?? 'Sem status.'}\n\n'
                  'Nao esqueca os passos 3 e 4: desligue a ignicao, espere 15 segundos, ligue de novo e gire o '
                  'volante ate as duas batentes antes de considerar terminado.\n\n'
                  'Os dados ao vivo foram atualizados abaixo.'
              : result.erro ?? 'Erro desconhecido.',
        ),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dados = _dados;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Direcao eletrica (EPS)'),
        actions: [
          IconButton(
            tooltip: 'Atualizar dados ao vivo',
            icon: const Icon(Icons.refresh),
            onPressed: _carregando ? null : _atualizar,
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
        child: dados == null
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _atualizar,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (!dados.sucesso) _buildErro(context, dados) else ...[
                      _buildResumoCalibracao(context),
                      const SizedBox(height: 12),
                      Text('Todos os dados da central', style: Theme.of(context).textTheme.titleMedium),
                      Card(child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: LiveFrameView(leituras: dados.leituras))),
                    ],
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _carregando ? null : _calibrar,
                      icon: const Icon(Icons.settings_suggest_outlined),
                      label: const Text('Calibrar direcao eletrica (angulo)'),
                    ),
                    if (_carregando) const Padding(padding: EdgeInsets.only(top: 12), child: Center(child: CircularProgressIndicator())),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildErro(BuildContext context, LiveFrameResult dados) {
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
                Expanded(child: Text('Nao foi possivel ler os dados ao vivo', style: Theme.of(context).textTheme.titleMedium)),
              ],
            ),
            const SizedBox(height: 8),
            Text(dados.erro ?? 'Erro desconhecido.'),
          ],
        ),
      ),
    );
  }

  Widget _buildResumoCalibracao(BuildContext context) {
    final statusCampo = _campo('Status de calibracao');
    final statusTexto = statusCampo?.valorCategorico ?? 'Desconhecido';
    final calibrado = statusCampo?.rawValue == 2 || statusCampo?.rawValue == 3;

    return Card(
      color: calibrado ? null : Theme.of(context).colorScheme.errorContainer.withValues(alpha: 0.5),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(calibrado ? Icons.check_circle : Icons.warning_amber, color: calibrado ? StatusColors.ok : StatusColors.atencao, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Status de calibracao', style: Theme.of(context).textTheme.titleSmall),
                  Text(statusTexto, style: Theme.of(context).textTheme.titleLarge),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
