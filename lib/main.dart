import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'services/auth_service.dart';
import 'services/database_service.dart';
import 'utils/theme.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // ✅ Inicializar localización en español para intl
    await initializeDateFormatting('es', null);
    debugPrint("✅ Localización initialized");
  } catch (e) {
    debugPrint("❌ Error inicializando localización: $e");
  }

  try {
    // ✅ Inicializar Firebase correctamente
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyA3FZjjQkLQVdIGpY_theMf1tObfkMHRWs",
        authDomain: "saintlogic-lite.firebaseapp.com",
        projectId: "saintlogic-lite",
        storageBucket: "saintlogic-lite.firebasestorage.app",
        messagingSenderId: "1077624950222",
        appId: "1:1077624950222:web:260064f4b57475e3236f9f",
      ),
    );
    debugPrint("✅ Firebase inicializado correctamente");
  } catch (e) {
    debugPrint("❌ Error inicializando Firebase: $e");
  }

  runApp(const SaintLogicApp());
}

class SaintLogicApp extends StatelessWidget {
  const SaintLogicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ProxyProvider<AuthService, DatabaseService?>(
          update: (_, auth, __) {
            final user = auth.user;
            if (user == null) return null;
            return DatabaseService(uid: user.uid);
          },
        ),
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