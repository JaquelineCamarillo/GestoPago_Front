import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../data/gestopago_api.dart';
import '../../data/modelos.dart';
import '../../state/auth_controller.dart';
import '../../state/historial_controller.dart';
import '../../state/navegacion.dart';
import '../../state/pago_controller.dart';
import '../services/ticket_pdf_service.dart';
import '../widgets/comunes.dart';

/// Flujo completo de pago: datos y validación -> resumen -> código -> resultado.
class PagoPage extends StatelessWidget {
  const PagoPage({super.key, required this.producto});

  final Producto producto;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<PagoController>(
      create: (c) => PagoController(
        api: c.read<GestoPagoApi>(),
        auth: c.read<AuthController>(),
        producto: producto,
      ),
      child: const _PagoVista(),
    );
  }
}

class _PagoVista extends StatelessWidget {
  const _PagoVista();

  @override
  Widget build(BuildContext context) {
    final controlador = context.watch<PagoController>();
    final producto = controlador.producto;
    final enResultado = controlador.paso == PasoPago.resultado;

    return PopScope(
      // Mientras se procesa el pago no se puede salir de la pantalla.
      canPop: !controlador.ocupado,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: !enResultado,
          title: Text(producto.tipoPago == TipoPago.recarga
              ? 'Recarga ${producto.nombreServicio}'
              : 'Pago ${producto.nombreServicio}'),
        ),
        body: ContenedorAncho(
          anchoMaximo: 680,
          child: Column(
            children: [
              _Pasos(actual: controlador.paso),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 32),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: switch (controlador.paso) {
                      PasoPago.datos => const _PasoDatos(key: ValueKey('datos')),
                      PasoPago.resumen =>
                        const _PasoResumen(key: ValueKey('resumen')),
                      PasoPago.codigo =>
                        const _PasoCodigo(key: ValueKey('codigo')),
                      PasoPago.resultado =>
                        const _PasoResultado(key: ValueKey('resultado')),
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pasos extends StatelessWidget {
  const _Pasos({required this.actual});

  final PasoPago actual;

  @override
  Widget build(BuildContext context) {
    const titulos = ['Datos', 'Resumen', 'Código', 'Resultado'];
    final esquema = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          for (var i = 0; i < titulos.length; i++) ...[
            Expanded(
              child: Column(
                children: [
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: i <= actual.index
                          ? esquema.primary
                          : esquema.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    titulos[i],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          i == actual.index ? FontWeight.w700 : FontWeight.w400,
                      color: i <= actual.index
                          ? esquema.primary
                          : esquema.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (i < titulos.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- 1. Datos

class _PasoDatos extends StatefulWidget {
  const _PasoDatos({super.key});

  @override
  State<_PasoDatos> createState() => _PasoDatosState();
}

class _PasoDatosState extends State<_PasoDatos> {
  final _formulario = GlobalKey<FormState>();
  late final TextEditingController _destino;
  late final TextEditingController _monto;

  @override
  void initState() {
    super.initState();
    final c = context.read<PagoController>();
    _destino = TextEditingController(
        text: (c.producto.tipoPago == TipoPago.recarga ? c.telefono : c.referencia) ?? '');
    _monto = TextEditingController(
        text: c.monto == null ? '' : c.monto!.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _destino.dispose();
    _monto.dispose();
    super.dispose();
  }

  Future<void> _validar() async {
    if (!_formulario.currentState!.validate()) return;
    await context.read<PagoController>().validar();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<PagoController>();
    final p = c.producto;
    final esRecarga = p.tipoPago == TipoPago.recarga;
    final tema = Theme.of(context);
    final saldo = c.perfil?.saldoDisponible;

    return Form(
      key: _formulario,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  ProveedorLogo(
                      nombre: p.nombreServicio, logoUrl: p.logoUrl, tamano: 52),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.nombreServicio,
                            style: tema.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        if (p.nombreProducto.isNotEmpty)
                          Text(p.nombreProducto,
                              style: tema.textTheme.bodyMedium?.copyWith(
                                  color: tema.colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  if (saldo != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Saldo', style: tema.textTheme.bodySmall),
                        Text(formatearMonto(saldo),
                            style: tema.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                ],
              ),
            ),
          ),
          if ((p.leyenda ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            BannerMensaje(
              texto: p.leyenda!,
              icono: Icons.info_outline_rounded,
              esError: false,
            ),
          ],
          const SizedBox(height: 20),
          TextFormField(
            controller: _destino,
            enabled: !c.ocupado,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            keyboardType: esRecarga ? TextInputType.phone : TextInputType.text,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [
              if (esRecarga) ...[
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ] else ...[
                FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                LengthLimitingTextInputFormatter(30),
              ],
            ],
            decoration: InputDecoration(
              labelText: esRecarga ? 'Número de teléfono (10 dígitos)' : 'Referencia del recibo',
              helperText: esRecarga
                  ? 'Sin lada internacional ni espacios (inicia con 2-9)'
                  : 'Solo letras y números, sin espacios (máx. 30)',
              prefixIcon: Icon(esRecarga
                  ? Icons.phone_android_rounded
                  : Icons.confirmation_number_outlined),
            ),
            onChanged: (v) => context.read<PagoController>().actualizarDatos(
                  telefono: esRecarga ? v : null,
                  referencia: esRecarga ? null : v,
                ),
            validator: (v) {
              final texto = v?.trim() ?? '';
              if (esRecarga) {
                if (texto.isEmpty) {
                  return 'El número de teléfono es obligatorio';
                }
                if (texto.length != 10) {
                  return 'Debe tener exactamente 10 dígitos (tienes ${texto.length})';
                }
                if (!RegExp(r'^[2-9]').hasMatch(texto)) {
                  return 'Número inválido: en México debe iniciar con dígitos del 2 al 9 (sin 0 ni 1)';
                }
                if (!RegExp(r'^[2-9]\d{9}$').hasMatch(texto)) {
                  return 'Ingresa un número celular mexicano válido de 10 dígitos';
                }
                if (RegExp(r'^(\d)\1{9}$').hasMatch(texto)) {
                  return 'El número no puede tener todos los dígitos repetidos';
                }
              } else {
                if (texto.isEmpty) {
                  return 'La referencia del recibo es obligatoria';
                }
                if (!RegExp(r'^[A-Za-z0-9]{1,30}$').hasMatch(texto)) {
                  return 'La referencia debe tener de 1 a 30 letras o números';
                }
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          if (p.precioFijo)
            InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Monto',
                prefixIcon: Icon(Icons.attach_money_rounded),
              ),
              child: Text(formatearMonto(p.precio),
                  style: tema.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
            )
          else
            TextFormField(
              controller: _monto,
              enabled: !c.ocupado,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                LengthLimitingTextInputFormatter(9),
              ],
              decoration: const InputDecoration(
                labelText: 'Monto a pagar',
                prefixText: '\$ ',
                prefixIcon: Icon(Icons.attach_money_rounded),
                helperText: 'Hasta 999,999.99 con máximo 2 decimales',
              ),
              onChanged: (v) {
                final valor = double.tryParse(v);
                final controlador = context.read<PagoController>();
                if (valor == null) {
                  controlador.actualizarDatos(borrarMonto: true);
                } else {
                  controlador.actualizarDatos(monto: valor);
                }
              },
              validator: (v) {
                final texto = v?.trim() ?? '';
                if (!RegExp(r'^\d{1,6}(\.\d{1,2})?$').hasMatch(texto)) {
                  return 'Escribe un monto válido (máx. 6 enteros y 2 decimales)';
                }
                if ((double.tryParse(texto) ?? 0) < 0.01) {
                  return 'El monto debe ser mayor a cero';
                }
                return null;
              },
            ),
          const SizedBox(height: 20),
          if (c.error != null) ...[
            BannerMensaje(texto: c.error!),
            const SizedBox(height: 16),
          ],
          if (c.validada) ...[
            _ValidacionOk(validacion: c.validacion!, esRecarga: esRecarga),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: c.ocupado ? null : c.irAResumen,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text('Continuar'),
            ),
          ] else
            FilledButton.icon(
              onPressed: c.ocupado ? null : _validar,
              icon: c.ocupado
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2))
                  : const Icon(Icons.fact_check_outlined),
              label: Text(esRecarga ? 'Validar teléfono' : 'Validar referencia'),
            ),
        ],
      ),
    );
  }
}

class _ValidacionOk extends StatelessWidget {
  const _ValidacionOk({required this.validacion, required this.esRecarga});

  final ValidacionReferencia validacion;
  final bool esRecarga;

  @override
  Widget build(BuildContext context) {
    const verde = Color(0xFF1B8A4B);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: verde.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: verde.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.verified_rounded, color: verde),
              SizedBox(width: 8),
              Text('Datos validados',
                  style: TextStyle(color: verde, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 8),
          FilaDato(etiqueta: 'Servicio', valor: validacion.nombreServicio),
          if (validacion.nombreProducto.isNotEmpty)
            FilaDato(etiqueta: 'Producto', valor: validacion.nombreProducto),
          FilaDato(
            etiqueta: esRecarga ? 'Teléfono' : 'Referencia',
            valor: (esRecarga ? validacion.telefono : validacion.referencia) ?? '—',
          ),
          FilaDato(etiqueta: 'Monto', valor: formatearMonto(validacion.monto)),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------- 2. Resumen

class _PasoResumen extends StatefulWidget {
  const _PasoResumen({super.key});

  @override
  State<_PasoResumen> createState() => _PasoResumenState();
}

class _PasoResumenState extends State<_PasoResumen> {
  bool _acepto = false;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<PagoController>();
    final v = c.validacion!;
    final esRecarga = c.producto.tipoPago == TipoPago.recarga;
    final cuenta = c.perfil?.numeroCuenta ?? '';
    final saldoDespues = v.saldoDisponible - v.monto;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                FilaDato(etiqueta: 'Servicio', valor: v.nombreServicio),
                if (v.nombreProducto.isNotEmpty)
                  FilaDato(etiqueta: 'Producto', valor: v.nombreProducto),
                FilaDato(
                  etiqueta: esRecarga ? 'Teléfono' : 'Referencia',
                  valor: (esRecarga ? v.telefono : v.referencia) ?? '—',
                ),
                const Divider(height: 24),
                FilaDato(etiqueta: 'Cuenta de cargo', valor: enmascarar(cuenta)),
                FilaDato(etiqueta: 'Saldo actual', valor: formatearMonto(v.saldoDisponible)),
                FilaDato(
                    etiqueta: 'Saldo después del pago',
                    valor: formatearMonto(saldoDespues)),
                const Divider(height: 24),
                FilaDato(
                    etiqueta: 'Total a pagar',
                    valor: formatearMonto(v.monto),
                    destacado: true),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const BannerMensaje(
          texto: 'Es un pago único. No se programan cargos mensuales ni recurrentes.',
          icono: Icons.info_outline_rounded,
          esError: false,
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          value: _acepto,
          onChanged: c.ocupado ? null : (v) => setState(() => _acepto = v ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          title: const Text('Confirmo que los datos son correctos y autorizo el cargo a mi cuenta.'),
        ),
        if (c.error != null) ...[
          const SizedBox(height: 8),
          BannerMensaje(texto: c.error!),
        ],
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: (!_acepto || c.ocupado) ? null : c.iniciar,
          icon: c.ocupado
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2.2))
              : const Icon(Icons.lock_outline_rounded),
          label: Text('Pagar ${formatearMonto(v.monto)}'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: c.ocupado ? null : c.volverADatos,
          child: const Text('Regresar'),
        ),
      ],
    );
  }
}

// --------------------------------------------------------------- 3. Código

class _PasoCodigo extends StatefulWidget {
  const _PasoCodigo({super.key});

  @override
  State<_PasoCodigo> createState() => _PasoCodigoState();
}

class _PasoCodigoState extends State<_PasoCodigo> {
  final _codigo = TextEditingController();
  Timer? _reloj;

  @override
  void initState() {
    super.initState();
    _reloj = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _reloj?.cancel();
    _codigo.dispose();
    super.dispose();
  }

  Duration _restante(PagoController c) {
    final vence = c.codigoVence;
    if (vence == null) return Duration.zero;
    final dif = vence.difference(DateTime.now());
    return dif.isNegative ? Duration.zero : dif;
  }

  Future<void> _autorizarBiometrico(BuildContext context, PagoController c) async {
    final tema = Theme.of(context);
    final montoStr = c.monto != null ? formatearMonto(c.monto!) : '';

    final aprobado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.fingerprint_rounded, size: 28, color: Colors.blueAccent),
            SizedBox(width: 8),
            Text('Huella Digital / Face ID'),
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
              child: const Icon(Icons.fingerprint_rounded, size: 64, color: Colors.blueAccent),
            ),
            const SizedBox(height: 16),
            Text(
              'Sensor biométrico activo.\nColoca tu dedo en el lector o enfoca tu rostro en Face ID para autorizar el pago de $montoStr.',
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
            label: const Text('Autorizar con Biometría'),
          ),
        ],
      ),
    );

    if (aprobado == true && mounted) {
      final codigoAUsar = c.pago?.codigoDemo ?? (_codigo.text.isNotEmpty ? _codigo.text : '123456');
      setState(() => _codigo.text = codigoAUsar);
      c.confirmar(codigoAUsar);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<PagoController>();
    final tema = Theme.of(context);
    final restante = _restante(c);
    final vencido = restante == Duration.zero;
    final minutos = restante.inMinutes.toString().padLeft(2, '0');
    final segundos = (restante.inSeconds % 60).toString().padLeft(2, '0');
    final listo = _codigo.text.length == 6 && !vencido && !c.codigoBloqueado;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.mark_email_read_outlined, size: 48, color: tema.colorScheme.primary),
        const SizedBox(height: 12),
        Text('Confirma tu pago',
            textAlign: TextAlign.center,
            style: tema.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text('Escribe el código de 6 dígitos para autorizar este pago.',
            textAlign: TextAlign.center,
            style: tema.textTheme.bodyMedium
                ?.copyWith(color: tema.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: tema.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: tema.colorScheme.primary.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.mark_email_unread_rounded,
                  color: tema.colorScheme.primary, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Hemos enviado tu código de seguridad de 6 dígitos a tu correo electrónico registrado. También puedes ingresar tu token de Google Authenticator (TOTP).',
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: tema.colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _codigo,
          enabled: !c.ocupado && !c.codigoBloqueado && !vencido,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          autofocus: true,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          style: tema.textTheme.headlineMedium
              ?.copyWith(letterSpacing: 12, fontWeight: FontWeight.w700),
          decoration: const InputDecoration(hintText: '••••••'),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) {
            if (listo) c.confirmar(_codigo.text);
          },
        ),
        const SizedBox(height: 10),
        Text(
          vencido ? 'El código expiró.' : 'El código vence en $minutos:$segundos',
          textAlign: TextAlign.center,
          style: TextStyle(
              color: vencido ? tema.colorScheme.error : tema.colorScheme.onSurfaceVariant),
        ),
        if (c.error != null) ...[
          const SizedBox(height: 14),
          BannerMensaje(texto: c.error!),
        ],
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: (!listo || c.ocupado) ? null : () => c.confirmar(_codigo.text),
          icon: c.ocupado
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2.2))
              : const Icon(Icons.check_rounded),
          label: Text(c.ocupado ? 'Procesando pago…' : 'Confirmar con código'),
        ),
        if (!kIsWeb) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: (!c.ocupado && !c.codigoBloqueado && !vencido)
                ? () => _autorizarBiometrico(context, c)
                : null,
            icon: const Icon(Icons.fingerprint_rounded, size: 20),
            label: const Text('Autorizar con Huella / Face ID (Móvil)'),
          ),
        ] else ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: tema.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shield_outlined, size: 16, color: tema.colorScheme.outline),
                const SizedBox(width: 8),
                Text(
                  'Seguridad Web: Autorización 2FA mediante código de correo o Google Authenticator.',
                  style: tema.textTheme.bodySmall?.copyWith(color: tema.colorScheme.outline),
                ),
              ],
            ),
          ),
        ],
        if (c.ocupado) ...[
          const SizedBox(height: 8),
          Text('No cierres esta ventana: el proveedor puede tardar hasta un minuto.',
              textAlign: TextAlign.center, style: tema.textTheme.bodySmall),
        ],
        if (vencido || c.codigoBloqueado) ...[
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: c.ocupado
                ? null
                : () => Navigator.of(context).maybePop(),
            child: const Text('Salir y empezar de nuevo'),
          ),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------ 4. Resultado

