import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Botao que abre um arquivo com o programa padrao do Windows (`Uri.file`
/// + `url_launcher`, que usa o "abrir com" do proprio sistema) - usado
/// tanto para o log automatico quanto para um relatorio ja salvo.
class OpenFileButton extends StatelessWidget {
  const OpenFileButton({super.key, required this.path, this.label = 'Abrir arquivo'});

  final String path;
  final String label;

  Future<void> _abrir(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await launchUrl(Uri.file(path));
    if (!ok) {
      messenger.showSnackBar(const SnackBar(content: Text('Nao foi possivel abrir o arquivo.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => _abrir(context),
      icon: const Icon(Icons.open_in_new),
      label: Text(label),
    );
  }
}
