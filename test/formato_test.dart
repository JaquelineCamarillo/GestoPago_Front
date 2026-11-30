import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_front/core/formato.dart';

void main() {
  group('formatearMonto', () {
    test('agrega separador de miles y dos decimales', () {
      expect(formatearMonto(0), '\$0.00');
      expect(formatearMonto(5), '\$5.00');
      expect(formatearMonto(1234.5), '\$1,234.50');
      expect(formatearMonto(999999.99), '\$999,999.99');
      expect(formatearMonto(1000000), '\$1,000,000.00');
    });

    test('respeta el signo negativo', () {
      expect(formatearMonto(-1500.25), '-\$1,500.25');
    });
  });

  group('fechas', () {
    test('parsea el formato del servidor', () {
      final fecha = parsearFechaServidor('2026/11/13 19:05:30');
      expect(fecha, DateTime(2026, 11, 13, 19, 5, 30));
    });

    test('devuelve null con vacío o texto inválido', () {
      expect(parsearFechaServidor(null), isNull);
      expect(parsearFechaServidor(''), isNull);
      expect(parsearFechaServidor('no es fecha'), isNull);
    });

    test('formatea fecha larga y corta', () {
      final fecha = DateTime(2026, 3, 7, 9, 4);
      expect(formatearFecha(fecha), '07/03/2026 09:04');
      expect(formatearFechaCorta(fecha), '7 mar 2026');
      expect(formatearFecha(null), '—');
      expect(formatearFechaCorta(null), '—');
    });
  });

  group('iniciales y enmascarado', () {
    test('iniciales de uno o varios nombres', () {
      expect(iniciales('Telcel'), 'TE');
      expect(iniciales('CFE Recibos'), 'CR');
      expect(iniciales('  '), '?');
      expect(iniciales('A'), 'A');
    });

    test('color estable por nombre', () {
      expect(colorParaNombre('Telcel'), colorParaNombre('Telcel'));
    });

    test('enmascara números largos y deja los cortos', () {
      expect(enmascarar('7904852077759512'), '7904••••••••9512');
      expect(enmascarar('1234'), '1234');
    });
  });

  group('formatearDetalleBitacora', () {
    test('limpia trazas técnicas y códigos de error para el usuario', () {
      expect(
        formatearDetalleBitacora('Solicitud de pago iniciada (trace=HY7DNF3AZ08W); codigo de 6 digitos generado con vigencia de 5 minutos'),
        'Solicitud de pago iniciada. Código de seguridad enviado al correo del titular.',
      );
      expect(
        formatearDetalleBitacora('Sin confirmacion definitiva del proveedor (codigo=ERROR_RED): se mantiene la retencion y el pago pasa a EN_REVISION para conciliacion con confirmTx.do'),
        'En espera de confirmación del proveedor. El sistema verificará el resultado automáticamente.',
      );
    });
  });
}
