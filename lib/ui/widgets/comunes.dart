import 'package:flutter/material.dart';

import '../../core/app_config.dart';
import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../data/modelos.dart';

/// Centra el contenido con un ancho máximo (cómodo en escritorio, completo en móvil).
class ContenedorAncho extends StatelessWidget {
  const ContenedorAncho({
    super.key,
    required this.child,
    this.anchoMaximo = 1100,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });

  final Widget child;
  final double anchoMaximo;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: anchoMaximo),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Logotipo del proveedor desde la API; si no existe, avatar con iniciales y color propio.
class ProveedorLogo extends StatelessWidget {
  const ProveedorLogo({
    super.key,
    required this.nombre,
    this.logoUrl,
    this.tamano = 56,
  });

  final String nombre;
  final String? logoUrl;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final radio = BorderRadius.circular(tamano * 0.26);
    final avatar = Container(
      width: tamano,
      height: tamano,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colorParaNombre(nombre),
        borderRadius: radio,
      ),
      child: Text(
        iniciales(nombre),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: tamano * 0.34,
        ),
      ),
    );
    final ruta = logoUrl;
    if (ruta == null || ruta.isEmpty) return avatar;

    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: radio,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: const Color(0xFF00D2FF).withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: radio,
        child: Padding(
          padding: EdgeInsets.all(tamano * 0.1),
          child: Image.network(
            AppConfig.urlAbsoluta(ruta),
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => avatar,
            loadingBuilder: (contexto, hijo, progreso) =>
                progreso == null ? hijo : avatar,
          ),
        ),
      ),
    );
  }
}

/// Etiqueta de color con el estado visible del pago.
class EstadoChip extends StatelessWidget {
  const EstadoChip({super.key, required this.estado});

  final EstadoPago estado;

  @override
  Widget build(BuildContext context) {
    final resultado = estado.resultado;
    final color = colorResultado(resultado, Theme.of(context).colorScheme);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconoResultado(resultado), size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            resultado.etiqueta,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class EstadoVacio extends StatelessWidget {
  const EstadoVacio({
    super.key,
    required this.icono,
    required this.titulo,
    this.mensaje,
    this.accion,
  });

  final IconData icono;
  final String titulo;
  final String? mensaje;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 56, color: tema.colorScheme.outline),
            const SizedBox(height: 16),
            Text(titulo,
                style: tema.textTheme.titleMedium, textAlign: TextAlign.center),
            if (mensaje != null) ...[
              const SizedBox(height: 8),
              Text(
                mensaje!,
                style: tema.textTheme.bodyMedium
                    ?.copyWith(color: tema.colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ],
            if (accion != null) ...[const SizedBox(height: 20), accion!],
          ],
        ),
      ),
    );
  }
}

/// Mensaje de error (rojo) dentro de formularios y pantallas.
class BannerMensaje extends StatelessWidget {
  const BannerMensaje({
    super.key,
    required this.texto,
    this.icono = Icons.error_outline_rounded,
    this.esError = true,
  });

  final String texto;
  final IconData icono;
  final bool esError;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final fondo = esError ? esquema.errorContainer : esquema.secondaryContainer;
    final frente =
        esError ? esquema.onErrorContainer : esquema.onSecondaryContainer;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration:
          BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, color: frente, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(texto, style: TextStyle(color: frente))),
        ],
      ),
    );
  }
}

/// Fila "etiqueta ........ valor" para resúmenes y detalles.
class FilaDato extends StatelessWidget {
  const FilaDato({
    super.key,
    required this.etiqueta,
    required this.valor,
    this.destacado = false,
  });

  final String etiqueta;
  final String valor;
  final bool destacado;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(etiqueta,
                style: tema.textTheme.bodyMedium
                    ?.copyWith(color: tema.colorScheme.onSurfaceVariant)),
          ),
          Expanded(
            flex: 6,
            child: Text(
              valor,
              textAlign: TextAlign.end,
              style: (destacado
                      ? tema.textTheme.titleMedium
                      : tema.textTheme.bodyMedium)
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
