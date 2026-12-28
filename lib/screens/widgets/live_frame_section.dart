import 'package:material_ui/material_ui.dart';

import '../../app_theme.dart';
import '../../services/diagnostic_models.dart';
import 'live_frame_view.dart';

/// Uma secao com titulo dentro de uma tela de dados ao vivo: mostra erro
/// (com a resposta bruta) ou a lista de leituras decodificadas - sempre
/// com a resposta bruta visivel embaixo, mesmo no sucesso, para dar pra
/// conferir os bytes reais contra o campo decodificado direto na tela,
/// sem precisar abrir o arquivo de log.
class LiveFrameSection extends StatelessWidget {
  const LiveFrameSection({super.key, required this.titulo, required this.resultado});

  final String titulo;
  final LiveFrameResult? resultado;

  @override
  Widget build(BuildContext context) {
    final resultado = this.resultado;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(titulo, style: Theme.of(context).textTheme.titleMedium),
            ),
            const SizedBox(height: 4),
            if (resultado == null)
              const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))
            else if (!resultado.sucesso)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: StatusColors.erro),
                    const SizedBox(width: 8),
                    Expanded(child: Text(resultado.erro ?? 'Erro desconhecido.')),
                  ],
                ),
              )
            else ...[
              LiveFrameView(leituras: resultado.leituras),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('Resposta bruta: ${resultado.rawResponse}', style: Theme.of(context).textTheme.bodySmall),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
