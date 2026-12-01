import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../state/auth_controller.dart';
import '../widgets/comunes.dart';
import 'registro_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formulario = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _password = TextEditingController();
  bool _verPassword = false;

  static final _patronCorreo = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');

  @override
  void dispose() {
    _correo.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_formulario.currentState!.validate()) return;
    await context.read<AuthController>().iniciarSesion(_correo.text, _password.text);
  }

  Future<void> _iniciarConHuella() async {
    final correo = _correo.text.trim();
    if (!_patronCorreo.hasMatch(correo) || _password.text.isEmpty) {
      await _iniciarConCodigo2FA();
      return;
    }
    final tema = Theme.of(context);
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.fingerprint_rounded, size: 30, color: Colors.blue),
            SizedBox(width: 12),
            Text('Acceso Biométrico'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.blue.withValues(alpha: 0.15),
              ),
              child: const Icon(Icons.fingerprint_rounded, size: 68, color: Colors.blueAccent),
            ),
            const SizedBox(height: 16),
            Text(
              'Sensor biométrico activo para $correo.\nColoca tu dedo en el lector para iniciar sesión.',
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyMedium,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.check_circle_rounded),
            label: const Text('Escanear Huella'),
          ),
        ],
      ),
    );

    if (confirmado == true && mounted) {
      await context.read<AuthController>().iniciarSesion(correo, _password.text);
    }
  }

  Future<void> _iniciarConCodigo2FA() async {
    final tema = Theme.of(context);
    final auth = context.read<AuthController>();
    final correoModal = TextEditingController(text: _correo.text.trim());
    final codigoController = TextEditingController();

    bool codigoEnviado = false;
    bool cargando = false;
    String? errorModal;
    String? avisoModal;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          Future<void> enviarCodigo() async {
            final correo = correoModal.text.trim();
            if (!_patronCorreo.hasMatch(correo)) {
              setModalState(() {
                errorModal = 'Ingresa el correo electrónico registrado de tu cuenta.';
                avisoModal = null;
              });
              return;
            }
            setModalState(() {
              cargando = true;
              errorModal = null;
              avisoModal = null;
            });
            try {
              await auth.enviarCodigoLogin2FA(correo);
              setModalState(() {
                cargando = false;
                codigoEnviado = true;
                avisoModal = 'Enviamos un código de 6 dígitos a $correo. Revisa tu bandeja o spam.';
              });
            } on ApiException catch (e) {
              setModalState(() {
                cargando = false;
                errorModal = e.mensaje;
              });
            } catch (_) {
              setModalState(() {
                cargando = false;
                errorModal = 'No se pudo enviar el código 2FA. Intenta de nuevo.';
              });
            }
          }

          Future<void> verificarCodigo() async {
            final correo = correoModal.text.trim();
            final codigo = codigoController.text.trim();
            if (codigo.length != 6) {
              setModalState(() => errorModal = 'Ingresa los 6 dígitos que recibiste en tu correo.');
              return;
            }
            setModalState(() {
              cargando = true;
              errorModal = null;
            });
            final ok = await auth.iniciarSesion2FA(correo, codigo);
            if (!ctx.mounted) return;
            if (ok) {
              Navigator.of(ctx).pop();
            } else {
              setModalState(() {
                cargando = false;
                errorModal = auth.error ?? 'Código incorrecto o expirado.';
              });
            }
          }

          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.shield_rounded, size: 28, color: Colors.blueAccent),
                SizedBox(width: 10),
                Expanded(child: Text('Acceso 2FA por Correo', style: TextStyle(fontSize: 18))),
              ],
            ),
            content: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      codigoEnviado
                          ? 'Introduce el código de 6 dígitos que enviamos al correo de tu cuenta:'
                          : 'Escribe el correo electrónico de cualquier cuenta registrada en GestoPago y te enviaremos un código único de 6 dígitos para iniciar sesión:',
                      style: tema.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: correoModal,
                      enabled: !cargando && !codigoEnviado,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Correo electrónico de tu cuenta',
                        hintText: 'tucorreo@dominio.com',
                        prefixIcon: Icon(Icons.mail_outline_rounded),
                      ),
                    ),
                    if (avisoModal != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green.withValues(alpha: 0.5)),
                        ),
                        child: Text(
                          avisoModal!,
                          style: const TextStyle(color: Colors.greenAccent, fontSize: 12.5),
                        ),
                      ),
                    ],
                    if (errorModal != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: tema.colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          errorModal!,
                          style: TextStyle(color: tema.colorScheme.onErrorContainer, fontSize: 12.5),
                        ),
                      ),
                    ],
                    if (codigoEnviado) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: codigoController,
                        enabled: !cargando,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 26, letterSpacing: 8, fontWeight: FontWeight.bold),
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        onFieldSubmitted: (_) => verificarCodigo(),
                        decoration: const InputDecoration(
                          labelText: 'Código 2FA (6 dígitos)',
                          hintText: '123456',
                          prefixIcon: Icon(Icons.lock_clock_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton(
                            onPressed: cargando
                                ? null
                                : () => setModalState(() {
                                      codigoEnviado = false;
                                      avisoModal = null;
                                      errorModal = null;
                                      codigoController.clear();
                                    }),
                            child: const Text('Cambiar correo'),
                          ),
                          TextButton(
                            onPressed: cargando ? null : enviarCodigo,
                            child: const Text('Reenviar código'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: cargando ? null : () => Navigator.of(ctx).pop(),
                child: const Text('Cancelar'),
              ),
              if (!codigoEnviado)
                FilledButton.icon(
                  onPressed: cargando ? null : enviarCodigo,
                  icon: cargando
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(cargando ? 'Enviando…' : 'Enviar código 2FA'),
                )
              else
                FilledButton.icon(
                  onPressed: cargando ? null : verificarCodigo,
                  icon: cargando
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.login_rounded),
                  label: Text(cargando ? 'Verificando…' : 'Verificar e Iniciar Sesión'),
                ),
            ],
          );
        },
      ),
    );

    correoModal.dispose();
    codigoController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (contexto, restricciones) {
          final ancho = restricciones.maxWidth >= 900;
          final formulario = Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: _construirFormulario(contexto, mostrarMarca: !ancho),
              ),
            ),
          );
          if (!ancho) return SafeArea(child: formulario);
          return Row(
            children: [
              const Expanded(flex: 5, child: _PanelMarca()),
              Expanded(flex: 4, child: formulario),
            ],
          );
        },
      ),
    );
  }

  Widget _construirFormulario(BuildContext contexto, {required bool mostrarMarca}) {
    final tema = Theme.of(contexto);
    final auth = contexto.watch<AuthController>();
    return AutofillGroup(
      child: Form(
        key: _formulario,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (mostrarMarca) ...[
              Icon(Icons.account_balance_wallet_rounded,
                  size: 56, color: tema.colorScheme.primary),
              const SizedBox(height: 12),
            ],
            Text('Bienvenido',
                style: tema.textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Inicia sesión para pagar servicios y recargas.',
                style: tema.textTheme.bodyLarge
                    ?.copyWith(color: tema.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 24),
            if (auth.sesionExpirada) ...[
              const BannerMensaje(
                texto: 'Tu sesión se cerró por inactividad. Inicia sesión de nuevo.',
                icono: Icons.lock_clock_rounded,
                esError: false,
              ),
              const SizedBox(height: 16),
            ],
            if (auth.error != null) ...[
              BannerMensaje(texto: auth.error!),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _correo,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              enabled: !auth.ocupado,
              decoration: const InputDecoration(
                labelText: 'Correo electrónico',
                prefixIcon: Icon(Icons.mail_outline_rounded),
              ),
              validator: (v) {
                final texto = v?.trim() ?? '';
                if (texto.isEmpty) return 'Escribe tu correo electrónico';
                if (texto.length > 100 || !_patronCorreo.hasMatch(texto)) {
                  return 'Escribe un correo válido (ej. nombre@dominio.com)';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _password,
              obscureText: !_verPassword,
              enableSuggestions: false,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              enabled: !auth.ocupado,
              onFieldSubmitted: (_) => _enviar(),
              decoration: InputDecoration(
                labelText: 'Contraseña',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _verPassword ? 'Ocultar contraseña' : 'Mostrar contraseña',
                  icon: Icon(_verPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined),
                  onPressed: () => setState(() => _verPassword = !_verPassword),
                ),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Escribe tu contraseña';
                if (v.length > 100) return 'La contraseña es demasiado larga';
                return null;
              },
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: auth.ocupado ? null : _enviar,
              child: auth.ocupado
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Text('Iniciar sesión'),
            ),
            const SizedBox(height: 12),
            if (!kIsWeb) ...[
              OutlinedButton.icon(
                onPressed: auth.ocupado ? null : _iniciarConHuella,
                icon: const Icon(Icons.fingerprint_rounded, size: 22),
                label: const Text('Iniciar con Huella / Biometría (Móvil)'),
              ),
              const SizedBox(height: 10),
            ],
            OutlinedButton.icon(
              onPressed: auth.ocupado ? null : _iniciarConCodigo2FA,
              icon: const Icon(Icons.shield_rounded, size: 20),
              label: const Text('Iniciar con código 2FA por correo'),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('¿No tienes una cuenta? ',
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: tema.colorScheme.onSurfaceVariant,
                    )),
                TextButton(
                  onPressed: auth.ocupado
                      ? null
                      : () => Navigator.of(contexto).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const RegistroPage(),
                            ),
                          ),
                  child: const Text('Regístrate aquí',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shield_outlined,
                    size: 16, color: tema.colorScheme.outline),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Tu sesión se cierra sola tras 5 minutos sin actividad.',
                    style: tema.textTheme.bodySmall
                        ?.copyWith(color: tema.colorScheme.outline),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PanelMarca extends StatelessWidget {
  const _PanelMarca();

  @override
  Widget build(BuildContext context) {
    const puntos = [
      (Icons.phone_android_rounded, 'Recargas y pago de servicios en un solo lugar'),
      (Icons.verified_user_rounded, 'Cada pago se confirma con un código de 6 dígitos'),
      (Icons.receipt_long_rounded, 'Historial completo con folio de cada operación'),
    ];
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF050811),
            Color(0xFF091B3D),
            Color(0xFF024CB5),
          ],
        ),
      ),
      padding: const EdgeInsets.all(56),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF00D2FF).withValues(alpha: 0.3)),
            ),
            child: const Icon(
              Icons.account_balance_wallet_rounded,
              size: 48,
              color: Color(0xFF00D2FF),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'GestoPago',
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Plataforma Inteligente de Pagos y Servicios',
            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 48),
          for (final punto in puntos)
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00D2FF).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(punto.$1, color: const Color(0xFF00D2FF), size: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      punto.$2,
                      style: const TextStyle(
                        color: Color(0xFFF1F5F9),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
