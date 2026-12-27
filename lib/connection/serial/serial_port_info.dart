import 'package:flutter_libserialport/flutter_libserialport.dart';

/// Informacao de uma porta serial disponivel no sistema, para mostrar na
/// tela de conexao. Cobre tanto porta COM "de verdade" quanto Bluetooth
/// classico pareado (que no Windows tambem aparece como porta COM).
class SerialPortInfo {
  const SerialPortInfo({required this.name, required this.description, required this.isBluetooth});

  final String name;
  final String? description;
  final bool isBluetooth;

  String get rotulo => description == null || description!.isEmpty ? name : '$name - $description';
}

/// Lista as portas seriais disponiveis no momento. Chame de novo sempre
/// que a tela de conexao reabrir, pois o Bluetooth pode ter sido pareado
/// depois do aplicativo ja aberto.
List<SerialPortInfo> listAvailableSerialPorts() {
  final infos = <SerialPortInfo>[];
  for (final name in SerialPort.availablePorts) {
    final port = SerialPort(name);
    try {
      infos.add(SerialPortInfo(
        name: name,
        description: port.description,
        isBluetooth: port.transport == SerialPortTransport.bluetooth,
      ));
    } finally {
      port.dispose();
    }
  }
  return infos;
}
