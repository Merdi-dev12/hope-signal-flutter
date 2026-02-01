import 'dart:async';
import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart' as ap; 
import 'package:path_provider/path_provider.dart';
import 'audio_event.dart';
import 'audio_state.dart';
import '../../../core/constants/bluetooth_constants.dart';

class AudioBloc extends Bloc<AudioEvent, AudioState> {
  final AudioRecorder _recorder = AudioRecorder();
  final ap.AudioPlayer _audioPlayer = ap.AudioPlayer();
  Timer? _recordingTimer;
  int _currentDuration = 0;
  final List<int> _receivedBytes = [];
  StreamSubscription? _notifySubscription;

  AudioBloc() : super(AudioInitial()) {
    
    on<StartRecordingEvent>((event, emit) async {
      try {
        if (await _recorder.hasPermission()) {
          final directory = await getTemporaryDirectory();
          final path = '${directory.path}/audio_input.m4a';
          
          await _recorder.start(
            const RecordConfig(
              encoder: AudioEncoder.aacLc, 
              bitRate: 16000,
              sampleRate: 16000,
            ), 
            path: path
          );
          
          _currentDuration = 0;
          emit(RecordingState(0));

          _recordingTimer?.cancel();
          _recordingTimer = Timer.periodic(const Duration(seconds: 1), (t) {
            _currentDuration++;
            if (_currentDuration <= 10) {
              add(UpdateRecordingProgressEvent(_currentDuration));
            } else {
              add(StopRecordingEvent(event.connectedDevice));
            }
          });
        }
      } catch (e) {
        emit(AudioError("Erreur micro : $e"));
      }
    });

    on<UpdateRecordingProgressEvent>((event, emit) {
      emit(RecordingState(event.duration));
    });

    on<StopRecordingEvent>((event, emit) async {
      _recordingTimer?.cancel();
      try {
        final path = await _recorder.stop();
        if (path != null && event.connectedDevice != null) {
          final bytes = await File(path).readAsBytes();
          add(SendAudioToESP32Event(bytes, event.connectedDevice!));
        }
      } catch (e) {
        emit(AudioError("Erreur sauvegarde"));
      }
    });

    on<SendAudioToESP32Event>((event, emit) async {
      emit(SendingState(0.0));
      try {
        List<BluetoothService> services = await event.connectedDevice.discoverServices();
        
        var audioService = services.firstWhere(
          (s) => s.uuid.toString().toLowerCase() == BluetoothConstants.serviceUuid.toLowerCase()
        );
        var writeChar = audioService.characteristics.firstWhere(
          (c) => c.uuid.toString().toLowerCase() == BluetoothConstants.audioWriteUuid.toLowerCase()
        );

        final data = event.audioBytes;
        final int totalSize = data.length;
        final int chunkSize = BluetoothConstants.chunkSize;

        for (int i = 0; i < totalSize; i += chunkSize) {
          int end = (i + chunkSize < totalSize) ? i + chunkSize : totalSize;
          
          await writeChar.write(data.sublist(i, end), withoutResponse: true);
          
          emit(SendingState(i / totalSize));
        }
        
        emit(SendingState(1.0));
        add(ListenToESP32AudioEvent(event.connectedDevice));
      } catch (e) {
        emit(AudioError("Échec envoi : $e"));
      }
    });

    on<ListenToESP32AudioEvent>((event, emit) async {
      try {
        List<BluetoothService> services = await event.connectedDevice.discoverServices();
        var audioService = services.firstWhere(
          (s) => s.uuid.toString().toLowerCase() == BluetoothConstants.serviceUuid.toLowerCase()
        );
        var notifyChar = audioService.characteristics.firstWhere(
          (c) => c.uuid.toString().toLowerCase() == BluetoothConstants.audioNotifyUuid.toLowerCase()
        );

        await notifyChar.setNotifyValue(true);
        _receivedBytes.clear();
        
        _notifySubscription?.cancel();
        _notifySubscription = notifyChar.onValueReceived.listen((value) {
          if (value.isNotEmpty) {
            if (value.length >= 2 && value[0] == 0xFF && value[1] == 0xFF) {
              add(ProcessReceivedAudioEvent());
            } else {
              _receivedBytes.addAll(value);
              add(UpdateReceivingProgressEvent(_receivedBytes.length));
            }
          }
        });
        emit(ReceivingState(0));
      } catch (e) { 
        emit(AudioError("Erreur réception : $e")); 
      }
    });

    on<UpdateReceivingProgressEvent>((event, emit) {
      emit(ReceivingState(event.receivedLength));
    });

    on<ProcessReceivedAudioEvent>((event, emit) async {
      emit(DecompressingState());
      try {
        final directory = await getTemporaryDirectory();
        final file = File('${directory.path}/received_audio.m4a');
        await file.writeAsBytes(_receivedBytes);
        emit(ReadyToPlayState(file.path));
      } catch (e) {
        emit(AudioError("Erreur traitement audio"));
      }
    });

    on<ResetAudioEvent>((event, emit) {
      _receivedBytes.clear();
      emit(AudioInitial());
    });
  }

  @override
  Future<void> close() {
    _notifySubscription?.cancel();
    _recordingTimer?.cancel();
    _audioPlayer.dispose();
    _recorder.dispose();
    return super.close();
  }
}