import 'package:material_ui/material_ui.dart';
import 'package:obd_protocol/obd_protocol.dart';

/// Mostra as leituras de um quadro de dados ao vivo (`FrameFieldReading`)
/// de forma estruturada: uma linha por campo, com nome, valor/unidade (ou
/// categoria) e um aviso quando a fonte nao documenta o fator de escala
/// (nesse caso mostra o valor bruto, nunca uma conversao inventada).
class LiveFrameView extends StatelessWidget {
  const LiveFrameView({super.key, required this.leituras});

  final List<FrameFieldReading> leituras;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: leituras.map((l) => _buildRow(context, l)).toList(),
    );
  }

  Widget _buildRow(BuildContext context, FrameFieldReading l) {
    final field = l.field;
    final String valorTexto;
    if (l.valorCategorico != null) {
      valorTexto = l.valorCategorico!;
    } else if (!field.escalaConfirmada) {
      valorTexto = '${l.valorNumerico!.toStringAsFixed(0)} ${field.unidade ?? ''} (bruto, sem fator de escala confirmado)';
    } else {
      valorTexto = '${l.valorNumerico!.toStringAsFixed(2)} ${field.unidade ?? ''}';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(field.nome)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              valorTexto,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