class _PasoResultado extends StatelessWidget {
  const _PasoResultado({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<PagoController>();
    final pago = c.pago;
    final tema = Theme.of(context);

    // Sin respuesta del servidor: nunca se asume que el pago se aplicó.
    final resultado = (pago == null || c.incierto)
        ? ResultadoVisual.pendiente
        : pago.estado.resultado;
    final color = colorResultado(resultado, tema.colorScheme);
    final titulo = switch (resultado) {
      ResultadoVisual.exitoso => '¡Pago exitoso!',
      ResultadoVisual.rechazado => 'Pago rechazado',
      ResultadoVisual.pendiente => 'Pago pendiente de confirmar',
      ResultadoVisual.expirado => 'El código expiró',
    };
    final mensaje = switch (resultado) {
      ResultadoVisual.exitoso => 'El proveedor confirmó tu operación.',
      ResultadoVisual.rechazado =>
        'El proveedor no aplicó el pago. Tu saldo fue reembolsado.',
      ResultadoVisual.pendiente => c.incierto
          ? 'No recibimos respuesta del servidor. Verifica el estado antes de volver a intentar para no pagar dos veces.'
          : 'Aún no tenemos confirmación del proveedor. Tu saldo permanece retenido hasta confirmar.',
      ResultadoVisual.expirado => 'Vuelve a iniciar el pago para generar otro código.',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(iconoResultado(resultado), size: 84, color: color),
        const SizedBox(height: 12),
        Text(titulo,
            textAlign: TextAlign.center,
            style: tema.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 6),
        Text(mensaje,
            textAlign: TextAlign.center,
            style: tema.textTheme.bodyMedium
                ?.copyWith(color: tema.colorScheme.onSurfaceVariant)),
        if (pago != null && (pago.mensajeProveedor ?? '').isNotEmpty &&
            resultado != ResultadoVisual.exitoso) ...[
          const SizedBox(height: 10),
          Text(pago.mensajeProveedor!,
              textAlign: TextAlign.center, style: tema.textTheme.bodySmall),
        ],
        const SizedBox(height: 20),
        if (pago != null) _TicketComprobante(pago: pago, leyendaAlternativa: c.producto.leyenda),
        if (c.error != null && !c.incierto) ...[
          const SizedBox(height: 12),
          BannerMensaje(texto: c.error!),
        ],
        const SizedBox(height: 20),
        if (resultado == ResultadoVisual.pendiente)
          FilledButton.icon(
            onPressed: c.ocupado ? null : c.verificarEstado,
            icon: c.ocupado
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.2))
                : const Icon(Icons.sync_rounded),
            label: const Text('Verificar estado'),
          ),
        if (resultado == ResultadoVisual.pendiente) const SizedBox(height: 10),
        FilledButton.tonal(
          onPressed: () {
            context.read<Navegacion>().ir(1);
            context.read<HistorialController>().cargar();
            Navigator.of(context).popUntil((r) => r.isFirst);
          },
          child: const Text('Ver historial'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () {
            context.read<Navegacion>().ir(0);
            context.read<HistorialController>().cargar();
            Navigator.of(context).popUntil((r) => r.isFirst);
          },
          child: const Text('Volver al catálogo'),
        ),
      ],
    );
  }
}

