import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'catalog.dart';

const String _assetPath = 'assets/catalogo/x84_megane2.json';
const String _overrideFileName = 'x84_megane2.json';

/// Carrega o catalogo fixo do Megane II X84.
///
/// Na primeira execucao, copia o catalogo padrao (empacotado no app) para
/// uma pasta de dados do usuario, gravavel. Nas execucoes seguintes le
/// sempre dessa copia - assim o catalogo pode ser editado (centrais,
/// codigos, fontes) sem recompilar o aplicativo. Se o arquivo editavel
/// estiver corrompido, cai de volta para o padrao empacotado em vez de
/// travar o aplicativo.
class CatalogService {
  const CatalogService();

  Future<File> _overrideFile() async {
    final dir = await getApplicationSupportDirectory();
    final catalogDir = Directory(p.join(dir.path, 'catalogo'));
    if (!await catalogDir.exists()) {
      await catalogDir.create(recursive: true);
    }
    return File(p.join(catalogDir.path, _overrideFileName));
  }

  Future<String> _defaultAssetText() => rootBundle.loadString(_assetPath);

  Future<Catalog> load() async {
    final overrideFile = await _overrideFile();

    if (!await overrideFile.exists()) {
      final defaultText = await _defaultAssetText();
      await overrideFile.writeAsString(defaultText);
      return Catalog.fromJson(jsonDecode(defaultText) as Map<String, dynamic>);
    }

    try {
      final text = await overrideFile.readAsString();
      return Catalog.fromJson(jsonDecode(text) as Map<String, dynamic>);
    } catch (_) {
      final defaultText = await _defaultAssetText();
      return Catalog.fromJson(jsonDecode(defaultText) as Map<String, dynamic>);
    }
  }

  /// Caminho do arquivo editavel, para mostrar ao usuario onde mexer.
  Future<String> overrideFilePath() async => (await _overrideFile()).path;
}
