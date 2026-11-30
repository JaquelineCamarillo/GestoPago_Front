import '../core/formato.dart';

num _numero(Object? valor) {
  if (valor is num) return valor;
  return num.tryParse('$valor') ?? 0;
}

Map<String, dynamic> _mapa(Object? valor) =>
    valor is Map<String, dynamic> ? valor : <String, dynamic>{};

// ------------------------------------------------------------------ sesión

class Sesion {
  const Sesion({required this.clienteId, required this.token});

  final int clienteId;
  final String token;

  factory Sesion.desdeJson(Object? json) {
    final m = _mapa(json);
    return Sesion(
      clienteId: _numero(m['clienteId']).toInt(),
      token: (m['token'] as String?) ?? '',
    );
  }
}

class PerfilCliente {
  const PerfilCliente({
    required this.clienteId,
    required this.nombreCompleto,
    required this.correoElectronico,
    required this.numeroCuenta,
    required this.estatusCuenta,
    required this.saldoDisponible,
    required this.saldoRetenido,
  });

  final int clienteId;
  final String nombreCompleto;
  final String correoElectronico;
  final String numeroCuenta;
  final String estatusCuenta;
  final double saldoDisponible;
  final double saldoRetenido;

  String get primerNombre {
    final partes = nombreCompleto.trim().split(RegExp(r'\s+'));
    return partes.isEmpty || partes.first.isEmpty ? 'Cliente' : partes.first;
  }

  factory PerfilCliente.desdeJson(Object? json) {
    final m = _mapa(json);
    return PerfilCliente(
      clienteId: _numero(m['clienteId']).toInt(),
      nombreCompleto: (m['nombreCompleto'] as String?) ?? '',
      correoElectronico: (m['correoElectronico'] as String?) ?? '',
      numeroCuenta: (m['numeroCuenta'] as String?) ?? '',
      estatusCuenta: (m['estatusCuenta'] as String?) ?? '',
      saldoDisponible: _numero(m['saldoDisponible']).toDouble(),
      saldoRetenido: _numero(m['saldoRetenido']).toDouble(),
    );
  }
}

// ---------------------------------------------------------------- catálogo

enum TipoPago {
  recarga('RECARGA', 'Recarga'),
  servicio('SERVICIO', 'Pago de servicio');

  const TipoPago(this.valorApi, this.etiqueta);

  final String valorApi;
  final String etiqueta;

  static TipoPago desdeApi(String? valor) =>
      valor == 'RECARGA' ? TipoPago.recarga : TipoPago.servicio;
}

class Producto {
  const Producto({
    required this.idProducto,
    required this.idServicio,
    required this.nombreServicio,
    required this.nombreProducto,
    required this.precio,
    required this.tipoFront,
    this.idCatTipoServicio,
    this.tipoReferencia,
    this.leyenda,
    this.logoUrl,
  });

  final int idProducto;
  final int idServicio;
  final String nombreServicio;
  final String nombreProducto;
  final double precio;
  final int tipoFront;
  final int? idCatTipoServicio;
  final String? tipoReferencia;
  final String? leyenda;
  final String? logoUrl;

  /// tipoFront 1 = recarga; 2 = pago de servicio.
  TipoPago get tipoPago => tipoFront == 1 ? TipoPago.recarga : TipoPago.servicio;

  /// En recargas, un precio mayor a cero es el monto fijo a cobrar.
  bool get precioFijo => tipoPago == TipoPago.recarga && precio > 0;

  factory Producto.desdeJson(Object? json) {
    final m = _mapa(json);
    return Producto(
      idProducto: _numero(m['idProducto']).toInt(),
      idServicio: _numero(m['idServicio']).toInt(),
      nombreServicio: ((m['nombreServicio'] as String?) ?? '').trim(),
      nombreProducto: ((m['nombreProducto'] as String?) ?? '').trim(),
      precio: _numero(m['precio']).toDouble(),
      tipoFront: _numero(m['tipoFront']).toInt(),
      idCatTipoServicio: m['idCatTipoServicio'] == null
          ? null
          : _numero(m['idCatTipoServicio']).toInt(),
      tipoReferencia: m['tipoReferencia'] as String?,
      leyenda: (m['leyenda'] as String?)?.trim(),
      logoUrl: m['logoUrl'] as String?,
    );
  }
}

