import 'package:flutter/material.dart';

/// Modelo de usuario simple para modo Demo
class AppUser {
  final String uid;
  final String email;
  final String name;
  final String companyName;

  const AppUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.companyName,
  });
}

/// Servicio de autenticación en Modo Demo (sin Firebase).
/// Cuando conectemos Firebase en Fase real, solo cambiamos la
/// implementación interna sin tocar nada del resto de la app.
class AuthService extends ChangeNotifier {
  AppUser? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  AppUser? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;
  String? get errorMessage => _errorMessage;

  /// Simula inicio de sesión con correo y contraseña
  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    // Simulamos una llamada a servidor con un pequeño delay
    await Future.delayed(const Duration(milliseconds: 1200));

    // Validación básica en modo demo
    if (password.length < 6) {
      _isLoading = false;
      _errorMessage = 'Contraseña incorrecta. Intenta de nuevo.';
      notifyListeners();
      return false;
    }

    // Login exitoso en modo demo
    _currentUser = AppUser(
      uid: 'demo-uid-001',
      email: email,
      name: email.split('@').first,
      companyName: 'Mi Empresa Demo',
    );

    _isLoading = false;
    notifyListeners();
    return true;
  }

  /// Simula registro de nuevo usuario
  Future<bool> registerWithEmail({
    required String email,
    required String password,
    required String name,
    required String companyName,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 1500));

    _currentUser = AppUser(
      uid: 'demo-uid-${DateTime.now().millisecondsSinceEpoch}',
      email: email,
      name: name,
      companyName: companyName,
    );

    _isLoading = false;
    notifyListeners();
    return true;
  }

  /// Cerrar sesión
  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();
    await Future.delayed(const Duration(milliseconds: 500));
    _currentUser = null;
    _isLoading = false;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
