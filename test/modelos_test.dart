import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_front/data/modelos.dart';

void main() {
  group('Producto y Proveedor', () {
    final productos = [
      Producto.desdeJson({
        'idProducto': 200, 'idServicio': 71, 'nombreServicio': 'Telcel',
        'nombreProducto': 'Telcel \$50', 'precio': '50.0', 'tipoFront': 1,
      }),
      Producto.desdeJson({
        'idProducto': 201, 'idServicio': 71, 'nombreServicio': 'Telcel',
        'nombreProducto': 'Telcel \$100', 'precio': '100.0', 'tipoFront': 1,
        'logoUrl': '/gestopago/logos/71',
      }),
      Producto.desdeJson({
        'idProducto': 300, 'idServicio': 76, 'nombreServicio': 'CFE',
        'nombreProducto': 'Recibo', 'precio': '0.0', 'tipoFront': 2,
        'leyenda': 'Número de servicio en tu recibo',
      }),
    ];

    test('recarga con precio mayor a cero es de monto fijo', () {
      expect(productos[0].precioFijo, isTrue);
      expect(productos[0].tipoPago, TipoPago.recarga);
    });

    test('servicio no es de monto fijo', () {
      expect(productos[2].precioFijo, isFalse);
      expect(productos[2].tipoPago, TipoPago.servicio);
    });

    test('agrupa por servicio, ordena por nombre y toma el logo disponible', () {
      final proveedores = Proveedor.agrupar(productos);
      expect(proveedores.map((p) => p.nombre), ['CFE', 'Telcel']);
      expect(proveedores[1].productos, hasLength(2));
      expect(proveedores[1].logoUrl, '/gestopago/logos/71');
      expect(proveedores[0].logoUrl, isNull);
    });
  });

  group('EstadoPago', () {
    test('solo COMPLETADO se muestra como exitoso', () {
      expect(EstadoPago.completado.resultado, ResultadoVisual.exitoso);
      expect(EstadoPago.fallido.resultado, ResultadoVisual.rechazado);
      expect(EstadoPago.rechazado.resultado, ResultadoVisual.rechazado);
      expect(EstadoPago.expirado.resultado, ResultadoVisual.expirado);
      expect(EstadoPago.enRevision.resultado, ResultadoVisual.pendiente);
      expect(EstadoPago.enProceso.resultado, ResultadoVisual.pendiente);
      expect(EstadoPago.pendienteConfirmacion.resultado, ResultadoVisual.pendiente);
    });

    test('un estado desconocido nunca cuenta como exitoso', () {
      expect(EstadoPago.desdeApi('ALGO_NUEVO').resultado, ResultadoVisual.pendiente);
    });
  });

  group('Pago.desdeJson', () {
    final pago = Pago.desdeJson({
      'pagoId': 7, 'tipoPago': 'SERVICIO', 'idServicio': 76, 'idProd': 300,
      'nombreServicio': 'CFE', 'nombreProducto': 'Recibo', 'monto': 350.5,
      'estado': 'COMPLETADO', 'numeroCuenta': '7904852077759512',
      'referencia': 'ABC123', 'idTxProveedor': 'TX99',
      'fechaCreacion': '2026/11/13 10:00:00',
      'bitacora': [
        {'estadoNuevo': 'PENDIENTE_CONFIRMACION', 'detalle': 'creado',
         'fechaRegistro': '2026/11/13 10:00:00'},
      ],
    });

    test('lee los campos principales', () {
      expect(pago.pagoId, 7);
      expect(pago.estado, EstadoPago.completado);
      expect(pago.destino, 'ABC123');
      expect(pago.folio, 'TX99');
      expect(pago.logoUrl, '/gestopago/logos/76');
      expect(pago.bitacora, hasLength(1));
    });

    test('el folio cae al trace o al id cuando falta el del proveedor', () {
      final sinFolio = Pago.desdeJson({
        'pagoId': 8, 'tipoPago': 'RECARGA', 'estado': 'EN_REVISION', 'trace': 'T123',
      });
      expect(sinFolio.folio, 'T123');
      expect(Pago.desdeJson({'pagoId': 9}).folio, '#9');
    });
  });

  group('PerfilCliente', () {
    test('primer nombre', () {
      final perfil = PerfilCliente.desdeJson({
        'clienteId': 1, 'nombreCompleto': 'Juana Jaqueline Camarillo',
        'saldoDisponible': 120.5,
      });
      expect(perfil.primerNombre, 'Juana');
      expect(perfil.saldoDisponible, 120.5);
      expect(PerfilCliente.desdeJson({}).primerNombre, 'Cliente');
    });
  });
}
