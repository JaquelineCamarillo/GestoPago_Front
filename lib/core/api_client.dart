import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'app_config.dart';

/// Error de negocio o de red con un mensaje listo para mostrar al usuario.
class ApiException implements Exception {
  ApiException(
    this.mensaje, {
    this.statusCode,
    this.datos,
    this.sesionExpirada = false,
  });

  final String mensaje;
  final int? statusCode;

  /// Campo "datos" de la respuesta de error (ej. el pago rechazado o en revisión).
  final Object? datos;

  /// true cuando el servidor indica que la sesión ya no es válida.
  final bool sesionExpirada;

  @override
  String toString() => mensaje;
}

/// Cliente HTTP mínimo para la API. Todas las respuestas llegan como
/// { codigo, mensaje, datos }: codigo 0 = éxito.
class ApiClient {
  ApiClient({http.Client? cliente}) : _cliente = cliente ?? http.Client();

  final http.Client _cliente;

  Future<Object?> get(String ruta, {Duration? timeout}) =>
      _enviar('GET', ruta, null, timeout);

  Future<Object?> post(String ruta, Map<String, dynamic> cuerpo,
          {Duration? timeout}) =>
      _enviar('POST', ruta, cuerpo, timeout);

  Future<Object?> put(String ruta, Map<String, dynamic> cuerpo,
          {Duration? timeout}) =>
      _enviar('PUT', ruta, cuerpo, timeout);

  Future<Object?> _enviar(
    String metodo,
    String ruta,
    Map<String, dynamic>? cuerpo,
    Duration? timeout,
  ) async {
    final uri = Uri.parse(AppConfig.urlAbsoluta(ruta));
    final cabeceras = <String, String>{
      'Accept': 'application/json',
      if (cuerpo != null) 'Content-Type': 'application/json; charset=utf-8',
    };
    final limite = timeout ?? AppConfig.timeoutNormal;

    http.Response respuesta;
    try {
      final peticion = switch (metodo) {
        'GET' => _cliente.get(uri, headers: cabeceras),
        'PUT' => _cliente.put(uri, headers: cabeceras, body: jsonEncode(cuerpo)),
        _ => _cliente.post(uri, headers: cabeceras, body: jsonEncode(cuerpo)),
      };
      respuesta = await peticion.timeout(limite);
    } on TimeoutException {
      throw ApiException(
        'El servidor tardó demasiado en responder. Inténtalo de nuevo en unos momentos.',
      );
    } on Exception {
      throw ApiException(
        'No se pudo conectar con el servidor. Revisa tu conexión a internet.',
      );
    }

    return interpretar(respuesta.statusCode, utf8.decode(respuesta.bodyBytes));
  }

  /// Convierte status + cuerpo en datos o en una [ApiException]. Es público para poder probarlo.
  static Object? interpretar(int status, String cuerpo) {
    Map<String, dynamic>? json;
    try {
      final decodificado = jsonDecode(cuerpo);
      if (decodificado is Map<String, dynamic>) {
        json = decodificado;
      }
    } on FormatException {
      json = null;
    }

    final codigo = json?['codigo'];
    final exito = status >= 200 &&
        status < 300 &&
        (codigo == null || codigo == 0);
    if (exito) {
      return json?['datos'];
    }

    final mensaje = (json?['mensaje'] as String?)?.trim();
    throw ApiException(
      (mensaje != null && mensaje.isNotEmpty)
          ? mensaje
          : 'El servidor respondió con un error ($status).',
      statusCode: status,
      datos: json?['datos'],
      sesionExpirada: status == 401 && _esMensajeDeSesion(mensaje),
    );
  }

  static bool _esMensajeDeSesion(String? mensaje) {
    if (mensaje == null) return false;
    final texto = mensaje.toLowerCase();
    return texto.contains('sesion') &&
        !texto.contains('codigo de confirmacion');
  }

  void cerrar() => _cliente.close();
}
