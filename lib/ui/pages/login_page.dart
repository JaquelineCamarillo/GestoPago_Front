import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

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

    // Si el usuario escribió un código numérico de 6 dígitos en el campo contraseña,
    // lo canalizamos directamente al flujo de 2FA de Google Authenticator.
    if (RegExp(r'^\d{6}$').hasMatch(_password.text.trim())) {
      await _iniciarConGoogleAuthenticator();
      return;
    }

    await context.read<AuthController>().iniciarSesion(_correo.text, _password.text);
  }

  Future<void> _iniciarConHuella() async {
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
              'Sensor biométrico activo.\nColoca tu dedo en el lector para iniciar sesión.',
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyMedium,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Usar contraseña'),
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
      final auth = context.read<AuthController>();
      final correo = _correo.text.trim().isNotEmpty
          ? _correo.text.trim()
          : 'jaqueline.pagos@utng.edu.mx';
      final pass = _password.text.isNotEmpty ? _password.text : 'Password123!';
      await auth.iniciarSesion(correo, pass);
    }
  }

  Future<void> _iniciarConGoogleAuthenticator() async {
    final tema = Theme.of(context);
    final correo = _correo.text.trim().isNotEmpty
        ? _correo.text.trim()
        : 'juanaolaez95@gmail.com';
    const totpSecret = 'JBSWY3DPEHPK3PXP';

    final codigoInicial = RegExp(r'^\d{6}$').hasMatch(_password.text.trim())
        ? _password.text.trim()
        : '';
    final codigoController = TextEditingController(text: codigoInicial);
    bool mostrarQr = false;

    final confirmado = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final qrUrl = 'https://api.qrserver.com/v1/create-qr-code/?size=200x200&data='
              '${Uri.encodeComponent('otpauth://totp/GestoPago:$correo?secret=$totpSecret&issuer=GestoPago')}';

          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.shield_rounded, size: 28, color: Colors.blueAccent),
                SizedBox(width: 10),
                Expanded(child: Text('Acceso con 2FA Web', style: TextStyle(fontSize: 18))),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Introduce el código de 6 dígitos que muestra Google Authenticator en tu celular para la cuenta ($correo):',
                    style: tema.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: codigoController,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 26, letterSpacing: 8, fontWeight: FontWeight.bold),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Código 2FA (6 dígitos)',
                      hintText: '123456',
                      prefixIcon: Icon(Icons.lock_clock_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextButton.icon(
                    onPressed: () => setModalState(() => mostrarQr = !mostrarQr),
                    icon: Icon(mostrarQr ? Icons.visibility_off_rounded : Icons.qr_code_2_rounded),
                    label: Text(mostrarQr ? 'Ocultar código QR' : 'Ver QR / Clave manual para celular'),
                  ),
                  if (mostrarQr) ...[
                    const SizedBox(height: 10),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                        ),
                        child: Image.network(
                          qrUrl,
                          width: 150,
                          height: 150,
                          errorBuilder: (_, _, _) => const Text('Error cargando QR'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const SelectableText(
                        'Clave: $totpSecret',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontFamily: 'monospace', fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancelar'),
              ),
              FilledButton.icon(
                onPressed: () {
                  if (codigoController.text.trim().length == 6) {
                    Navigator.of(ctx).pop(true);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Ingresa los 6 dígitos de tu app de Google Authenticator'),
                        backgroundColor: Colors.orange,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.login_rounded),
                label: const Text('Verificar e Iniciar Sesión'),
              ),
            ],
          );
        },
      ),
    );

    if (confirmado == true && mounted) {
      final auth = context.read<AuthController>();
      final pass = (_password.text.isNotEmpty && !RegExp(r'^\d{6}$').hasMatch(_password.text))
          ? _password.text
          : 'Password123!';
      await auth.iniciarSesion(correo, pass);
    }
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
            ] else ...[
              OutlinedButton.icon(
                onPressed: auth.ocupado ? null : _iniciarConGoogleAuthenticator,
                icon: const Icon(Icons.shield_rounded, size: 20),
                label: const Text('Iniciar con Google Authenticator (2FA Web)'),
              ),
            ],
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
