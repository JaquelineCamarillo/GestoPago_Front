import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Resultado de una verificación con el sensor biométrico real del dispositivo.
class ResultadoBiometria {
  const ResultadoBiometria({required this.exito, this.mensajeError});

  final bool exito;
  final String? mensajeError;
}

/// Credenciales guardadas cifradas en el Keystore del dispositivo para acceso con huella.
class CredencialesBiometricas {
  const CredencialesBiometricas({required this.correo, required this.password});

  final String correo;
  final String password;
}

/// Servicio real de biometría hardware (Android BiometricPrompt / iOS Face ID / Touch ID)
/// y almacenamiento cifrado en Keystore para el acceso con huella digital.
class BiometriaService {
  BiometriaService._();

  static final LocalAuthentication _auth = LocalAuthentication();
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const String _keyCorreo = 'gestopago_bio_correo';
  static const String _keyPassword = 'gestopago_bio_password';

  /// Invoca el sensor biométrico real del teléfono (Huella digital / Face ID).
  /// Nunca aprueba sin lectura real del sensor hardware.
  static Future<ResultadoBiometria> autenticar({required String motivo}) async {
    if (kIsWeb) {
      return const ResultadoBiometria(
        exito: false,
        mensajeError: 'La biometría hardware solo está disponible en la app móvil.',
      );
    }

    try {
      final soportaBiometria = await _auth.canCheckBiometrics;
      final dispositivoSoportado = await _auth.isDeviceSupported();
      if (!soportaBiometria && !dispositivoSoportado) {
        return const ResultadoBiometria(
          exito: false,
          mensajeError: 'Este dispositivo no cuenta con sensor biométrico compatible.',
        );
      }

      final disponibles = await _auth.getAvailableBiometrics();
      if (disponibles.isEmpty) {
        return const ResultadoBiometria(
          exito: false,
          mensajeError: 'No tienes ninguna huella digital ni rostro registrado en los Ajustes de tu celular.',
        );
      }

      final autenticado = await _auth.authenticate(
        localizedReason: motivo,
        biometricOnly: true,
        sensitiveTransaction: true,
        persistAcrossBackgrounding: true,
      );

      if (autenticado) {
        return const ResultadoBiometria(exito: true);
      }

      return const ResultadoBiometria(
        exito: false,
        mensajeError: 'Autenticación biométrica cancelada o huella no reconocida.',
      );
    } on LocalAuthException catch (e) {
      return ResultadoBiometria(
        exito: false,
        mensajeError: _mensajeErrorBiometria(e.code),
      );
    } on PlatformException catch (e) {
      return ResultadoBiometria(
        exito: false,
        mensajeError: e.message ?? 'No se pudo activar el sensor biométrico.',
      );
    } catch (_) {
      return const ResultadoBiometria(
        exito: false,
        mensajeError: 'Ocurrió un error al consultar el sensor biométrico del celular.',
      );
    }
  }

  static String _mensajeErrorBiometria(LocalAuthExceptionCode code) {
    switch (code) {
      case LocalAuthExceptionCode.userCanceled:
      case LocalAuthExceptionCode.systemCanceled:
        return 'Autenticación cancelada por el usuario.';
      case LocalAuthExceptionCode.noBiometricsEnrolled:
      case LocalAuthExceptionCode.noCredentialsSet:
        return 'No tienes ninguna huella digital registrada en los Ajustes de tu teléfono.';
      case LocalAuthExceptionCode.noBiometricHardware:
      case LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable:
        return 'El sensor biométrico no está disponible en este dispositivo.';
      case LocalAuthExceptionCode.temporaryLockout:
        return 'Demasiados intentos fallidos. Espera 30 segundos antes de volver a intentar con tu huella.';
      case LocalAuthExceptionCode.biometricLockout:
        return 'Sensor biométrico bloqueado por demasiados intentos. Desbloquea tu celular con tu PIN.';
      default:
        return 'No se pudo verificar tu huella digital. Intenta de nuevo.';
    }
  }

  /// Guarda de forma cifrada (Android Keystore) el correo y contraseña de la cuenta
  /// que inició sesión correctamente, para permitir el próximo acceso con huella.
  static Future<void> guardarCredenciales(String correo, String password) async {
    if (kIsWeb) return;
    try {
      await _storage.write(key: _keyCorreo, value: correo.trim());
      await _storage.write(key: _keyPassword, value: password);
    } catch (_) {
      // Si el dispositivo no soporta Keystore, no interrumpe el inicio de sesión normal.
    }
  }

  /// Recupera las credenciales cifradas vinculadas a la huella en este teléfono.
  static Future<CredencialesBiometricas?> obtenerCredenciales() async {
    if (kIsWeb) return null;
    try {
      final correo = await _storage.read(key: _keyCorreo);
      final password = await _storage.read(key: _keyPassword);
      if (correo == null || correo.trim().isEmpty || password == null || password.isEmpty) {
        return null;
      }
      return CredencialesBiometricas(correo: correo.trim(), password: password);
    } catch (_) {
      return null;
    }
  }
}
