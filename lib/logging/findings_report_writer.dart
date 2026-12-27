import 'dart:io';

import 'package:path/path.dart' as p;

import '../catalog/catalog.dart';
import '../services/diagnostic_models.dart';
import 'writable_directory.dart';

/// Monta e salva o relatorio extraido da sessao: para cada central
/// visitada, os codigos de falha encontrados com a descricao/fonte do
/// catalogo - pensado para levar a uma oficina ou pesquisar o problema
/// depois, diferente do log bruto comando a comando (esse continua so no
/// arquivo gravado por `SessionFileLogger`).
class FindingsReportWriter {
  const FindingsReportWriter();

  Future<File> save({
    required Catalog catalog,
    required Map<String, DtcReadResult> resultadosPorCentral,
    Directory? installDirectoryOverride,
  }) async {
    final dir = await resolveWritableDirectory('relatorios', installDirectoryOverride: installDirectoryOverride);
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final fileName =
        'relatorio_${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}${two(now.second)}.txt';
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(_buildText(catalog, resultadosPorCentral, now));
    return file;
  }

  String _buildText(Catalog catalog, Map<String, DtcReadResult> resultadosPorCentral, DateTime now) {
    final buffer = StringBuffer()
      ..writeln('Relatorio de diagnostico - ${catalog.veiculo.modelo}')
      ..writeln('Motor: ${catalog.veiculo.motor} | Ano: ${catalog.veiculo.anoModelo}')
      ..writeln('Extraido em: ${now.toIso8601String()}')
      ..writeln('=' * 50)
      ..writeln();

    if (resultadosPorCentral.isEmpty) {
      buffer.writeln('Nenhuma central foi lida nesta sessao.');
      return buffer.toString();
    }

    for (final entry in resultadosPorCentral.entries) {
      final central = catalog.buscarCentral(entry.key);
      final nome = central?.nome ?? entry.key;
      final resultado = entry.value;

      buffer
        ..writeln(nome)
        ..writeln('-' * nome.length);

      if (!resultado.sucesso) {
        buffer.writeln('Nao foi possivel ler esta central: ${resultado.erro ?? 'erro desconhecido'}');
      } else if (resultado.findings.isEmpty) {
        buffer.writeln('Nenhum codigo de falha encontrado.');
      } else {
        for (final finding in resultado.findings) {
          final catalogo = finding.catalogo;
          final statusHex = finding.entry.statusByte.toRadixString(16).padLeft(2, '0').toUpperCase();
          buffer.writeln('- ${finding.entry.code.code}: ${catalogo?.descricao ?? 'Sem descricao confirmada para este codigo.'}');
          buffer.writeln('  Byte de status bruto: 0x$statusHex');
          if (catalogo?.fonte != null) {
            buffer.writeln('  Fonte: ${catalogo!.fonte}');
          }
          if (catalogo?.observacao != null) {
            buffer.writeln('  Observacao: ${catalogo!.observacao}');
          }
        }
      }
      buffer.writeln();
    }

    return buffer.toString();
  }
}
