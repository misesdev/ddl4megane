import 'dart:io';

import 'package:ddl4megane/catalog/catalog.dart';
import 'package:ddl4megane/logging/findings_report_writer.dart';
import 'package:ddl4megane/services/diagnostic_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obd_protocol/obd_protocol.dart';

Catalog _catalogDeTeste() {
  return Catalog(
    versao: 1,
    veiculo: const VeiculoInfo(
      modelo: 'Renault Megane II Sedan Dynamique',
      plataforma: 'X84',
      motor: 'K4M 1.6 16V Hi-Flex',
      anoModelo: '2010/2011',
      pais: 'Brasil',
    ),
    centrais: const [
      CentralInfo(
        id: 'Motor',
        nome: 'Motor (injecao eletronica)',
        enderecoEnvio: '7E0',
        enderecoResposta: '7E8',
        enderecoFuncional: '7A',
        sessaoAbertura: '10C0',
        fonte: 'teste',
      ),
    ],
    codigos: const [
      CodigoDtcInfo(
        codigo: 'P0120',
        central: 'Motor',
        descricao: 'Potenciometro da borboleta',
        fonte: 'Manual Renault S3000',
        confirmado: true,
      ),
    ],
  );
}

void main() {
  test('gera um .txt com secao por central e os codigos encontrados', () async {
    final catalog = _catalogDeTeste();
    final motor = catalog.buscarCentral('Motor')!;
    final finding = DtcFinding(
      entry: DtcEntry(DtcCode.fromRawHex('0120'), 0x6E),
      catalogo: catalog.buscarCodigo('P0120'),
    );
    final resultado = DtcReadResult(central: motor, findings: [finding], rawResponse: '570101206E');

    final installDir = Directory.systemTemp.createTempSync('ddl4megane_findingstest_');
    final file = await const FindingsReportWriter().save(
      catalog: catalog,
      resultadosPorCentral: {'Motor': resultado},
      installDirectoryOverride: installDir,
    );

    final conteudo = await file.readAsString();
    expect(conteudo, contains('Motor (injecao eletronica)'));
    expect(conteudo, contains('P0120'));
    expect(conteudo, contains('Potenciometro da borboleta'));
    expect(conteudo, contains('Manual Renault S3000'));
    expect(file.path, endsWith('.txt'));
  });

  test('central sem resposta aparece com a mensagem de erro, nao uma lista vazia silenciosa', () async {
    final catalog = _catalogDeTeste();
    final motor = catalog.buscarCentral('Motor')!;
    final erro = DtcReadResult(central: motor, findings: const [], rawResponse: '', erro: 'Sem dados (NO DATA).');

    final installDir = Directory.systemTemp.createTempSync('ddl4megane_findingstest_');
    final file = await const FindingsReportWriter().save(
      catalog: catalog,
      resultadosPorCentral: {'Motor': erro},
      installDirectoryOverride: installDir,
    );

    final conteudo = await file.readAsString();
    expect(conteudo, contains('Nao foi possivel ler esta central'));
    expect(conteudo, contains('Sem dados (NO DATA).'));
  });

  test('sem nenhuma central lida, avisa isso no texto em vez de ficar em branco', () async {
    final catalog = _catalogDeTeste();
    final installDir = Directory.systemTemp.createTempSync('ddl4megane_findingstest_');
    final file = await const FindingsReportWriter().save(
      catalog: catalog,
      resultadosPorCentral: const {},
      installDirectoryOverride: installDir,
    );

    final conteudo = await file.readAsString();
    expect(conteudo, contains('Nenhuma central foi lida'));
  });
}