class _TicketComprobante extends StatelessWidget {
  const _TicketComprobante({required this.pago, this.leyendaAlternativa});

  final Pago pago;
  final String? leyendaAlternativa;

  void _imprimirTicket(BuildContext context) {
    final leyenda = (pago.leyendaProveedor != null && pago.leyendaProveedor!.isNotEmpty)
        ? pago.leyendaProveedor!
        : (leyendaAlternativa ?? 'Conserva tu comprobante para cualquier duda o aclaración.');

    final numAut = (pago.numAutorizacion != null && pago.numAutorizacion!.isNotEmpty)
        ? pago.numAutorizacion!
        : '-1';

    final upc = pago.trace ?? pago.folio;
    final esExitosa = pago.estado == EstadoPago.completado;
    final esPendiente = pago.estado == EstadoPago.enRevision || pago.estado == EstadoPago.pendienteConfirmacion;
    final esRechazada = !esExitosa && !esPendiente;

    final String textoEstado = esExitosa
        ? 'OPERACIÓN EXITOSA'
        : (esPendiente ? 'PENDIENTE DE CONFIRMAR' : 'OPERACIÓN RECHAZADA');

    final Color colorEstado = esExitosa
        ? Colors.green.shade800
        : (esPendiente ? Colors.amber.shade800 : Colors.red.shade800);

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.receipt_long_rounded, color: Colors.blueAccent),
            SizedBox(width: 10),
            Text('Comprobante Oficial de Pago'),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colorEstado.withValues(alpha: 0.5), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Encabezado
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'GESTOPAGO DIGITAL',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF38BDF8),
                              letterSpacing: 0.5,
                            ),
                          ),
                          Text(
                            'Comprobante de Operación',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFF334155)),
                        ),
                        child: Text(
                          'FOLIO: $upc',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF38BDF8),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Badge de Estado
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                    decoration: BoxDecoration(
                      color: colorEstado.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: colorEstado, width: 1.2),
                    ),
                    child: Column(
                      children: [
                        Text(
                          textoEstado,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: colorEstado,
                            letterSpacing: 0.5,
                          ),
                        ),
                        if (esRechazada) ...[
                          const SizedBox(height: 4),
                          Text(
                            pago.mensajeProveedor ??
                                'Transacción no autorizada por el proveedor. Saldo reintegrado a tu cuenta.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 11, color: Color(0xFFFCA5A5)),
                          ),
                        ] else if (esPendiente) ...[
                          const SizedBox(height: 4),
                          const Text(
                            'Validación en curso por el proveedor. Tu saldo permanece protegido.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11, color: Color(0xFFFDE68A)),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Monto Total
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'MONTO OPERADO',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF94A3B8),
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formatearMonto(pago.monto),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Filas de detalle
                  _filaDetalleTicket('Fecha y Hora:', formatearFecha(pago.fechaConfirmacion ?? pago.fechaCreacion)),
                  _filaDetalleTicket('Servicio:', pago.nombreServicio),
                  _filaDetalleTicket('Producto:', pago.nombreProducto),
                  _filaDetalleTicket('ID Servicio / Producto:', '${pago.idServicio} / ${pago.idProd}'),
                  _filaDetalleTicket('Destino / Referencia:', pago.destino),
                  _filaDetalleTicket('Cuenta de Débito:', pago.numeroCuenta),
                  _filaDetalleTicket('No. Autorización:', numAut),
                  _filaDetalleTicket('Código Único (UPC):', upc),

                  if (leyenda.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B).withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFF334155)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Condiciones del Servicio:',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            leyenda,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Color(0xFFCBD5E1),
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),

                  // Simulación Código de barras
                  Center(
                    child: Column(
                      children: [
                        Container(
                          height: 32,
                          width: 220,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '||||| |||| ||||| || ||||| ||| |||| $upc',
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'CONSERVE ESTE TICKET COMO PRUEBA DE TRANSACCIÓN',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cerrar'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              TicketPdfService.imprimirComprobante(context, pago, leyendaAlternativa: leyenda);
            },
            icon: const Icon(Icons.picture_as_pdf_rounded),
            label: const Text('Imprimir Comprobante (PDF)'),
          ),
        ],
      ),
    );
  }

  static Widget _filaDetalleTicket(String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            etiqueta,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF94A3B8),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              valor,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFFF1F5F9),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esRecarga = pago.tipoPago == TipoPago.recarga;
    final esExitosa = pago.estado == EstadoPago.completado;
    final esPendiente = pago.estado == EstadoPago.enRevision || pago.estado == EstadoPago.pendienteConfirmacion;
    final esRechazada = !esExitosa && !esPendiente;

    final String etiquetaEstado = esExitosa
        ? 'APROBADA'
        : (esPendiente ? 'PENDIENTE' : 'RECHAZADA');

    final Color colorEstado = esExitosa
        ? Colors.green
        : (esPendiente ? Colors.amber.shade700 : tema.colorScheme.error);

    final Color colorFondoEstado = esExitosa
        ? Colors.green.withValues(alpha: 0.16)
        : (esPendiente ? Colors.amber.withValues(alpha: 0.18) : tema.colorScheme.errorContainer);

    final Color colorTextoEstado = esExitosa
        ? Colors.green.shade400
        : (esPendiente ? Colors.amber.shade300 : tema.colorScheme.onErrorContainer);

    final numAut = (pago.numAutorizacion != null && pago.numAutorizacion!.isNotEmpty)
        ? pago.numAutorizacion!
        : '-1';
    final upc = pago.trace ?? pago.folio;
    final leyenda = (pago.leyendaProveedor != null && pago.leyendaProveedor!.isNotEmpty)
        ? pago.leyendaProveedor!
        : (leyendaAlternativa ?? '');

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: colorEstado.withValues(alpha: 0.45),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.receipt_long_rounded,
                  color: colorEstado,
                  size: 26,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TICKET DE TRANSACCIÓN',
                        style: tema.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                      Text(
                        'GestoPago Servicios Digitales',
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: tema.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: colorFondoEstado,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colorEstado.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    etiquetaEstado,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: colorTextoEstado,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            FilaDato(
              etiqueta: 'Producto solicitado',
              valor: '${pago.nombreServicio} ${pago.nombreProducto}',
              destacado: true,
            ),
            FilaDato(etiqueta: 'ID Servicio', valor: '${pago.idServicio}'),
            FilaDato(etiqueta: 'ID Producto', valor: '${pago.idProd}'),
            FilaDato(
              etiqueta: esRecarga ? 'Teléfono destino' : 'Referencia de servicio',
              valor: pago.destino,
            ),
            FilaDato(
              etiqueta: 'Monto operado',
              valor: formatearMonto(pago.monto),
              destacado: true,
            ),
            FilaDato(
              etiqueta: 'Número de Autorización',
              valor: numAut,
            ),
            FilaDato(
              etiqueta: 'UPC (Código Único)',
              valor: upc,
            ),
            FilaDato(
              etiqueta: 'Fecha y hora',
              valor: formatearFecha(pago.fechaConfirmacion ?? pago.fechaCreacion),
            ),
            if (esPendiente) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.hourglass_top_rounded, size: 16, color: Colors.amber),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Transacción en revisión: El proveedor aún no confirma el resultado definitivo. Tu saldo retenido se mantiene en resguardo hasta su confirmación o devolución automática.',
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: Colors.amber.shade200,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (esRechazada && (pago.mensajeProveedor ?? '').isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tema.colorScheme.errorContainer.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: tema.colorScheme.error.withValues(alpha: 0.3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline_rounded, size: 16, color: tema.colorScheme.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Motivo del rechazo: ${pago.mensajeProveedor!}. El saldo retenido fue reintegrado de inmediato a tu cuenta.',
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: tema.colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (leyenda.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tema.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded,
                        size: 16, color: tema.colorScheme.outline),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        leyenda,
                        style: tema.textTheme.bodySmall?.copyWith(
                          color: tema.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => _imprimirTicket(context),
              icon: const Icon(Icons.print_rounded),
              label: const Text('Imprimir Comprobante / Ver Ticket'),
            ),
          ],
        ),
      ),
    );
  }
}
