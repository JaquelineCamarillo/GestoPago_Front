import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/app_config.dart';
import '../core/biometria_service.dart';
import '../data/gestopago_api.dart';
import '../data/modelos.dart';

/// Sesión del usuario. El token vive SOLO en memoria: no se guarda en disco, localStorage ni cookies,
/// así que al cerrar la app (o la pestaña) no queda nada que inspeccionar.
class AuthController extends ChangeNotifier {
  AuthController(this._api);

  final GestoPagoApi _api;

  Sesion? _sesion;
  PerfilCliente? _perfil;
  bool _ocupado = false;
  String? _error;
  bool _sesionExpirada = false;
  DateTime _ultimaInteraccion = DateTime.now();
  DateTime _ultimoAviso = DateTime.fromMillisecondsSinceEpoch(0);
  Timer? _vigilante;

  Sesion? get sesion => _sesion;
  PerfilCliente? get perfil => _perfil;
  bool get autenticado => _sesion != null;
  bool get ocupado => _ocupado;
  String? get error => _error;
  bool get sesionExpirada => _sesionExpirada;

  Future<bool> iniciarSesion(String correo, String password) async {
    _ocupado = true;
    _error = null;
    _sesionExpirada = false;
    notifyListeners();
    try {
      final sesion = await _api.iniciarSesion(correo, password);
      try {
        _perfil = await _api.perfil(sesion);
      } on ApiException {
        await _cerrarEnServidor(sesion);
        rethrow;
      }
      _sesion = sesion;
      _ultimaInteraccion = DateTime.now();
      _arrancarVigilante();
      unawaited(BiometriaService.guardarCredenciales(correo, password));
      return true;
    } on ApiException catch (e) {
      _error = e.mensaje;
      return false;
    } finally {
      _ocupado = false;
      notifyListeners();
    }
  }

  Future<bool> registrarNuevoCliente(Map<String, dynamic> datosCliente, String password) async {
    _ocupado = true;
    _error = null;
    notifyListeners();
    try {
      final respuesta = await _api.registrarCliente(datosCliente);
      final clienteId = (respuesta['id'] as num).toInt();
      await _api.registrarCredenciales(clienteId, password);
      final correo = (datosCliente['correoElectronico'] as String).trim();
      return await iniciarSesion(correo, password);
    } on ApiException catch (e) {
      _error = e.mensaje;
      return false;
    } finally {
      _ocupado = false;
      notifyListeners();
    }
  }

  Future<bool> verificarDuplicado({String? correo, String? curp, String? rfc}) =>
      _api.existeCliente(correo: correo, curp: curp, rfc: rfc);

  Future<void> enviarCodigoVerificacionCorreo(String correo) =>
      _api.enviarCodigoVerificacionCorreo(correo);

  Future<void> confirmarCodigoVerificacionCorreo(String correo, String codigo) =>
      _api.confirmarCodigoVerificacionCorreo(correo, codigo);

  Future<void> enviarCodigoLogin2FA(String correo) =>
      _api.enviarCodigoLogin2FA(correo);

  Future<bool> iniciarSesion2FA(String correo, String codigo) async {
    _ocupado = true;
    _error = null;
    _sesionExpirada = false;
    notifyListeners();
    try {
      final sesion = await _api.iniciarSesionConCodigo2FA(correo, codigo);
      try {
        _perfil = await _api.perfil(sesion);
      } on ApiException {
        await _cerrarEnServidor(sesion);
        rethrow;
      }
      _sesion = sesion;
      _ultimaInteraccion = DateTime.now();
      _arrancarVigilante();
      return true;
    } on ApiException catch (e) {
      _error = e.mensaje;
      return false;
    } finally {
      _ocupado = false;
      notifyListeners();
    }
  }

  Future<void> cerrarSesion() async {
    final sesion = _sesion;
    _limpiarLocal();
    notifyListeners();
    if (sesion != null) {
      await _cerrarEnServidor(sesion);
    }
  }

  Future<void> refrescarPerfil() async {
    final sesion = _sesion;
    if (sesion == null) return;
    try {
      _perfil = await _api.perfil(sesion);
      notifyListeners();
    } on ApiException catch (e) {
      manejarError(e);
    }
  }

  /// Las pantallas llaman aquí con cualquier error: si la sesión ya no es válida, se cierra.
  void manejarError(Object error) {
    if (error is ApiException && error.sesionExpirada) {
      _terminarPorInactividad();
    }
  }

  /// Se llama en cada toque/clic. Avisa al servidor (máximo una vez por minuto) que el usuario sigue activo.
  void registrarInteraccion() {
    final sesion = _sesion;
    if (sesion == null) return;
    final ahora = DateTime.now();
    _ultimaInteraccion = ahora;
    if (ahora.difference(_ultimoAviso) >= AppConfig.intervaloAvisoActividad) {
      _ultimoAviso = ahora;
      unawaited(
        _api.avisarActividad(sesion.clienteId).catchError((Object _) {}),
      );
    }
  }

  void _arrancarVigilante() {
    _vigilante?.cancel();
    _vigilante = Timer.periodic(const Duration(seconds: 30), (_) {
      if (DateTime.now().difference(_ultimaInteraccion) >
          AppConfig.inactividadMaxima) {
        _terminarPorInactividad();
      }
    });
  }

  void _terminarPorInactividad() {
    if (_sesion == null) return;
    final sesion = _sesion!;
    _limpiarLocal();
    _sesionExpirada = true;
    notifyListeners();
    unawaited(_cerrarEnServidor(sesion));
  }

  Future<void> _cerrarEnServidor(Sesion sesion) async {
    try {
      await _api.cerrarSesion(sesion.clienteId);
    } on ApiException {
      // Si el servidor no responde, la sesión caduca sola por inactividad.
    }
  }

  void _limpiarLocal() {
    _vigilante?.cancel();
    _vigilante = null;
    _sesion = null;
    _perfil = null;
    _error = null;
  }

  @override
  void dispose() {
    _vigilante?.cancel();
    super.dispose();
  }
}
