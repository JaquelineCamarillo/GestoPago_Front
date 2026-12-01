import '../core/api_client.dart';
import '../core/app_config.dart';
import 'modelos.dart';

/// Todas las llamadas a la API del back (que a su vez consume GestoPago).
class GestoPagoApi {
  GestoPagoApi(this._cliente);

  final ApiClient _cliente;

  // ---- sesión
  Future<Sesion> iniciarSesion(String correo, String password) async {
    final datos = await _cliente.post('/login/iniciar-sesion', {
      'correoElectronico': correo.trim(),
      'password': password,
    });
    return Sesion.desdeJson(datos);
  }

  Future<void> enviarCodigoVerificacionCorreo(String correo) =>
      _cliente.post('/login/verificar-correo/enviar', {
        'correoElectronico': correo.trim(),
      });

  Future<void> confirmarCodigoVerificacionCorreo(String correo, String codigo) =>
      _cliente.post('/login/verificar-correo/confirmar', {
        'correoElectronico': correo.trim(),
        'codigo': codigo.trim(),
      });

  Future<void> enviarCodigoLogin2FA(String correo) =>
      _cliente.post('/login/2fa/enviar', {
        'correoElectronico': correo.trim(),
      });

  Future<Sesion> iniciarSesionConCodigo2FA(String correo, String codigo) async {
    final datos = await _cliente.post('/login/2fa/verificar', {
      'correoElectronico': correo.trim(),
      'codigo': codigo.trim(),
    });
    return Sesion.desdeJson(datos);
  }

  Future<void> cerrarSesion(int clienteId) =>
      _cliente.post('/login/cerrar-sesion', {'id': clienteId});

  Future<void> avisarActividad(int clienteId) =>
      _cliente.put('/login/actividad', {'id': clienteId});

  // ---- registro de clientes
  Future<Map<String, dynamic>> registrarCliente(Map<String, dynamic> datos) async {
    final resp = await _cliente.post('/clientes', datos);
    if (resp is Map<String, dynamic>) return resp;
    if (resp is Map) return Map<String, dynamic>.from(resp);
    throw ApiException('Respuesta inesperada al registrar cliente');
  }

  Future<void> registrarCredenciales(int clienteId, String password, {String? embeddingFacial}) {
    final body = <String, dynamic>{
      'clienteId': clienteId,
      'password': password,
    };
    if (embeddingFacial != null) {
      body['embeddingFacial'] = embeddingFacial;
    }
    return _cliente.post('/login/registrar', body);
  }

  // ---- perfil y cuenta
  Future<PerfilCliente> perfil(Sesion sesion) async =>
      PerfilCliente.desdeJson(await _cliente.post('/pagos/perfil', _sesion(sesion)));

  /// Abono de saldo para pruebas (solo ambientes autorizados).
  Future<void> abonarSaldoPrueba(String numeroCuenta, double monto) =>
      _cliente.post('/cuentas/abonar', {
        'numeroCuenta': numeroCuenta,
        'monto': double.parse(monto.toStringAsFixed(2)),
      });

  // ---- verificación preventiva de duplicados
  Future<bool> existeCliente({String? correo, String? curp, String? rfc}) async {
    try {
      final body = <String, dynamic>{
        if (correo != null && correo.trim().isNotEmpty) 'correoElectronico': correo.trim(),
        if (curp != null && curp.trim().isNotEmpty) 'curp': curp.trim().toUpperCase(),
        if (rfc != null && rfc.trim().isNotEmpty) 'rfc': rfc.trim().toUpperCase(),
      };
      if (body.isEmpty) return false;
      final resp = await _cliente.post('/clientes/buscar', body);
      if (resp is List && resp.isNotEmpty) return true;
      if (resp is Map && resp.isNotEmpty) {
        if (resp['datos'] is List && (resp['datos'] as List).isNotEmpty) return true;
        if (resp['id'] != null) return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  // ---- catálogo
  Future<List<Producto>> productos() async {
    final datos = await _cliente.get('/gestopago/productos');
    if (datos is! List) return const [];
    return datos.map(Producto.desdeJson).toList();
  }

  // ---- pagos
  Future<ValidacionReferencia> validarReferencia(
          Sesion sesion, SolicitudPago solicitud) async =>
      ValidacionReferencia.desdeJson(await _cliente.post(
          '/pagos/validar-referencia', solicitud.aJson(sesion)));

  Future<Pago> iniciarPago(Sesion sesion, SolicitudPago solicitud) async =>
      Pago.desdeJson(
          await _cliente.post('/pagos/iniciar', solicitud.aJson(sesion)));

  Future<Pago> confirmarPago(
    Sesion sesion,
    int pagoId,
    String codigo, {
    bool autorizadoConBiometria = false,
  }) async =>
      Pago.desdeJson(await _cliente.post(
        '/pagos/confirmar',
        {
          'pagoId': pagoId,
          'tokenSesion': sesion.token,
          'codigo': codigo,
          if (autorizadoConBiometria) 'autorizadoConBiometria': true,
        },
        timeout: AppConfig.timeoutPago,
      ));

  Future<Pago> consultarPago(Sesion sesion, int pagoId) async =>
      Pago.desdeJson(await _cliente.post(
          '/pagos/consultar', {'pagoId': pagoId, 'tokenSesion': sesion.token}));

  Future<Pago> conciliarPago(Sesion sesion, int pagoId) async =>
      Pago.desdeJson(await _cliente.post(
        '/pagos/conciliar',
        {'pagoId': pagoId, 'tokenSesion': sesion.token},
        timeout: AppConfig.timeoutPago,
      ));

  Future<List<Pago>> historial(Sesion sesion) async {
    final datos = await _cliente.post('/pagos/historial', _sesion(sesion));
    if (datos is! List) return const [];
    return datos.map(Pago.desdeJson).toList();
  }

  Map<String, dynamic> _sesion(Sesion s) =>
      {'clienteId': s.clienteId, 'tokenSesion': s.token};
}

/// Datos que el usuario captura para pagar o recargar.
class SolicitudPago {
  const SolicitudPago({
    required this.numeroCuenta,
    required this.producto,
    required this.monto,
    this.telefono,
    this.referencia,
  });

  final String numeroCuenta;
  final Producto producto;
  final double monto;
  final String? telefono;
  final String? referencia;

  Map<String, dynamic> aJson(Sesion sesion) => {
        'numeroCuenta': numeroCuenta,
        'idUser': sesion.clienteId,
        'tokenSesion': sesion.token,
        'tipoPago': producto.tipoPago.valorApi,
        'idServicio': producto.idServicio,
        'idProd': producto.idProducto,
        'monto': double.parse(monto.toStringAsFixed(2)),
        if (producto.tipoPago == TipoPago.recarga) 'telefono': telefono,
        if (producto.tipoPago == TipoPago.servicio) 'referencia': referencia,
      };
}
