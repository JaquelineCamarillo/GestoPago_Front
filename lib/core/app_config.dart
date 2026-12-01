/// Configuración de la app. Nada sensible va en el código: la URL del servidor se inyecta al compilar:
///
///   flutter run -d windows --dart-define=API_BASE_URL=http://localhost:8081
///   flutter build web --release --dart-define=API_BASE_URL=https://tu-api.onrender.com
///
/// En el emulador de Android, el equipo anfitrión es http://10.0.2.2:8081.
class AppConfig {
  const AppConfig._();

  static const String _apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://gestopago-t4x1.onrender.com',
  );

  /// Muestra el botón para abonar saldo de prueba (solo ambientes autorizados de pruebas).
  static const bool abonoDePruebaHabilitado =
      bool.fromEnvironment('ENABLE_TEST_TOPUP', defaultValue: false);

  static const Duration timeoutNormal = Duration(seconds: 20);

  /// El proveedor puede tardar hasta ~62 s en responder un pago.
  static const Duration timeoutPago = Duration(seconds: 75);

  /// El servidor cierra la sesión tras 5 minutos sin actividad.
  static const Duration inactividadMaxima = Duration(minutes: 5);

  /// Cada cuánto se avisa al servidor que el usuario sigue activo (máximo).
  static const Duration intervaloAvisoActividad = Duration(seconds: 60);

  /// Vigencia del código de confirmación de 6 dígitos.
  static const Duration vigenciaCodigo = Duration(minutes: 5);

  static String get baseUrl =>
      _apiBaseUrl.endsWith('/')
          ? _apiBaseUrl.substring(0, _apiBaseUrl.length - 1)
          : _apiBaseUrl;

  /// Convierte una ruta relativa del servidor (ej. /gestopago/logos/71) en URL absoluta.
  static String urlAbsoluta(String ruta) =>
      ruta.startsWith('http') ? ruta : '$baseUrl$ruta';
}
