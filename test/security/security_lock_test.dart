import 'package:ddl4megane/security/diagnostic_level.dart';
import 'package:ddl4megane/security/security_lock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const lock = SecurityLock();

  group('comandos genericos permitidos no nivel LER (qualquer central)', () {
    for (final cmd in ['10C0', '2180', '17FF00', '10 C0', '21 80', '17 ff 00']) {
      test('aceita "$cmd"', () {
        final decision = lock.checkCommand(commandHex: cmd, level: DiagnosticLevel.ler);
        expect(decision.allowed, isTrue, reason: decision.reason);
      });
    }
  });

  group('apagar codigos (14FF00)', () {
    test('aceito no nivel apagar', () {
      final decision = lock.checkCommand(commandHex: '14FF00', level: DiagnosticLevel.apagar, ecuId: 'Motor');
      expect(decision.allowed, isTrue, reason: decision.reason);
    });

    test('recusado em outro nivel mesmo sendo o comando certo', () {
      final decision = lock.checkCommand(commandHex: '14FF00', level: DiagnosticLevel.ler);
      expect(decision.allowed, isFalse);
    });

    test('qualquer outro sub-byte do servico 0x14 e recusado (nao esta na lista)', () {
      final decision = lock.checkCommand(commandHex: '140100', level: DiagnosticLevel.apagar);
      expect(decision.allowed, isFalse);
    });
  });

  group('calibracao da EPS (310100/310101) - so para a central EPS', () {
    test('310100 aceito no nivel gravar para EPS', () {
      final decision = lock.checkCommand(commandHex: '310100', level: DiagnosticLevel.gravar, ecuId: 'EPS');
      expect(decision.allowed, isTrue, reason: decision.reason);
    });

    test('310101 (consulta de status) tambem aceito para EPS', () {
      final decision = lock.checkCommand(commandHex: '310101', level: DiagnosticLevel.gravar, ecuId: 'EPS');
      expect(decision.allowed, isTrue, reason: decision.reason);
    });

    test('310100 recusado se mandado para outra central', () {
      final decision = lock.checkCommand(commandHex: '310100', level: DiagnosticLevel.gravar, ecuId: 'Motor');
      expect(decision.allowed, isFalse);
    });

    test('310100 recusado sem informar a central (ecuId nulo)', () {
      final decision = lock.checkCommand(commandHex: '310100', level: DiagnosticLevel.gravar);
      expect(decision.allowed, isFalse);
    });

    test('qualquer outro sub-byte do servico 0x31 na EPS e recusado', () {
      final decision = lock.checkCommand(commandHex: '319999', level: DiagnosticLevel.gravar, ecuId: 'EPS');
      expect(decision.allowed, isFalse);
    });
  });

  group('dados ao vivo (21xx) - so para a central certa, nivel ler', () {
    test('2101 aceito para EPS', () {
      final decision = lock.checkCommand(commandHex: '2101', level: DiagnosticLevel.ler, ecuId: 'EPS');
      expect(decision.allowed, isTrue, reason: decision.reason);
    });

    test('2101 recusado para outra central', () {
      final decision = lock.checkCommand(commandHex: '2101', level: DiagnosticLevel.ler, ecuId: 'Motor');
      expect(decision.allowed, isFalse);
    });

    test('21A0 aceito para Motor', () {
      final decision = lock.checkCommand(commandHex: '21A0', level: DiagnosticLevel.ler, ecuId: 'Motor');
      expect(decision.allowed, isTrue, reason: decision.reason);
    });

    test('21A0 recusado para outra central', () {
      final decision = lock.checkCommand(commandHex: '21A0', level: DiagnosticLevel.ler, ecuId: 'EPS');
      expect(decision.allowed, isFalse);
    });
  });

  group('dados de colisao do airbag, ABS/ESP e ar-condicionado', () {
    test('2102 aceito para Airbag, recusado para outra central', () {
      expect(lock.checkCommand(commandHex: '2102', level: DiagnosticLevel.ler, ecuId: 'Airbag').allowed, isTrue);
      expect(lock.checkCommand(commandHex: '2102', level: DiagnosticLevel.ler, ecuId: 'Motor').allowed, isFalse);
    });

    test('2104 aceito para AbsEsp, recusado para outra central', () {
      expect(lock.checkCommand(commandHex: '2104', level: DiagnosticLevel.ler, ecuId: 'AbsEsp').allowed, isTrue);
      expect(lock.checkCommand(commandHex: '2104', level: DiagnosticLevel.ler, ecuId: 'Motor').allowed, isFalse);
    });

    test('21C1 aceito para ArCondicionado, recusado para outra central', () {
      expect(lock.checkCommand(commandHex: '21C1', level: DiagnosticLevel.ler, ecuId: 'ArCondicionado').allowed, isTrue);
      expect(lock.checkCommand(commandHex: '21C1', level: DiagnosticLevel.ler, ecuId: 'Motor').allowed, isFalse);
    });
  });

  group('candidatos experimentais de leitura de DTC do Airbag', () {
    for (final cmd in ['13', '13FF00', '1802FF00', '1803FF00', '18FF00']) {
      test('$cmd aceito no nivel ler so para Airbag', () {
        expect(lock.checkCommand(commandHex: cmd, level: DiagnosticLevel.ler, ecuId: 'Airbag').allowed, isTrue);
        expect(lock.checkCommand(commandHex: cmd, level: DiagnosticLevel.ler, ecuId: 'Motor').allowed, isFalse);
      });
    }
  });

  group('reset de aprendizados do motor (11FF) - so para a central Motor', () {
    test('aceito no nivel aprender para Motor', () {
      final decision = lock.checkCommand(commandHex: '11FF', level: DiagnosticLevel.aprender, ecuId: 'Motor');
      expect(decision.allowed, isTrue, reason: decision.reason);
    });

    test('recusado para outra central', () {
      final decision = lock.checkCommand(commandHex: '11FF', level: DiagnosticLevel.aprender, ecuId: 'Painel');
      expect(decision.allowed, isFalse);
    });

    test('recusado em outro nivel', () {
      final decision = lock.checkCommand(commandHex: '11FF', level: DiagnosticLevel.gravar, ecuId: 'Motor');
      expect(decision.allowed, isFalse);
    });
  });

  group('servicos sem uso implementado sao sempre recusados (2E, 30, 3B, 27)', () {
    const semUsoHex = ['2E', '30', '3B', '27'];

    for (final sid in semUsoHex) {
      test('recusa servico 0x$sid mesmo com sub-byte arbitrario, em qualquer nivel/central', () {
        for (final level in DiagnosticLevel.values) {
          final decision = lock.checkCommand(commandHex: '${sid}FF00', level: level, ecuId: 'Motor');
          expect(decision.allowed, isFalse, reason: 'nivel ${level.rotulo}: ${decision.reason}');
        }
      });
    }
  });

  group('niveis', () {
    test('todos os 4 niveis estao ligados (a seguranca vem da lista de permitidos)', () {
      for (final level in DiagnosticLevel.values) {
        expect(kDiagnosticLevelEnabled[level], isTrue, reason: level.rotulo);
      }
    });
  });

  group('comando fora da lista de permitidos', () {
    test('recusa comando desconhecido mesmo sem servico bloqueado', () {
      final decision = lock.checkCommand(commandHex: '2299', level: DiagnosticLevel.ler);
      expect(decision.allowed, isFalse);
    });

    test('recusa comando vazio', () {
      final decision = lock.checkCommand(commandHex: '', level: DiagnosticLevel.ler);
      expect(decision.allowed, isFalse);
    });
  });

  group('GRAVAR no Airbag e bloqueado no codigo, mesmo com comando hipotetico valido', () {
    test('qualquer comando no nivel gravar para o Airbag e recusado', () {
      final decision = lock.checkCommand(
        commandHex: '310100',
        level: DiagnosticLevel.gravar,
        ecuId: 'Airbag',
      );
      expect(decision.allowed, isFalse);
      expect(decision.reason, contains('bloqueada no codigo'));
    });
  });

  group('GRAVAR na EPS esta liberado (decisao explicita do projeto)', () {
    test('nao aparece mais na lista de bloqueio permanente', () {
      expect(kEcusWithGravarPermanentlyBlocked, isNot(contains('EPS')));
      expect(kEcusWithGravarPermanentlyBlocked, contains('Airbag'));
    });
  });
}
