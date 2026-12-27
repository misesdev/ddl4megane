import 'dart:io';

import 'package:ddl4megane/logging/exchange_log.dart';
import 'package:ddl4megane/logging/session_file_logger.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _FakePathProviderPlatform extends PathProviderPlatform {
  @override
  Future<String?> getApplicationDocumentsPath() async {
    return Directory.systemTemp.createTempSync('ddl4megane_logtest_docs_').path;
  }
}

void main() {
  setUp(() {
    PathProviderPlatform.instance = _FakePathProviderPlatform();
  });

  test('grava varias entradas em sequencia rapida sem travar (bug real ja corrigido)', () async {
    final installDir = Directory.systemTemp.createTempSync('ddl4megane_logtest_install_');
    final logger = await SessionFileLogger.open(installDirectoryOverride: installDir);
    final log = ExchangeLog(onEntry: logger.logEntry);

    // Antes da correcao, duas chamadas de log() em sequencia (sem await
    // entre elas) derrubavam o app com "StreamSink is bound to a
    // stream" - exatamente o padrao de uso real (varios comandos AT
    // seguidos no teste do adaptador).
    for (var i = 0; i < 20; i++) {
      log.add('comando$i', 'resposta$i');
    }

    final conteudo = File(logger.path).readAsStringSync();
    expect(conteudo, contains('comando0'));
    expect(conteudo, contains('comando19'));
    expect(conteudo, contains('resposta19'));
  });

  test('o arquivo fica no caminho informado e comeca com um cabecalho', () async {
    final installDir = Directory.systemTemp.createTempSync('ddl4megane_logtest_install_');
    final logger = await SessionFileLogger.open(installDirectoryOverride: installDir);
    final conteudo = File(logger.path).readAsStringSync();
    expect(conteudo, contains('Log de sessao'));
    expect(File(logger.path).existsSync(), isTrue);
  });

  test('grava na pasta de instalacao (subpasta logs), nao em Documentos', () async {
    final installDir = Directory.systemTemp.createTempSync('ddl4megane_logtest_install_');
    final logger = await SessionFileLogger.open(installDirectoryOverride: installDir);
    expect(logger.path, startsWith(installDir.path));
    expect(logger.path, contains('logs'));
  });

  test('cai de volta para Documentos se a pasta de instalacao nao for gravavel', () async {
    // Um arquivo comum no lugar da pasta faz "logsDir.create()" falhar
    // (ja existe um arquivo com esse nome) - simula pasta de instalacao
    // sem permissao de escrita (ex: "Program Files").
    final parent = Directory.systemTemp.createTempSync('ddl4megane_logtest_naogravavel_');
    File(p.join(parent.path, 'logs')).writeAsStringSync('nao sou uma pasta');

    final logger = await SessionFileLogger.open(installDirectoryOverride: parent);

    expect(logger.path, isNot(startsWith(parent.path)));
    expect(File(logger.path).existsSync(), isTrue);
  });
}
