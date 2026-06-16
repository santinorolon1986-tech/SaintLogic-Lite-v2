import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/auth_service.dart';
import 'services/logistics_service.dart';
import 'utils/theme.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Modo DEMO: Firebase se conectará en la siguiente fase.
  debugPrint("SaintLogic Lite - Modo Demo activo.");

  runApp(const SaintLogicApp(isFirebaseConfigured: false));
}

class SaintLogicApp extends StatelessWidget {
  final bool isFirebaseConfigured;

  const SaintLogicApp({super.key, required this.isFirebaseConfigured});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => LogisticsService()),
      ],
      child: MaterialApp(
        title: 'SaintLogic Lite',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const SplashScreen(),
      ),
    );
  }
}
