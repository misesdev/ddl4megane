/// Utilitarios de conversao hexadecimal usados na comunicacao com o
/// ELM327 (que fala em texto ASCII hexadecimal, sem espacos).
List<int> hexToBytes(String hex) {
  final clean = hex.replaceAll(RegExp(r'\s+'), '');
  if (clean.length.isOdd) {
    throw FormatException('Hexadecimal com numero impar de digitos: $hex');
  }
  final bytes = <int>[];
  for (var i = 0; i < clean.length; i += 2) {
    bytes.add(int.parse(clean.substring(i, i + 2), radix: 16));
  }
  return bytes;
}

String bytesToHex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join().toUpperCase();
