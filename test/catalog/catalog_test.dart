import 'dart:convert';
import 'dart:io';

import 'package:ddl4megane/catalog/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Catalog catalog;

  setUpAll(() {
    final text = File('assets/catalogo/x84_megane2.json').readAsStringSync();
    catalog = Catalog.fromJson(jsonDecode(text) as Map<String, dynamic>);
  });

  test('carrega o veiculo certo', () {
    expect(catalog.veiculo.plataforma, 'X84');
    expect(catalog.veiculo.motor, contains('Hi-Flex'));
  });

  test('tem as 7 centrais do catalogo', () {
    final ids = catalog.centrais.map((c) => c.id).toSet();
    expect(ids, {'Motor', 'EPS', 'Airbag', 'Painel', 'ArCondicionado', 'AbsEsp', 'USM'});
  });

  test('motor usa 7E0/7E8', () {
    final motor = catalog.buscarCentral('Motor')!;
    expect(motor.enderecoEnvio, '7E0');
    expect(motor.enderecoResposta, '7E8');
    expect(motor.sessaoAbertura, '10C0');
  });

  test('todas as centrais tem fonte documentada', () {
    for (final central in catalog.centrais) {
      expect(central.fonte, isNotEmpty);
    }
  });

  test('codigo confirmado tem descricao', () {
    final p0120 = catalog.buscarCodigo('P0120', central: 'Motor')!;
    expect(p0120.confirmado, isTrue);
    expect(p0120.descricao, isNotNull);
  });

  test('codigo nao confirmado (B1102) nao tem descricao inventada', () {
    final b1102 = catalog.buscarCodigo('B1102')!;
    expect(b1102.confirmado, isFalse);
    expect(b1102.descricao, isNull);
  });

  test('codigo desconhecido devolve null (tela mostra "sem descricao")', () {
    expect(catalog.buscarCodigo('P9999'), isNull);
  });
}
