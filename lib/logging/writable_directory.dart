import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Pasta onde o executavel esta rodando (pasta de instalacao).
Directory installDirectory() => Directory(p.dirname(Platform.resolvedExecutable));

/// Resolve uma subpasta gravavel para guardar arquivos do app (logs,
/// relatorios): tenta primeiro dentro da pasta de instalacao, e so cai
/// para a pasta "Documentos" do usuario (via `path_provider`) se a
/// primeira falhar de verdade (ex: instalado em "Program Files", sem
/// permissao de escrita).
///
/// Nao usamos "Documentos" como primeira opcao porque, em muitas contas
/// Windows, essa pasta fica redirecionada para o OneDrive - o que faz
/// qualquer arquivo gravado ali ser sincronizado para a nuvem sem o
/// usuario ter pedido isso.
///
/// [installDirectoryOverride] existe so para teste (evita gravar de
/// verdade na pasta onde o executavel de teste esta rodando).
Future<Directory> resolveWritableDirectory(String subfolder, {Directory? installDirectoryOverride}) async {
  final base = installDirectoryOverride ?? installDirectory();
  final preferido = Directory(p.join(base.path, subfolder));

  try {
    if (!await preferido.exists()) {
      await preferido.create(recursive: true);
    }
    final probe = File(p.join(preferido.path, '.write_test'));
    await probe.writeAsString('');
    await probe.delete();
    return preferido;
  } catch (_) {
    final docsDir = await getApplicationDocumentsDirectory();
    final fallback = Directory(p.join(docsDir.path, subfolder));
    if (!await fallback.exists()) {
      await fallback.create(recursive: true);
    }
    return fallback;
  }
}
