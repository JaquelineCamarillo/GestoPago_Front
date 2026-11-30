# GestoPago · Front (Flutter)

Plataforma de pagos de servicios y recargas. Una sola base de código para **escritorio (Windows)**, **Android** y **web**.
Consume la API del back (`proyecto-servicios`), que a su vez integra GestoPago/PuntoRed.

## Funcionalidades
- Inicio y cierre de sesión (la sesión vive solo en memoria y se cierra tras 5 min sin actividad).
- Catálogo dinámico de proveedores con logotipo, categoría y leyenda.
- Validación de referencia / teléfono antes de pagar (formato + servicio + monto + saldo).
- Resumen, confirmación explícita y código de 6 dígitos.
- Resultado diferenciado: **exitoso**, **rechazado** o **pendiente de confirmar** (nunca se muestra éxito sin confirmación del servicio).
- Historial del usuario con detalle, folio y bitácora de cada operación.

## Ejecutar
```bash
flutter pub get
flutter run -d windows --dart-define=API_BASE_URL=http://localhost:8081
flutter run -d chrome  --dart-define=API_BASE_URL=http://localhost:8081
# Android (emulador): el equipo anfitrión es 10.0.2.2
flutter run -d <emulador> --dart-define=API_BASE_URL=http://10.0.2.2:8081
```
Opcional (solo ambientes de pruebas): `--dart-define=ENABLE_TEST_TOPUP=true` muestra el botón *Abonar saldo de prueba*.

## Compilar (release)
```bash
flutter build web --release --dart-define=API_BASE_URL=https://TU-API.onrender.com
flutter build windows --release --obfuscate --split-debug-info=build/symbols --dart-define=API_BASE_URL=https://TU-API.onrender.com
flutter build apk --release --obfuscate --split-debug-info=build/symbols --dart-define=API_BASE_URL=https://TU-API.onrender.com
```
En web, `CORS_ALLOWED_ORIGINS` del back debe incluir el origen donde se publique el front.

## Pruebas y cobertura
```bash
flutter analyze
flutter test --coverage
```

## Arquitectura (por capas)
```
lib/
  core/    configuración, cliente HTTP, formato, tema
  data/    modelos (JSON) y GestoPagoApi (todas las llamadas al back)
  state/   controladores (Provider): sesión, catálogo, pago, historial
  ui/      páginas y widgets reutilizables (diseño responsivo)
```

## Seguridad
- Sin credenciales ni llaves en el código: la URL de la API se inyecta con `--dart-define`.
- El token de sesión nunca se guarda en disco, `localStorage` ni cookies.
- Web: sin source maps en release, `noindex`, política de contenido (CSP) y `no-referrer`.
- Nativo: compilar con `--obfuscate`.
- Nota: las peticiones a la API siempre son visibles en la pestaña *Network* del navegador (es inherente a cualquier cliente); lo importante es que viajen por HTTPS y no contengan secretos.
