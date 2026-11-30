import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_front/core/api_client.dart';

void main() {
  group('ApiClient.interpretar', () {
    test('devuelve "datos" cuando codigo es 0', () {
      final datos = ApiClient.interpretar(
        200,
        '{"codigo":0,"mensaje":"ok","datos":{"a":1}}',
      );
      expect(datos, {'a': 1});
    });

    test('acepta 201 y respuestas sin datos', () {
      expect(ApiClient.interpretar(201, '{"codigo":0,"mensaje":"ok"}'), isNull);
    });

    test('lanza ApiException con el mensaje del servidor', () {
      expect(
        () => ApiClient.interpretar(
            404, '{"codigo":404,"mensaje":"No existe un cliente"}'),
        throwsA(isA<ApiException>()
            .having((e) => e.mensaje, 'mensaje', 'No existe un cliente')
            .having((e) => e.statusCode, 'statusCode', 404)
            .having((e) => e.sesionExpirada, 'sesionExpirada', isFalse)),
      );
    });

    test('conserva "datos" del error (pago rechazado o en revisión)', () {
      try {
        ApiClient.interpretar(
            422, '{"codigo":422,"mensaje":"Rechazado","datos":{"estado":"FALLIDO"}}');
        fail('debió lanzar ApiException');
      } on ApiException catch (e) {
        expect(e.datos, {'estado': 'FALLIDO'});
      }
    });

    test('marca la sesión expirada solo con 401 de sesión', () {
      expect(
        () => ApiClient.interpretar(401,
            '{"codigo":401,"mensaje":"La sesion expiro por inactividad. Inicie sesion nuevamente"}'),
        throwsA(isA<ApiException>()
            .having((e) => e.sesionExpirada, 'sesionExpirada', isTrue)),
      );
      expect(
        () => ApiClient.interpretar(401,
            '{"codigo":401,"mensaje":"Codigo de confirmacion incorrecto"}'),
        throwsA(isA<ApiException>()
            .having((e) => e.sesionExpirada, 'sesionExpirada', isFalse)),
      );
    });

    test('usa un mensaje genérico con cuerpo vacío o no JSON', () {
      expect(
        () => ApiClient.interpretar(500, '<html>error</html>'),
        throwsA(isA<ApiException>()
            .having((e) => e.mensaje, 'mensaje', contains('500'))),
      );
    });

    test('un codigo distinto de 0 es error aunque el HTTP sea 200', () {
      expect(
        () => ApiClient.interpretar(200, '{"codigo":5,"mensaje":"fallo"}'),
        throwsA(isA<ApiException>()),
      );
    });
  });
}
