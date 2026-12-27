import 'dart:io';

import 'package:path/path.dart' as p;

import 'exchange_log.dart';
import 'writable_directory.dart';

/// Grava cada entrada do [ExchangeLog] num arquivo em tempo real, a
/// medida que acontece - diferente do relatorio da tela "Relatorio"
/// (que so grava quando o usuario aperta o botao), isto aqui existe
/// justamente para sobreviver a uma queda de conexao ou a um travamento
/// do app: o arquivo ja esta no disco, comando por comando, antes de
/// qualquer problema acontecer.
///
/// Usa escrita sincrona (`writeAsStringSync` com `flush: true`) em vez de
/// um `IOSink` em stream: um `IOSink` tem estado assincrono por tras
/// (`flush()` nao pode ser chamado em paralelo com `write()`), o que
/// derrubava o app quando duas entradas chegavam em sequencia rapida.
/// Escrita sincrona e mais simples e segura aqui, porque cada entrada e
/// pequena e nao acontecem muitas por segundo.
class SessionFileLogger {
  SessionFileLogger._(this.path);

  /// Caminho completo do arquivo - mostre isto ao usuario para ele achar
  /// o log depois.
  final String path;

  /// Abre um novo arquivo de log para esta sessao, numa subpasta `logs`
  /// dentro da pasta de instalacao (ver [resolveWritableDirectory]).
  ///
  /// [installDirectoryOverride] existe so para teste (evita gravar de
  /// verdade na pasta onde o executavel de teste esta rodando).
  static Future<SessionFileLogger> open({Directory? installDirectoryOverride}) async {
    final logsDir = await resolveWritableDirectory('logs', installDirectoryOverride: installDirectoryOverride);

    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final fileName =
        'sessao_${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}${two(now.second)}.log';
    final file = File(p.join(logsDir.path, fileName));
    file.writeAsStringSync('Log de sessao - ${now.toIso8601String()}\n${'=' * 40}\n', flush: true);

    return SessionFileLogger._(file.path);
  }

  /// Chame a cada entrada nova do [ExchangeLog] (`ExchangeLog(onEntry:
  /// logger.logEntry)`). Grava e forca a escrita no disco na hora.
  void logEntry(LogEntry entry) {
    File(path).writeAsStringSync(entry.toLine(), mode: FileMode.append, flush: true);
  }
}
