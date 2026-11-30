import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../data/gestopago_api.dart';
import '../data/modelos.dart';
import 'auth_controller.dart';
import 'catalogo_controller.dart' show EstadoCarga;

/// Historial de pagos del usuario autenticado (solo sus operaciones, desde la API).
class HistorialController extends ChangeNotifier {
  HistorialController(this._api, this._auth);

  final GestoPagoApi _api;
  final AuthController _auth;

  List<Pago> _pagos = const [];
  EstadoCarga _estado = EstadoCarga.inicial;
  String? _error;
  ResultadoVisual? _filtro;

  EstadoCarga get estado => _estado;
  String? get error => _error;
  ResultadoVisual? get filtro => _filtro;

  List<Pago> get visibles => _filtro == null
      ? _pagos
      : _pagos.where((p) => p.estado.resultado == _filtro).toList();

  Future<void> cargar() async {
    final sesion = _auth.sesion;
    if (sesion == null || _estado == EstadoCarga.cargando) return;
    _estado = EstadoCarga.cargando;
    _error = null;
    notifyListeners();
    try {
      _pagos = await _api.historial(sesion);
      _estado = EstadoCarga.listo;
    } on ApiException catch (e) {
      _error = e.mensaje;
      _estado = EstadoCarga.error;
      _auth.manejarError(e);
    }
    notifyListeners();
  }

  void filtrar(ResultadoVisual? filtro) {
    _filtro = filtro;
    notifyListeners();
  }

  /// Consulta (o concilia, si está en revisión) un pago y actualiza la lista.
  Future<Pago?> verificar(Pago pago) async {
    final sesion = _auth.sesion;
    if (sesion == null) return null;
    try {
      final actualizado = pago.estado == EstadoPago.enRevision
          ? await _api.conciliarPago(sesion, pago.pagoId)
          : await _api.consultarPago(sesion, pago.pagoId);
      _pagos = [
        for (final p in _pagos) p.pagoId == actualizado.pagoId ? actualizado : p,
      ];
      notifyListeners();
      await _auth.refrescarPerfil();
      return actualizado;
    } on ApiException catch (e) {
      _auth.manejarError(e);
      rethrow;
    }
  }
}
