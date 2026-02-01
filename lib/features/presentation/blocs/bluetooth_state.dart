import 'package:equatable/equatable.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

abstract class BluetoothBlocState extends Equatable {
  @override
  List<Object?> get props => [];
}

class BluetoothInitial extends BluetoothBlocState {}

class ScanningState extends BluetoothBlocState {
  final List<ScanResult> results;
  ScanningState(this.results);

  @override
  List<Object?> get props => [results];
}

class ConnectingState extends BluetoothBlocState {}

class ConnectedState extends BluetoothBlocState {
  final BluetoothDevice device;
  ConnectedState(this.device);

  @override
  List<Object?> get props => [device];
}

class BluetoothBlocError extends BluetoothBlocState { 
  final String message;
  BluetoothBlocError(this.message);

  @override
  List<Object?> get props => [message];
}