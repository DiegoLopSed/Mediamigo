//* Persistencia de sesión (usuario logueado) sin borrar SQLite.
//? Dependencias: shared_preferences.
//! startSession()/endSession(): controlan acceso a Home sin eliminar medicamentos.
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

//* Sesión local del usuario (inicio/cierre de sesión sin borrar datos).
class SessionService extends ChangeNotifier {
  SessionService._();
  static final SessionService instance = SessionService._();

  static const _keyLoggedIn = 'session_logged_in';
  static const _keyPatientId = 'session_patient_id';

  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyLoggedIn) ?? false;
  }

  //* ID del paciente vinculado a la sesión actual.
  Future<int?> getPatientId() async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(_keyLoggedIn) ?? false)) return null;
    return prefs.getInt(_keyPatientId);
  }

  //! Marca sesión activa tras login o registro exitoso.
  Future<void> startSession({required int patientId}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLoggedIn, true);
    await prefs.setInt(_keyPatientId, patientId);
    notifyListeners();
  }

  //! Solo borra flags de sesión; SQLite permanece intacto.
  Future<void> endSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyLoggedIn);
    await prefs.remove(_keyPatientId);
    notifyListeners();
  }
}
