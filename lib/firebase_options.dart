import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class DefaultFirebaseOptions {
  // CONFIGURACIÓN DE TU APP WEB EN FIREBASE
  // Reemplaza estas cadenas de texto con las que copies de tu consola de Firebase:
  static const String _apiKey = "REEMPLAZAR_CON_TU_API_KEY";
  static const String _authDomain = "REEMPLAZAR_CON_TU_AUTH_DOMAIN";
  static const String _projectId = "REEMPLAZAR_CON_TU_PROJECT_ID";
  static const String _storageBucket = "REEMPLAZAR_CON_TU_STORAGE_BUCKET";
  static const String _messagingSenderId = "REEMPLAZAR_CON_TU_MESSAGING_SENDER_ID";
  static const String _appId = "REEMPLAZAR_CON_TU_APP_ID";
  static const String _measurementId = "REEMPLAZAR_CON_TU_MEASUREMENT_ID";

  // Verifica si el usuario ya configuró sus credenciales reales
  static bool get isConfigured {
    return _apiKey != "REEMPLAZAR_CON_TU_API_KEY" && _apiKey.isNotEmpty;
  }

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return const FirebaseOptions(
        apiKey: _apiKey,
        authDomain: _authDomain,
        projectId: _projectId,
        storageBucket: _storageBucket,
        messagingSenderId: _messagingSenderId,
        appId: _appId,
        measurementId: _measurementId,
      );
    }
    
    // Si en un futuro agregas Android/iOS, se configuraría aquí.
    throw UnsupportedError(
      'DefaultFirebaseOptions no está configurado para la plataforma actual.',
    );
  }
}
