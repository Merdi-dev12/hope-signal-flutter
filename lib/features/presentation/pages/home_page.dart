import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:audioplayers/audioplayers.dart' as ap;
import '../blocs/bluetooth_bloc.dart';
import '../blocs/bluetooth_state.dart';
import '../blocs/audio_bloc.dart';
import '../blocs/audio_event.dart';
import '../blocs/audio_state.dart';
import '../../../main.dart'; 

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ap.AudioPlayer _audioPlayer = ap.AudioPlayer();
  final int _maxDuration = 10;

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool currentThemeDark = Theme.of(context).brightness == Brightness.dark;
    final Color primaryColor = const Color(0xFF007AFF);
    final Color backgroundColor = currentThemeDark ? const Color(0xFF000000) : const Color(0xFFF2F2F7);
    final Color cardColor = currentThemeDark ? const Color(0xFF1C1C1E) : Colors.white;
    final Color textColor = currentThemeDark ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: currentThemeDark ? const Color(0xFF1C1C1E) : Colors.white,
        centerTitle: false,
        title: Text(
          "HopeSignal",
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.w900,
            fontSize: 26,
            letterSpacing: -1,
          ),
        ),
        actions: [
          // Bouton de basculement de thème
          IconButton(
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Icon(
                currentThemeDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                key: ValueKey<bool>(currentThemeDark),
                color: currentThemeDark ? Colors.amber : Colors.indigo,
              ),
            ),
            onPressed: () {
              themeNotifier.value = currentThemeDark ? ThemeMode.light : ThemeMode.dark;
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.bluetooth_searching_rounded, color: Color(0xFF007AFF), size: 20),
              ),
              onPressed: () => Navigator.pushNamed(context, '/bluetooth'),
            ),
          ),
        ],
      ),
      body: BlocConsumer<AudioBloc, AudioState>(
        listener: (context, audioState) {
          if (audioState is AudioError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(audioState.message), 
                backgroundColor: Colors.redAccent,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            );
          }
        },
        builder: (context, audioState) {
          return BlocBuilder<BluetoothBloc, BluetoothBlocState>(
            builder: (context, btState) {
              bool isConnected = btState is ConnectedState;
              BluetoothDevice? device = isConnected ? btState.device : null;
              
              return Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      currentThemeDark ? const Color(0xFF1C1C1E).withOpacity(0.5) : Colors.white.withOpacity(0.5),
                      backgroundColor,
                    ],
                  ),
                ),
                child: Column(
                  children: [
                    _buildConnectionBar(btState, currentThemeDark, primaryColor, cardColor, textColor),
                    const Spacer(flex: 2),
                    _buildTimerDisplay(audioState, primaryColor, textColor),
                    const Spacer(flex: 1),
                    
                    if (audioState is ReadyToPlayState)
                      _buildPlayButton(audioState.filePath, primaryColor)
                    else
                      _buildPTTButton(isConnected, device, audioState, primaryColor, currentThemeDark),
                    
                    const Spacer(flex: 2),
                    _buildProcessInfo(audioState, currentThemeDark, cardColor, textColor, primaryColor),
                    const SizedBox(height: 50),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildConnectionBar(BluetoothBlocState state, bool isDark, Color primary, Color cardColor, Color textColor) {
    String deviceName = "Aucun appareil connecté";
    bool isConnected = false;

    if (state is ConnectedState) {
      isConnected = true;
      deviceName = state.device.platformName.isNotEmpty 
          ? state.device.platformName 
          : "ESP32 (Connecté)";
    }

    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/bluetooth'),
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 15, 20, 10),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.4 : 0.06),
              blurRadius: 20,
              offset: const Offset(0, 8),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isConnected ? primary.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isConnected ? Icons.bluetooth_connected_rounded : Icons.bluetooth_disabled_rounded,
                color: isConnected ? primary : Colors.grey,
                size: 22,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    deviceName,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: textColor),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isConnected ? "Appuyez pour changer" : "Appuyez pour connecter",
                    style: TextStyle(fontSize: 12, color: isConnected ? primary : Colors.grey, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            if (isConnected)
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(seconds: 2),
                curve: Curves.easeInOut,
                builder: (context, value, child) {
                  return Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.green.withOpacity(0.5 * (1 - value)),
                          spreadRadius: 4 * value,
                          blurRadius: 2,
                        )
                      ],
                    ),
                  );
                },
                onEnd: () => setState(() {}), // Pour faire boucler l'animation
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimerDisplay(AudioState state, Color primary, Color textColor) {
    int seconds = 0;
    if (state is RecordingState) seconds = state.duration;
    return Column(
      children: [
        Text(
          "00:${seconds.toString().padLeft(2, '0')}",
          style: TextStyle(
            fontSize: 80, 
            fontWeight: FontWeight.w200, 
            fontFamily: 'monospace',
            color: textColor,
            letterSpacing: -2,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.grey.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            "LIMITE : $_maxDuration SECONDES", 
            style: const TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1),
          ),
        ),
      ],
    );
  }

  Widget _buildPTTButton(bool isConnected, BluetoothDevice? device, AudioState state, Color primary, bool isDark) {
    bool isRecording = state is RecordingState;
    bool isReceiving = state is ReceivingState;

    return GestureDetector(
      onLongPressStart: (_) {
        if (isConnected && !isReceiving) {
          context.read<AudioBloc>().add(StartRecordingEvent(connectedDevice: device));
        }
      },
      onLongPressEnd: (_) {
        if (isConnected) {
          context.read<AudioBloc>().add(StopRecordingEvent(device));
        }
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Ondes de choc animées lors de l'enregistrement
          if (isRecording)
            ...List.generate(3, (index) => _buildRippleEffect(index, Colors.red)),
          
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            height: isRecording ? 200 : 180, 
            width: isRecording ? 200 : 180,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isConnected 
                  ? (isRecording ? [Colors.red, Colors.redAccent] : [primary, primary.withBlue(255)]) 
                  : [Colors.grey.shade400, Colors.grey.shade500],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: (isConnected ? (isRecording ? Colors.red : primary) : Colors.grey).withOpacity(0.4),
                  blurRadius: isRecording ? 40 : 25,
                  spreadRadius: isRecording ? 10 : 2,
                  offset: const Offset(0, 10),
                )
              ],
            ),
            child: Icon(
              isRecording ? Icons.mic_rounded : (isReceiving ? Icons.downloading_rounded : Icons.mic_none_rounded),
              size: 85, color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRippleEffect(int index, Color color) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 1000 + (index * 500)),
      builder: (context, value, child) {
        return Container(
          height: 180 + (120 * value),
          width: 180 + (120 * value),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color.withOpacity(1 - value), width: 2),
          ),
        );
      },
      onEnd: () => setState(() {}),
    );
  }

  Widget _buildPlayButton(String path, Color primary) {
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.green.withOpacity(0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              )
            ],
          ),
          child: ElevatedButton.icon(
            onPressed: () => _audioPlayer.play(ap.DeviceFileSource(path)),
            icon: const Icon(Icons.play_arrow_rounded, size: 32),
            label: const Text("LIRE LE MESSAGE", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 35, vertical: 22),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))
            ),
          ),
        ),
        const SizedBox(height: 15),
        TextButton.icon(
          onPressed: () => context.read<AudioBloc>().add(ResetAudioEvent()),
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text("Effacer et revenir au micro"),
          style: TextButton.styleFrom(foregroundColor: Colors.grey, visualDensity: VisualDensity.compact),
        )
      ],
    );
  }

  Widget _buildProcessInfo(AudioState state, bool isDark, Color cardColor, Color textColor, Color primary) {
    String status = "Prêt à communiquer";
    double progress = 0.0;
    bool showRec = false;
    Color progressColor = primary;

    if (state is RecordingState) {
      status = "Enregistrement en cours...";
      progress = state.duration / _maxDuration;
      showRec = true;
      progressColor = Colors.red;
    } else if (state is SendingState) {
      status = "Envoi vers l'ESP32...";
      progress = state.progress;
      progressColor = Colors.orange;
    } else if (state is ReceivingState) {
      status = "Réception d'un message...";
      progress = 1.0;
      progressColor = Colors.green;
    } else if (state is DecompressingState) {
      status = "Traitement audio...";
      progress = 1.0;
      progressColor = Colors.blue;
    }

    return Container(
      padding: const EdgeInsets.all(24),
      margin: const EdgeInsets.symmetric(horizontal: 25),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.4 : 0.04),
            blurRadius: 25,
            offset: const Offset(0, 12),
          )
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(status, style: TextStyle(fontWeight: FontWeight.w800, color: textColor, fontSize: 15)),
              if (showRec) 
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                  child: Text("REC", style: TextStyle(color: Colors.red, fontWeight: FontWeight.w900, fontSize: 10)),
                ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
              minHeight: 10,
            ),
          ),
        ],
      ),
    );
  }
}
