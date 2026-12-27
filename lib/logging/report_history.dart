import 'dart:io';

import 'writable_directory.dart';

/// Lista os relatorios ja extraidos (`FindingsReportWriter`), do mais
/// novo para o mais antigo - usado pela tela de historico, acessivel
/// sem precisar conectar no carro.
///
/// A ordenacao e por nome de arquivo (nao por data de modificacao do
/// sistema de arquivos): o nome ja tem o timestamp no formato
/// `relatorio_AAAAMMDD_HHMMSS.txt`, entao a ordem lexicografica reversa
/// e a mesma coisa que ordenar por data/hora.
Future<List<File>> listSavedReports({Directory? installDirectoryOverride}) async {
  final dir = await resolveWritableDirectory('relatorios', installDirectoryOverride: installDirectoryOverride);
  final entries = await dir.list().toList();
  final files = entries.whereType<File>().where((f) => f.path.endsWith('.txt')).toList();
  files.sort((a, b) => b.path.compareTo(a.path));
  return files;
}
