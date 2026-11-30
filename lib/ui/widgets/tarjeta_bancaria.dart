import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/formato.dart';
import '../../data/modelos.dart';

/// Tarjeta bancaria digital fintech con estilo neón y efecto metálico/degradado.
class TarjetaBancaria extends StatefulWidget {
  const TarjetaBancaria({
    super.key,
    required this.perfil,
    this.onAbonar,
  });

  final PerfilCliente perfil;
  final VoidCallback? onAbonar;

  @override
  State<TarjetaBancaria> createState() => _TarjetaBancariaState();
}

class _TarjetaBancariaState extends State<TarjetaBancaria> {
  bool _ocultarNumero = true;

  String _formatearNumeroCuenta(String numero) {
    if (numero.isEmpty) return '••••  ••••  ••••  ••••';
    final limpio = numero.replaceAll(RegExp(r'\s+'), '');
    if (_ocultarNumero && limpio.length >= 4) {
      final ultimos = limpio.substring(limpio.length - 4);
      return '••••  ••••  ••••  $ultimos';
    }
    // Agrupar en bloques de 4
    final buffer = StringBuffer();
    for (int i = 0; i < limpio.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write('  ');
      buffer.write(limpio[i]);
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final perfil = widget.perfil;
    final esActiva = perfil.estatusCuenta.toUpperCase() == 'ACTIVA';

    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 460),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0052CC).withValues(alpha: 0.35),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.5),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            children: [
              // Fondo con degradado Midnight Obsidian / Deep Royal Blue / Electric Cyan
              Container(
                padding: const EdgeInsets.all(22),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF070B14),
                      Color(0xFF0D1B36),
                      Color(0xFF0A3A75),
                      Color(0xFF0265D2),
                    ],
                    stops: [0.0, 0.35, 0.75, 1.0],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Fila superior: Marca, Chip Contactless y Estatus
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  width: 1,
                                ),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.flash_on_rounded, color: Color(0xFF00D2FF), size: 16),
                                  SizedBox(width: 4),
                                  Text(
                                    'GESTOPAGO',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.contactless_rounded,
                              color: Colors.white70,
                              size: 22,
                            ),
                          ],
                        ),
                        // Badge de estatus
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: esActiva
                                ? const Color(0xFF00E676).withValues(alpha: 0.18)
                                : Colors.redAccent.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: esActiva ? const Color(0xFF00E676) : Colors.redAccent,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: esActiva ? const Color(0xFF00E676) : Colors.redAccent,
                                  boxShadow: [
                                    BoxShadow(
                                      color: esActiva
                                          ? const Color(0xFF00E676).withValues(alpha: 0.8)
                                          : Colors.redAccent,
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                perfil.estatusCuenta.toUpperCase(),
                                style: TextStyle(
                                  color: esActiva ? const Color(0xFF00E676) : Colors.redAccent,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // Chip EMV simulado y Saldo
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Chip metálico
                        Container(
                          width: 42,
                          height: 32,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFE5C07B), Color(0xFFD19A66), Color(0xFFB8860B)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(6),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 4,
                                offset: const Offset(1, 2),
                              ),
                            ],
                          ),
                          child: CustomPaint(
                            painter: _ChipLinesPainter(),
                          ),
                        ),
                        // Saldo
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'SALDO DISPONIBLE',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.65),
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.4,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formatearMonto(perfil.saldoDisponible),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Número de cuenta con botón para copiar y ocultar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            _formatearNumeroCuenta(perfil.numeroCuenta),
                            style: const TextStyle(
                              color: Color(0xFFE2E8F0),
                              fontFamily: 'monospace',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2.2,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            _ocultarNumero ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                            color: Colors.white70,
                            size: 18,
                          ),
                          tooltip: _ocultarNumero ? 'Mostrar número' : 'Ocultar número',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => setState(() => _ocultarNumero = !_ocultarNumero),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.copy_rounded, color: Colors.white70, size: 18),
                          tooltip: 'Copiar número de cuenta',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () async {
                            final scaffold = ScaffoldMessenger.of(context);
                            await Clipboard.setData(ClipboardData(text: perfil.numeroCuenta));
                            scaffold.showSnackBar(
                              const SnackBar(
                                content: Text('Número de cuenta copiado al portapapeles'),
                                duration: Duration(seconds: 2),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Titular y tipo de cuenta
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'TITULAR DE LA CUENTA',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.55),
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                perfil.nombreCompleto.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'DEBIT',
                            style: TextStyle(
                              color: Color(0xFF00D2FF),
                              fontWeight: FontWeight.w900,
                              fontSize: 10,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Brillo decorativo superior derecho
              Positioned(
                top: -30,
                right: -30,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF00D2FF).withValues(alpha: 0.28),
                        Colors.transparent,
                      ],
                    ),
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

/// Dibuja las líneas divisorias metálicas del chip SIM
class _ChipLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF8B6914).withValues(alpha: 0.7)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    // Línea horizontal media
    canvas.drawLine(Offset(0, size.height * 0.5), Offset(size.width, size.height * 0.5), paint);
    // Líneas verticales
    canvas.drawLine(Offset(size.width * 0.33, 0), Offset(size.width * 0.33, size.height), paint);
    canvas.drawLine(Offset(size.width * 0.66, 0), Offset(size.width * 0.66, size.height), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
