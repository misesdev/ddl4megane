import 'dart:io';

import 'package:path/path.dart' as p;

import 'exchange_log.dart';
import 'writable_directory.dart';

/// Salva o relatorio de uma sessao em um arquivo de texto, para o usuario
/// poder abrir e mandar (ex: por WhatsApp, e-mail).
class ReportWriter {
  const ReportWriter();

  Future<File> save(ExchangeLog log, {String? titulo, Directory? installDirectoryOverride}) async {
    final reportsDir = await resolveWritableDirectory('relatorios', installDirectoryOverride: installDirectoryOverride);
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final fileName =
        'diagnostico_${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}${two(now.second)}.txt';
    final file = File(p.join(reportsDir.path, fileName));
    await file.writeAsString(log.exportAsText(titulo: titulo));
    return file;
  }
}
