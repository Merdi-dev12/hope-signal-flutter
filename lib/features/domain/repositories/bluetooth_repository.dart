import 'package:flutter_blue_plus/flutter_blue_plus.dart';

abstract class BluetoothRepository {
  Stream<List<ScanResult>> scanDevices();
  Future<void> connectToDevice(BluetoothDevice device);
  Future<void> sendChunk(List<int> bytes);
  Stream<List<int>> receiveChunk();
  Future<void> disconnect();
}