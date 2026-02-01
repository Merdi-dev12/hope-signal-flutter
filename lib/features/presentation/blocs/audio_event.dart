import 'package:flutter_blue_plus/flutter_blue_plus.dart';

abstract class AudioEvent {}

class StartRecordingEvent extends AudioEvent {
  final BluetoothDevice? connectedDevice;
  StartRecordingEvent({this.connectedDevice});
}

class UpdateRecordingProgressEvent extends AudioEvent {
  final int duration;
  UpdateRecordingProgressEvent(this.duration);
}

class StopRecordingEvent extends AudioEvent {
  final BluetoothDevice? connectedDevice;
  StopRecordingEvent(this.connectedDevice);
}

class SendAudioToESP32Event extends AudioEvent {
  final List<int> audioBytes;
  final BluetoothDevice connectedDevice;
  SendAudioToESP32Event(this.audioBytes, this.connectedDevice);
}

class ListenToESP32AudioEvent extends AudioEvent {
  final BluetoothDevice connectedDevice;
  ListenToESP32AudioEvent(this.connectedDevice);
}

class UpdateReceivingProgressEvent extends AudioEvent {
  final int receivedLength;
  UpdateReceivingProgressEvent(this.receivedLength);
}

class ProcessReceivedAudioEvent extends AudioEvent {}

class ResetAudioEvent extends AudioEvent {}