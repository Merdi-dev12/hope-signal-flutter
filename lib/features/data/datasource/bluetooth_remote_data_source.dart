import 'dart:async';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class BluetoothRemoteDataSource {
  static const int chunkSize = 240; 

  // UUIDs à confirmer avec l'équipe ESP32
  static const String serviceUuid = "4FAFC201-1FB5-459E-8FCC-C5C9C331914B";
  static const String charUuid = "BEB5483E-36E1-4688-B7F5-EA07361B26A8";

  Future<void> sendAudioChunks(BluetoothDevice device, List<int> audioBytes, Function(double) onProgress) async {
    // 1. Découverte des services
    List<BluetoothService> services = await device.discoverServices();
    BluetoothCharacteristic? targetChar;

    for (var service in services) {
      for (var char in service.characteristics) {
        // On cherche la caractéristique qui correspond à l'UUID ou qui autorise l'écriture
        if (char.properties.write || char.properties.writeWithoutResponse) {
          targetChar = char;
        }
      }
    }

    if (targetChar == null) throw Exception("Aucune caractéristique d'écriture trouvée");

    int totalBytes = audioBytes.length;
    int numChunks = (totalBytes / chunkSize).ceil();

    for (int i = 0; i < numChunks; i++) {
      int start = i * chunkSize;
      int end = (start + chunkSize > totalBytes) ? totalBytes : start + chunkSize;
      
      List<int> chunk = audioBytes.sublist(start, end);

      // Header : [ID_MSG, INDEX, TOTAL]
      List<int> header = [1, i, numChunks];
      List<int> packet = header + chunk;

      // Correction ici : suppression du caractère illégal
      await targetChar.write(packet, withoutResponse: false);

      // Mise à jour de la barre de progression (UI)
      onProgress((i + 1) / numChunks);
      
      // Pause pour la stabilité de la transmission radio (ESP32)
      await Future.delayed(const Duration(milliseconds: 25));
    }
  }
}