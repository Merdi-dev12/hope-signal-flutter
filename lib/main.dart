import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'features/presentation/blocs/bluetooth_bloc.dart';
import 'features/presentation/blocs/audio_bloc.dart'; 
import 'features/presentation/pages/bluetooth_page.dart';
import 'features/presentation/pages/home_page.dart';

final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HopeSignalApp());
}

class HopeSignalApp extends StatelessWidget {
  const HopeSignalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => BluetoothBloc()),
        BlocProvider(create: (context) => AudioBloc()),
      ],
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: themeNotifier,
        builder: (_, currentMode, __) {
          return MaterialApp(
            title: 'Hope Signal',
            debugShowCheckedModeBanner: false,
            themeMode: currentMode,
            theme: ThemeData(
              brightness: Brightness.light,
              useMaterial3: true,
              scaffoldBackgroundColor: const Color(0xFFF5F5F7),
              primaryColor: const Color(0xFF007AFF),
            ),
            darkTheme: ThemeData(
              brightness: Brightness.dark,
              useMaterial3: true,
              scaffoldBackgroundColor: Colors.black,
              primaryColor: const Color(0xFF007AFF),
            ),
            initialRoute: '/bluetooth',
            routes: {
              '/bluetooth': (context) => const BluetoothPage(),
              '/home': (context) => const HomePage(),
            },
          );
        },
      ),
    );
  }
}