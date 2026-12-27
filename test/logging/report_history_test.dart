import 'dart:io';

import 'package:ddl4megane/logging/report_history.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('lista so os relatorios (.txt), do mais novo para o mais antigo pelo nome', () async {
    final installDir = Directory.systemTemp.createTempSync('ddl4megane_historytest_');
    final relatoriosDir = Directory(p.join(installDir.path, 'relatorios'))..createSync(recursive: true);

    File(p.join(relatoriosDir.path, 'relatorio_20261225_090000.txt')).writeAsStringSync('a');
    File(p.join(relatoriosDir.path, 'relatorio_20261227_153000.txt')).writeAsStringSync('b');
    File(p.join(relatoriosDir.path, 'relatorio_20261226_120000.txt')).writeAsStringSync('c');
    File(p.join(relatoriosDir.path, 'nao_e_relatorio.log')).writeAsStringSync('ignorar');

    final arquivos = await listSavedReports(installDirectoryOverride: installDir);

    expect(arquivos.map((f) => p.basename(f.path)), [
      'relatorio_20261227_153000.txt',
      'relatorio_20261226_120000.txt',
      'relatorio_20261225_090000.txt',
    ]);
  });

  test('pasta sem relatorios devolve lista vazia', () async {
    final installDir = Directory.systemTemp.createTempSync('ddl4megane_historytest_vazia_');
    final arquivos = await listSavedReports(installDirectoryOverride: installDir);
    expect(arquivos, isEmpty);
  });
}
