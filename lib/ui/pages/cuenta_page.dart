import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/app_config.dart';
import '../../core/formato.dart';
import '../../data/gestopago_api.dart';
import '../../state/auth_controller.dart';
import '../widgets/comunes.dart';
import '../widgets/tarjeta_bancaria.dart';

class CuentaPage extends StatelessWidget {
  const CuentaPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final perfil = auth.perfil;
    final tema = Theme.of(context);
    if (perfil == null) return const SizedBox.shrink();

    return ContenedorAncho(
      anchoMaximo: 640,
      child: ListView(
        padding: const EdgeInsets.only(top: 12, bottom: 40, left: 16, right: 16),
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mi Cuenta',
                    style: tema.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Gestiona tus fondos y credenciales de pago',
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: tema.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              IconButton.filledTonal(
                tooltip: 'Actualizar saldo',
                icon: const Icon(Icons.refresh_rounded, size: 20),
                onPressed: () async {
                  await auth.refrescarPerfil();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Saldo actualizado'),
                        duration: Duration(seconds: 1),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Tarjeta Digital Bancaria (Fintech)
          TarjetaBancaria(perfil: perfil),

          const SizedBox(height: 18),

          // Alerta si hay saldo retenido
          if (perfil.saldoRetenido > 0)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFB300).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFFB300).withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: Color(0xFFFFB300)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Tienes ${formatearMonto(perfil.saldoRetenido)} retenidos por pagos en validación con el proveedor.',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),

          // Acciones rápidas (Abonar saldo / Copiar cuenta)
          Row(
            children: [
              if (AppConfig.abonoDePruebaHabilitado) ...[
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0066FF),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () => _abonarPrueba(context),
                    icon: const Icon(Icons.add_card_rounded, size: 20),
                    label: const Text('Abonar saldo', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () async {
                    final mensajero = ScaffoldMessenger.of(context);
                    await Clipboard.setData(ClipboardData(text: perfil.numeroCuenta));
                    mensajero.showSnackBar(
                      const SnackBar(
                        content: Text('Número de cuenta copiado'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copiar cuenta', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Tarjeta de información del cliente
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00D2FF).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.person_rounded, color: Color(0xFF00D2FF), size: 20),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Datos del Titular',
                        style: tema.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilaDato(etiqueta: 'Nombre completo', valor: perfil.nombreCompleto),
                  FilaDato(etiqueta: 'Correo electrónico', valor: perfil.correoElectronico),
                  FilaDato(etiqueta: 'Número de cuenta', valor: perfil.numeroCuenta),
                  FilaDato(etiqueta: 'Estado de la cuenta', valor: perfil.estatusCuenta),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Tarjeta de seguridad de la sesión
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00E676).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.shield_rounded, color: Color(0xFF00E676), size: 20),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Seguridad y Sesión',
                        style: tema.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Tu sesión está protegida por cifrado AES y se cierra automáticamente tras 5 minutos de inactividad para resguardar tus fondos.',
                    style: TextStyle(fontSize: 13, height: 1.4),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 28),

          // Botón cerrar sesión
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.redAccent,
              side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.4), width: 1.2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            onPressed: () => context.read<AuthController>().cerrarSesion(),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Cerrar sesión', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Future<void> _abonarPrueba(BuildContext contexto) async {
    final auth = contexto.read<AuthController>();
    final api = contexto.read<GestoPagoApi>();
    final mensajero = ScaffoldMessenger.of(contexto);
    final cuenta = auth.perfil?.numeroCuenta;
    if (cuenta == null) return;

    final monto = await showDialog<double>(
      context: contexto,
      builder: (_) => const _DialogoAbono(),
    );
    if (monto == null) return;
    try {
      await api.abonarSaldoPrueba(cuenta, monto);
      await auth.refrescarPerfil();
      mensajero.showSnackBar(
        SnackBar(
          content: Text('Se abonaron ${formatearMonto(monto)} a tu cuenta con éxito'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on ApiException catch (e) {
      mensajero.showSnackBar(SnackBar(content: Text(e.mensaje)));
    }
  }
}

class _DialogoAbono extends StatefulWidget {
  const _DialogoAbono();

  @override
  State<_DialogoAbono> createState() => _DialogoAbonoState();
}

class _DialogoAbonoState extends State<_DialogoAbono> {
  final _monto = TextEditingController(text: '500');
  final _formulario = GlobalKey<FormState>();

  @override
  void dispose() {
    _monto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF0066FF)),
          SizedBox(width: 10),
          Text('Abonar saldo'),
        ],
      ),
      content: Form(
        key: _formulario,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ingresa el monto a depositar en tu cuenta de prueba:',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _monto,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              decoration: const InputDecoration(
                labelText: 'Monto',
                prefixText: '\$ ',
              ),
              validator: (v) {
                final texto = v?.trim() ?? '';
                if (!RegExp(r'^\d{1,6}(\.\d{1,2})?$').hasMatch(texto) ||
                    (double.tryParse(texto) ?? 0) < 0.01) {
                  return 'Escribe un monto válido';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            if (_formulario.currentState!.validate()) {
              Navigator.of(context).pop(double.parse(_monto.text.trim()));
            }
          },
          child: const Text('Abonar'),
        ),
      ],
    );
  }
}
