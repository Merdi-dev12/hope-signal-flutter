import 'dart:io';

abstract class AudioRepository {
  /// Démarre l'enregistrement
  Future<void> startRecording();

  /// Arrête l'enregistrement et retourne les bytes compressés (Opus/AMR)
  Future<List<int>?> stopRecordingAndGetEncodedBytes();

  /// Joue un son reçu à partir de bytes
  Future<void> playReceivedAudio(List<int> audioBytes);
}