abstract class AudioState {}

class AudioInitial extends AudioState {}

class RecordingState extends AudioState {
  final int duration;
  RecordingState(this.duration);
}

class CompressingState extends AudioState {
  final double progress;
  CompressingState(this.progress);
}

class SendingState extends AudioState {
  final double progress;
  SendingState(this.progress);
}

class ReceivingState extends AudioState {
  final int receivedLength;
  ReceivingState(this.receivedLength);
}

class DecompressingState extends AudioState {}

class ReadyToPlayState extends AudioState {
  final String filePath;
  ReadyToPlayState(this.filePath);
}

class AudioError extends AudioState {
  final String message;
  AudioError(this.message);
}