import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../logging/report_history.dart';
import 'widgets/open_file_button.dart';

/// Lista os relatorios ja extraidos (ver `FindingsReportWriter`), do mais
/// novo para o mais antigo - acessivel direto da tela inicial, sem
/// precisar conectar no carro.
class ReportHistoryScreen extends StatefulWidget {
  const ReportHistoryScreen({super.key});

  @override
  State<ReportHistoryScreen> createState() => _ReportHistoryScreenState();
}

class _ReportHistoryScreenState extends State<ReportHistoryScreen> {
  List<File>? _arquivos;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    final arquivos = await listSavedReports();
    if (!mounted) return;
    setState(() => _arquivos = arquivos);
  }

  @override
  Widget build(BuildContext context) {
    final arquivos = _arquivos;
    return Scaffold(
      appBar: AppBar(title: const Text('Relatorios anteriores')),
      body: SafeArea(
        child: arquivos == null
            ? const Center(child: CircularProgressIndicator())
            : arquivos.isEmpty
                ? _buildVazio(context)
                : RefreshIndicator(
                    onRefresh: _carregar,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: arquivos.length,
                      itemBuilder: (context, index) => _buildTile(context, arquivos[index]),
                    ),
                  ),
      ),
    );
  }

  Widget _buildVazio(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 40),
        Icon(Icons.history, size: 48, color: Theme.of(context).colorScheme.outline),
        const SizedBox(height: 16),
        const Text(
          'Nenhum relatorio extraido ainda. Conecte no carro, leia os codigos de uma central e toque em '
          '"Extrair relatorio" na tela de Relatorio.',
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildTile(BuildContext context, File file) {
    final nomeArquivo = p.basename(file.path);
    return Card(
      child: ListTile(
        leading: const Icon(Icons.description_outlined),
        title: Text(_formatarDataDoNome(nomeArquivo)),
        subtitle: Text(nomeArquivo, style: Theme.of(context).textTheme.bodySmall),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => _ReportDetailScreen(file: file)),
        ),
      ),
    );
  }

  /// Converte `relatorio_AAAAMMDD_HHMMSS.txt` em "DD/MM/AAAA HH:MM:SS".
  /// Se o nome nao bater com esse formato (arquivo renomeado manualmente),
  /// devolve o proprio nome, sem arriscar uma data errada.
  String _formatarDataDoNome(String nomeArquivo) {
    final match = RegExp(r'^relatorio_(\d{4})(\d{2})(\d{2})_(\d{2})(\d{2})(\d{2})\.txt$').firstMatch(nomeArquivo);
    if (match == null) return nomeArquivo;
    final [ano, mes, dia, hora, minuto, segundo] = match.groups([1, 2, 3, 4, 5, 6]);
    return '$dia/$mes/$ano $hora:$minuto:$segundo';
  }
}

/// Tela de detalhe de um relatorio salvo: mostra o conteudo do arquivo e
/// deixa abrir com o programa padrao do Windows - nao depende de conexao
/// com o carro, so le o arquivo do disco.
class _ReportDetailScreen extends StatefulWidget {
  const _ReportDetailScreen({required this.file});

  final File file;

  @override
  State<_ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<_ReportDetailScreen> {
  String? _conteudo;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _ler();
  }

  Future<void> _ler() async {
    try {
      final conteudo = await widget.file.readAsString();
      if (!mounted) return;
      setState(() => _conteudo = conteudo);
    } catch (e) {
      if (!mounted) return;
      setState(() => _erro = 'Nao foi possivel ler o arquivo: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(p.basename(widget.file.path))),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: _erro != null
                    ? Text(_erro!)
                    : _conteudo == null
                        ? const Center(child: CircularProgressIndicator())
                        : SelectableText(_conteudo!, style: const TextStyle(fontFamily: 'monospace')),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: OpenFileButton(path: widget.file.path, label: 'Abrir arquivo'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
