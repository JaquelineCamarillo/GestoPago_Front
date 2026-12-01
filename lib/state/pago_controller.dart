import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/app_config.dart';
import '../data/gestopago_api.dart';
import '../data/modelos.dart';
import 'auth_controller.dart';

enum PasoPago { datos, resumen, codigo, resultado }

/// Flujo de pago: datos -> validar referencia -> resumen -> código de 6 dígitos -> resultado.
class PagoController extends ChangeNotifier {
  PagoController({
    required this._api,
    required this._auth,
    required this.producto,
  }) : _monto = producto.precioFijo ? producto.precio : null;

  final GestoPagoApi _api;
  final AuthController _auth;
  final Producto producto;

  PasoPago _paso = PasoPago.datos;
  bool _ocupado = false;
  String? _error;
  String? _telefono;
  String? _referencia;
  double? _monto;
  ValidacionReferencia? _validacion;
  Pago? _pago;
  DateTime? _codigoVence;
  bool _incierto = false;
  bool _codigoBloqueado = false;

  PasoPago get paso => _paso;
  bool get ocupado => _ocupado;
  String? get error => _error;
  String? get telefono => _telefono;
  String? get referencia => _referencia;
  double? get monto => _monto;
  ValidacionReferencia? get validacion => _validacion;
  Pago? get pago => _pago;
  DateTime? get codigoVence => _codigoVence;

  /// true si no se pudo confirmar el resultado (cortes de red): nunca se muestra como exitoso.
  bool get incierto => _incierto;

  /// true si el código ya no se puede reintentar (expiró o se agotaron los intentos).
  bool get codigoBloqueado => _codigoBloqueado;

  PerfilCliente? get perfil => _auth.perfil;
  bool get validada => _validacion?.valida ?? false;

  /// Cambiar cualquier dato invalida la validación anterior: hay que volver a validar.
  void actualizarDatos({String? telefono, String? referencia, double? monto, bool borrarMonto = false}) {
    final cambio = (telefono != null && telefono != _telefono) ||
        (referencia != null && referencia != _referencia) ||
        (monto != null && monto != _monto) ||
        borrarMonto;
    if (telefono != null) _telefono = telefono;
    if (referencia != null) _referencia = referencia;
    if (borrarMonto) {
      _monto = null;
    } else if (monto != null) {
      _monto = monto;
    }
    if (cambio && _validacion != null) {
      _validacion = null;
      notifyListeners();
    }
  }

  SolicitudPago _solicitud() => SolicitudPago(
        numeroCuenta: _auth.perfil!.numeroCuenta,
        producto: producto,
        monto: _monto!,
        telefono: _telefono?.trim(),
        referencia: _referencia?.trim(),
      );

  Future<void> validar() async {
    final sesion = _auth.sesion;
    if (sesion == null || _monto == null) return;
    if (producto.tipoPago == TipoPago.recarga) {
      final tel = _telefono?.trim() ?? '';
      if (!RegExp(r'^[2-9]\d{9}$').hasMatch(tel)) {
        _error = 'Ingresa un número de celular mexicano válido (10 dígitos iniciando con 2-9)';
        _validacion = null;
        notifyListeners();
        return;
      }
      if (RegExp(r'^(\d)\1{9}$').hasMatch(tel)) {
        _error = 'El número de teléfono no puede tener todos los dígitos iguales';
        _validacion = null;
        notifyListeners();
        return;
      }
    }
    await _ejecutar(() async {
      _validacion = null;
      _validacion = await _api.validarReferencia(sesion, _solicitud());
    });
  }

  void irAResumen() {
    if (!validada) return;
    _error = null;
    _paso = PasoPago.resumen;
    notifyListeners();
  }

  void volverADatos() {
    _error = null;
    _paso = PasoPago.datos;
    notifyListeners();
  }

  /// Crea la solicitud de pago (queda PENDIENTE_CONFIRMACION) y pide el código de 6 dígitos.
  Future<void> iniciar() async {
    final sesion = _auth.sesion;
    if (sesion == null || !validada) return;
    await _ejecutar(() async {
      _pago = await _api.iniciarPago(sesion, _solicitud());
      _codigoVence = DateTime.now().add(AppConfig.vigenciaCodigo);
      _codigoBloqueado = false;
      _paso = PasoPago.codigo;
    });
  }

  /// Confirma con el código de 6 dígitos o mediante verificación biométrica hardware.
  Future<void> confirmar(String codigo, {bool autorizadoConBiometria = false}) async {
    final sesion = _auth.sesion;
    final actual = _pago;
    if (sesion == null || actual == null) return;
    _ocupado = true;
    _error = null;
    notifyListeners();
    try {
      _pago = await _api.confirmarPago(
        sesion,
        actual.pagoId,
        codigo,
        autorizadoConBiometria: autorizadoConBiometria,
      );
      _paso = PasoPago.resultado;
      await _auth.refrescarPerfil();
    } on ApiException catch (e) {
      final datos = e.datos;
      if (datos is Map<String, dynamic> && datos.containsKey('estado')) {
        // Rechazado (422) o en revisión (504): el servidor devuelve el pago con su estado real.
        _pago = Pago.desdeJson(datos);
        _paso = PasoPago.resultado;
        await _auth.refrescarPerfil();
      } else if (e.statusCode == null) {
        // Sin respuesta (timeout / red): no sabemos si se aplicó. Se trata como pendiente.
        _incierto = true;
        _error = e.mensaje;
        _paso = PasoPago.resultado;
      } else {
        _error = e.mensaje;
        _codigoBloqueado = e.statusCode == 410 || e.statusCode == 423;
        _auth.manejarError(e);
      }
    } finally {
      _ocupado = false;
      notifyListeners();
    }
  }

  /// Consulta el estado actual (o concilia si está en revisión).
  Future<void> verificarEstado() async {
    final sesion = _auth.sesion;
    final actual = _pago;
    if (sesion == null || actual == null) return;
    await _ejecutar(() async {
      _pago = actual.estado == EstadoPago.enRevision
          ? await _api.conciliarPago(sesion, actual.pagoId)
          : await _api.consultarPago(sesion, actual.pagoId);
      _incierto = false;
      await _auth.refrescarPerfil();
    });
  }

  Future<void> _ejecutar(Future<void> Function() accion) async {
    _ocupado = true;
    _error = null;
    notifyListeners();
    try {
      await accion();
    } on ApiException catch (e) {
      _error = e.mensaje;
      _auth.manejarError(e);
    } finally {
      _ocupado = false;
      notifyListeners();
    }
  }
}