/// Un proveedor (servicio) con todos sus productos.
class Proveedor {
  const Proveedor({
    required this.idServicio,
    required this.nombre,
    required this.tipoPago,
    required this.productos,
    this.logoUrl,
  });

  final int idServicio;
  final String nombre;
  final TipoPago tipoPago;
  final String? logoUrl;
  final List<Producto> productos;

  /// Agrupa los productos del catálogo por idServicio y los ordena por nombre.
  static List<Proveedor> agrupar(List<Producto> productos) {
    final porServicio = <int, List<Producto>>{};
    for (final p in productos) {
      porServicio.putIfAbsent(p.idServicio, () => []).add(p);
    }
    final lista = porServicio.entries.map((e) {
      final primero = e.value.first;
      final conLogo = e.value.where((p) => p.logoUrl != null);
      return Proveedor(
        idServicio: e.key,
        nombre: primero.nombreServicio.isEmpty
            ? 'Servicio ${e.key}'
            : primero.nombreServicio,
        tipoPago: primero.tipoPago,
        logoUrl: conLogo.isEmpty ? null : conLogo.first.logoUrl,
        productos: List.unmodifiable(e.value),
      );
    }).toList();
    lista.sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
    return lista;
  }
}

// ------------------------------------------------------------------- pagos

enum EstadoPago {
  pendienteConfirmacion('PENDIENTE_CONFIRMACION'),
  enProceso('EN_PROCESO'),
  completado('COMPLETADO'),
  fallido('FALLIDO'),
  enRevision('EN_REVISION'),
  rechazado('RECHAZADO'),
  expirado('EXPIRADO');

  const EstadoPago(this.valorApi);

  final String valorApi;

  static EstadoPago desdeApi(String? valor) {
    for (final e in EstadoPago.values) {
      if (e.valorApi == valor) return e;
    }
    return EstadoPago.enRevision;
  }

  /// Agrupación que ve el usuario: nunca se muestra como exitoso sin confirmación del servicio.
  ResultadoVisual get resultado => switch (this) {
        EstadoPago.completado => ResultadoVisual.exitoso,
        EstadoPago.fallido || EstadoPago.rechazado => ResultadoVisual.rechazado,
        EstadoPago.expirado => ResultadoVisual.expirado,
        _ => ResultadoVisual.pendiente,
      };
}

enum ResultadoVisual {
  exitoso('Exitoso'),
  rechazado('Rechazado'),
  pendiente('Pendiente de confirmar'),
  expirado('Expirado');

  const ResultadoVisual(this.etiqueta);

  final String etiqueta;
}

class BitacoraPago {
  const BitacoraPago({
    required this.estadoNuevo,
    required this.detalle,
    required this.fecha,
    this.estadoAnterior,
  });

  final EstadoPago? estadoAnterior;
  final EstadoPago estadoNuevo;
  final String detalle;
  final DateTime? fecha;

  factory BitacoraPago.desdeJson(Object? json) {
    final m = _mapa(json);
    return BitacoraPago(
      estadoAnterior: m['estadoAnterior'] == null
          ? null
          : EstadoPago.desdeApi(m['estadoAnterior'] as String?),
      estadoNuevo: EstadoPago.desdeApi(m['estadoNuevo'] as String?),
      detalle: (m['detalle'] as String?) ?? '',
      fecha: parsearFechaServidor(m['fechaRegistro'] as String?),
    );
  }
}

class Pago {
  const Pago({
    required this.pagoId,
    required this.tipoPago,
    required this.idServicio,
    required this.idProd,
    required this.nombreServicio,
    required this.nombreProducto,
    required this.monto,
    required this.estado,
    required this.numeroCuenta,
    required this.bitacora,
    this.telefono,
    this.referencia,
    this.trace,
    this.idTxProveedor,
    this.numAutorizacion,
    this.mensajeProveedor,
    this.pinProveedor,
    this.leyendaProveedor,
    this.codigoDemo,
    this.fechaCreacion,
    this.fechaConfirmacion,
    this.saldoDisponibleCuenta,
  });

