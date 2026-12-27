import 'package:ddl4megane/logging/exchange_log.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('registra na ordem e inclui comando, resposta e interpretacao', () {
    final log = ExchangeLog();
    log.add('10C0', '50 C0', interpretation: 'Sessao aberta - Motor');
    log.add('17FF00', '57 01 94 02 08', interpretation: 'B1402 encontrado');

    expect(log.entries, hasLength(2));
    expect(log.entries[0].command, '10C0');
    expect(log.entries[1].interpretation, contains('B1402'));
  });

  test('exportAsText inclui titulo e todas as entradas em ordem', () {
    final log = ExchangeLog()
      ..add('ATZ', 'ELM327 v1.5')
      ..add('10C0', '50 C0');

    final text = log.exportAsText(titulo: 'Relatorio de teste');

    expect(text, contains('Relatorio de teste'));
    final posAtz = text.indexOf('ATZ');
    final pos10c0 = text.indexOf('10C0');
    expect(posAtz, greaterThan(0));
    expect(pos10c0, greaterThan(posAtz));
  });

  test('clear remove todas as entradas', () {
    final log = ExchangeLog()..add('ATZ', 'OK');
    log.clear();
    expect(log.entries, isEmpty);
  });

  test('onEntry e chamado em tempo real, na mesma ordem - para gravar em arquivo sem perder nada', () {
    final recebidos = <String>[];
    final log = ExchangeLog(onEntry: (entry) => recebidos.add(entry.command));
    log.add('10C0', '50 C0');
    log.add('17FF00', '57 00');
    expect(recebidos, ['10C0', '17FF00']);
  });
}
