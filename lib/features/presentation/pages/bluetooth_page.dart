import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import '../blocs/bluetooth_bloc.dart';
import '../blocs/bluetooth_state.dart';
import '../blocs/bluetooth_event.dart';

class BluetoothPage extends StatefulWidget {
  const BluetoothPage({super.key});

  @override
  State<BluetoothPage> createState() => _BluetoothPageState();
}

class _BluetoothPageState extends State<BluetoothPage> {
  bool _isDarkMode = false;

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = const Color(0xFF007AFF);
    final Color backgroundColor = _isDarkMode ? const Color(0xFF000000) : const Color(0xFFF2F2F7);
    final Color cardColor = _isDarkMode ? const Color(0xFF1C1C1E) : Colors.white;
    final Color textColor = _isDarkMode ? Colors.white : Colors.black;
    final Color secondaryTextColor = _isDarkMode ? Colors.white60 : Colors.black54;

    return Theme(
      data: _isDarkMode ? ThemeData.dark() : ThemeData.light(),
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: _isDarkMode ? const Color(0xFF1C1C1E) : Colors.white,
          elevation: 0,
          centerTitle: false,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new, size: 20, color: primaryColor),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            "Bluetooth",
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w800,
              fontSize: 24,
              letterSpacing: -0.5,
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: IconButton(
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (Widget child, Animation<double> animation) {
                    return RotationTransition(turns: animation, child: child);
                  },
                  child: Icon(
                    _isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                    key: ValueKey<bool>(_isDarkMode),
                    color: _isDarkMode ? Colors.amber : Colors.indigo,
                  ),
                ),
                onPressed: () => setState(() => _isDarkMode = !_isDarkMode),
              ),
            ),
          ],
        ),
        body: BlocConsumer<BluetoothBloc, BluetoothBlocState>(
          listener: (context, state) {
            if (state is ConnectedState) {
              Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
            }
          },
          builder: (context, state) {
            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                    child: _buildStatusCard(context, _isDarkMode, primaryColor, cardColor, textColor, secondaryTextColor),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "APPAREILS DISPONIBLES",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: secondaryTextColor,
                            letterSpacing: 1.2,
                          ),
                        ),
                        if (state is ScanningState)
                          const SizedBox(
                            width: 16, height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF007AFF)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                _buildDeviceList(context, state, _isDarkMode, cardColor, textColor, secondaryTextColor, primaryColor),
                const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
              ],
            );
          },
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: Container(
          height: 56,
          margin: const EdgeInsets.symmetric(horizontal: 20),
          child: ElevatedButton(
            onPressed: () => context.read<BluetoothBloc>().add(StartScanEvent()),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.radar_rounded),
                SizedBox(width: 12),
                Text("Lancer la recherche", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- LOGIQUE DE RÉCUPÉRATION DU NOM AMÉLIORÉE ---
  Widget _buildDeviceList(BuildContext context, BluetoothBlocState state, bool isDark, Color cardColor, Color textColor, Color secondaryText, Color primary) {
    List<ScanResult> results = [];
    if (state is ScanningState) results = state.results;

    if (results.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.bluetooth_searching_rounded, size: 64, color: secondaryText.withOpacity(0.3)),
              const SizedBox(height: 16),
              Text(
                state is ScanningState ? "Recherche d'appareils..." : "Aucun appareil détecté",
                style: TextStyle(color: secondaryText, fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final result = results[index];
            final device = result.device;
            
            // Correction ici : On check le nom de plateforme OU le nom publicitaire (advertisementData)
            String name = device.platformName.isNotEmpty 
                ? device.platformName 
                : (result.advertisementData.advName.isNotEmpty 
                    ? result.advertisementData.advName 
                    : "Appareil ${device.remoteId.str.substring(device.remoteId.str.length - 5)}");

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: primary.withOpacity(0.05)),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white10 : Colors.black.withOpacity(0.03),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_getDeviceIcon(name), color: primary),
                ),
                title: Text(name, style: TextStyle(fontWeight: FontWeight.bold, color: textColor, fontSize: 16)),
                subtitle: Row(
                  children: [
                    Text(device.remoteId.str, style: TextStyle(fontSize: 10, color: secondaryText, fontFamily: 'monospace')),
                    const SizedBox(width: 8),
                    _buildSignalIndicator(result.rssi, primary),
                  ],
                ),
                trailing: Icon(Icons.chevron_right_rounded, color: secondaryText),
                onTap: () => context.read<BluetoothBloc>().add(ConnectToDeviceEvent(device)),
              ),
            );
          },
          childCount: results.length,
        ),
      ),
    );
  }

  // Les widgets utilitaires restent identiques pour préserver ton design
  Widget _buildStatusCard(BuildContext context, bool isDark, Color primary, Color cardColor, Color textColor, Color secondaryText) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 52, height: 52,
                    decoration: BoxDecoration(color: primary.withOpacity(0.1), shape: BoxShape.circle),
                    child: Icon(Icons.bluetooth_audio_rounded, color: primary, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Statut Bluetooth", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
                        Text("Prêt pour la connexion universelle", style: TextStyle(fontSize: 14, color: secondaryText)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              color: primary.withOpacity(0.05),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Activer le Bluetooth", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: textColor)),
                  StreamBuilder<BluetoothAdapterState>(
                    stream: FlutterBluePlus.adapterState,
                    builder: (context, snapshot) {
                      final bool isOn = snapshot.data == BluetoothAdapterState.on;
                      return Switch.adaptive(
                        value: isOn,
                        activeColor: primary,
                        onChanged: (val) => context.read<BluetoothBloc>().add(ToggleBluetoothEvent(val)),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getDeviceIcon(String name) {
    name = name.toLowerCase();
    if (name.contains("esp32")) return Icons.memory_rounded;
    if (name.contains("phone") || name.contains("iphone")) return Icons.smartphone_rounded;
    if (name.contains("audio") || name.contains("headset") || name.contains("buds")) return Icons.headset_rounded;
    return Icons.bluetooth_rounded;
  }

  Widget _buildSignalIndicator(int rssi, Color primary) {
    int bars = (rssi > -60) ? 3 : (rssi > -80 ? 2 : 1);
    return Row(
      children: List.generate(3, (i) => Container(
        width: 3, height: 6 + (i * 3.0),
        margin: const EdgeInsets.only(right: 2),
        decoration: BoxDecoration(color: i < bars ? primary : primary.withOpacity(0.2), borderRadius: BorderRadius.circular(1)),
      )),
    );
  }
}