  final int pagoId;
  final TipoPago tipoPago;
  final int idServicio;
  final int idProd;
  final String nombreServicio;
  final String nombreProducto;
  final double monto;
  final EstadoPago estado;
  final String numeroCuenta;
  final String? telefono;
  final String? referencia;
  final String? trace;
  final String? idTxProveedor;
  final String? numAutorizacion;
  final String? mensajeProveedor;
  final String? pinProveedor;
  final String? leyendaProveedor;

  /// Solo viene en modo demostración (el servidor aún no envía el código por correo/SMS).
  final String? codigoDemo;
  final DateTime? fechaCreacion;
  final DateTime? fechaConfirmacion;
  final double? saldoDisponibleCuenta;
  final List<BitacoraPago> bitacora;

  /// Ruta del logotipo del proveedor en la API (si no hay archivo, la app muestra un avatar).
  String get logoUrl => '/gestopago/logos/$idServicio';

  /// Destino del pago: teléfono (recarga) o referencia (servicio).
  String get destino => (tipoPago == TipoPago.recarga ? telefono : referencia) ?? '—';

  /// Folio que se muestra al usuario: el del proveedor y, si no existe, el trace propio.
  String get folio => idTxProveedor ?? numAutorizacion ?? trace ?? '#$pagoId';

  factory Pago.desdeJson(Object? json) {
    final m = _mapa(json);
    final bitacora = m['bitacora'];
    return Pago(
      pagoId: _numero(m['pagoId']).toInt(),
      tipoPago: TipoPago.desdeApi(m['tipoPago'] as String?),
      idServicio: _numero(m['idServicio']).toInt(),
      idProd: _numero(m['idProd']).toInt(),
      nombreServicio: (m['nombreServicio'] as String?) ?? '',
      nombreProducto: (m['nombreProducto'] as String?) ?? '',
      monto: _numero(m['monto']).toDouble(),
      estado: EstadoPago.desdeApi(m['estado'] as String?),
      numeroCuenta: (m['numeroCuenta'] as String?) ?? '',
      telefono: m['telefono'] as String?,
      referencia: m['referencia'] as String?,
      trace: m['trace'] as String?,
      idTxProveedor: m['idTxProveedor'] as String?,
      numAutorizacion: m['numAutorizacion'] as String?,
      mensajeProveedor: m['mensajeProveedor'] as String?,
      pinProveedor: m['pinProveedor'] as String?,
      leyendaProveedor: m['leyendaProveedor'] as String?,
      codigoDemo: m['codigoDemo'] as String?,
      fechaCreacion: parsearFechaServidor(m['fechaCreacion'] as String?),
      fechaConfirmacion: parsearFechaServidor(m['fechaConfirmacion'] as String?),
      saldoDisponibleCuenta: m['saldoDisponibleCuenta'] == null
          ? null
          : _numero(m['saldoDisponibleCuenta']).toDouble(),
      bitacora: bitacora is List
          ? bitacora.map(BitacoraPago.desdeJson).toList()
          : const [],
    );
  }
}

class ValidacionReferencia {
  const ValidacionReferencia({
    required this.valida,
    required this.nombreServicio,
    required this.nombreProducto,
    required this.monto,
    required this.saldoDisponible,
    this.referencia,
    this.telefono,
    this.leyenda,
  });

  final bool valida;
  final String nombreServicio;
  final String nombreProducto;
  final double monto;
  final double saldoDisponible;
  final String? referencia;
  final String? telefono;
  final String? leyenda;

  factory ValidacionReferencia.desdeJson(Object? json) {
    final m = _mapa(json);
    return ValidacionReferencia(
      valida: m['valida'] == true,
      nombreServicio: (m['nombreServicio'] as String?) ?? '',
      nombreProducto: (m['nombreProducto'] as String?) ?? '',
      monto: _numero(m['monto']).toDouble(),
      saldoDisponible: _numero(m['saldoDisponible']).toDouble(),
      referencia: m['referencia'] as String?,
      telefono: m['telefono'] as String?,
      leyenda: (m['leyenda'] as String?)?.trim(),
    );
  }
}
