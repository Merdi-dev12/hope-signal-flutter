import 'package:equatable/equatable.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

abstract class BluetoothEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class StartScanEvent extends BluetoothEvent {}

class UpdateScanResults extends BluetoothEvent {
  final List<ScanResult> results;
  UpdateScanResults(this.results);

  @override
  List<Object?> get props => [results];
}

class ConnectToDeviceEvent extends BluetoothEvent {
  final BluetoothDevice device;
  ConnectToDeviceEvent(this.device);

  @override
  List<Object?> get props => [device];
}

class ToggleBluetoothEvent extends BluetoothEvent {
  final bool enable;
  ToggleBluetoothEvent(this.enable);
  @override
  List<Object?> get props => [enable];
}