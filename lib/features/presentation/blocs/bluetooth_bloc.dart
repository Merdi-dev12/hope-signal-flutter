import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'bluetooth_event.dart';
import 'bluetooth_state.dart';

class BluetoothBloc extends Bloc<BluetoothEvent, BluetoothBlocState> {
  StreamSubscription? _scanSubscription;
  StreamSubscription? _adapterStateSubscription;
  StreamSubscription? _deviceStateSubscription; // Pour surveiller la perte de connexion

  BluetoothBloc() : super(BluetoothInitial()) {
    
    // Surveillance de l'état de l'adaptateur (Bluetooth ON/OFF sur le téléphone)
    _adapterStateSubscription = FlutterBluePlus.adapterState.listen((state) {
      if (state == BluetoothAdapterState.off) {
        _stopAll();
        add(ToggleBluetoothEvent(false)); 
      }
    });

    on<ToggleBluetoothEvent>((event, emit) async {
      try {
        if (event.enable) {
          // Sur Android, turnOn() fonctionne, sur iOS cela ne fait rien (système fermé)
          await FlutterBluePlus.turnOn();
          await Future.delayed(const Duration(milliseconds: 500));
        } else {
          _stopAll();
          emit(BluetoothInitial());
        }
      } catch (e) {
        emit(BluetoothBlocError("Erreur matériel Bluetooth"));
      }
    });

    on<StartScanEvent>((event, emit) async {
      final adapterState = await FlutterBluePlus.adapterState.first;
      if (adapterState != BluetoothAdapterState.on) {
        emit(BluetoothBlocError("Veuillez activer le Bluetooth"));
        return;
      }

      emit(ScanningState(const []));
      
      try {
        await _scanSubscription?.cancel();
        // On arrête tout scan précédent par sécurité
        await FlutterBluePlus.stopScan();

        _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
          add(UpdateScanResults(results));
        });

        await FlutterBluePlus.startScan(
          timeout: const Duration(seconds: 15),
          androidUsesFineLocation: true, 
        );
      } catch (e) {
        emit(BluetoothBlocError("Échec du démarrage du scan"));
      }
    });

    on<UpdateScanResults>((event, emit) {
      // Filtrer les résultats pour éviter les doublons ou appareils vides si nécessaire
      emit(ScanningState(event.results));
    });

    on<ConnectToDeviceEvent>((event, emit) async {
      emit(ConnectingState());
      try {
        await FlutterBluePlus.stopScan();
        
        // Connexion
        await event.device.connect(
          timeout: const Duration(seconds: 10),
          autoConnect: false, // Plus rapide pour la première connexion
        );

        // --- IMPORTANT POUR L'AUDIO : Négociation du MTU ---
        // On demande un MTU plus grand pour envoyer les données compressées plus vite
        try {
          await event.device.requestMtu(512); 
        } catch (_) {
          // Certains appareils n'autorisent pas le changement, on ignore l'erreur
        }

        // Surveiller si l'appareil se déconnecte tout seul
        _deviceStateSubscription?.cancel();
        _deviceStateSubscription = event.device.connectionState.listen((connectionState) {
          if (connectionState == BluetoothConnectionState.disconnected) {
            add(ToggleBluetoothEvent(false)); // On remet l'état initial
          }
        });
        
        emit(ConnectedState(event.device));
      } catch (e) {
        String name = event.device.platformName.isNotEmpty ? event.device.platformName : "l'appareil";
        emit(BluetoothBlocError("Impossible de se connecter à $name"));
      }
    });
  }

  void _stopAll() {
    _scanSubscription?.cancel();
    _deviceStateSubscription?.cancel();
    FlutterBluePlus.stopScan();
  }

  @override
  Future<void> close() {
    _stopAll();
    _adapterStateSubscription?.cancel();
    return super.close();
  }
}