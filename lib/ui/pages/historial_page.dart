import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../data/modelos.dart';
import '../../state/catalogo_controller.dart' show CatalogoController, EstadoCarga;
import '../../state/historial_controller.dart';
import '../services/ticket_pdf_service.dart';
import '../widgets/comunes.dart';

class HistorialPage extends StatelessWidget {
  const HistorialPage({super.key});

  @override
  Widget build(BuildContext context) {
    final historial = context.watch<HistorialController>();
    final tema = Theme.of(context);

    return ContenedorAncho(
      anchoMaximo: 860,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text('Historial de pagos',
                    style: tema.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ),
              IconButton(
                tooltip: 'Actualizar',
                onPressed: historial.estado == EstadoCarga.cargando
                    ? null
                    : historial.cargar,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ChoiceChip(
                label: const Text('Todos'),
                selected: historial.filtro == null,
                onSelected: (_) => historial.filtrar(null),
              ),
              for (final r in [
                ResultadoVisual.exitoso,
                ResultadoVisual.pendiente,
                ResultadoVisual.rechazado,
              ])
                ChoiceChip(
                  label: Text(r.etiqueta),
                  selected: historial.filtro == r,
                  onSelected: (_) => historial.filtrar(r),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(child: _contenido(context, historial)),
        ],
      ),
    );
  }

  Widget _contenido(BuildContext contexto, HistorialController historial) {
    switch (historial.estado) {
      case EstadoCarga.inicial:
        return EstadoVacio(
          icono: Icons.receipt_long_outlined,
          titulo: 'Consulta tus pagos',
          accion: FilledButton(
            onPressed: historial.cargar,
            child: const Text('Cargar historial'),
          ),
        );
      case EstadoCarga.cargando:
        return const Center(child: CircularProgressIndicator());
      case EstadoCarga.error:
        return EstadoVacio(
          icono: Icons.cloud_off_rounded,
          titulo: 'No se pudo cargar el historial',
          mensaje: historial.error,
          accion: FilledButton.icon(
            onPressed: historial.cargar,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Reintentar'),
          ),
        );
      case EstadoCarga.listo:
        final pagos = historial.visibles;
        if (pagos.isEmpty) {
          return const EstadoVacio(
            icono: Icons.inbox_outlined,
            titulo: 'Aún no hay pagos',
            mensaje: 'Cuando realices un pago aparecerá aquí con su folio.',
          );
        }
        return RefreshIndicator(
          onRefresh: historial.cargar,
          child: ListView.separated(
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: pagos.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, i) => _TarjetaPago(pago: pagos[i]),
          ),
        );
    }
  }
}

class _TarjetaPago extends StatelessWidget {
  const _TarjetaPago({required this.pago});

  final Pago pago;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    final resultado = pago.estado.resultado;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => mostrarDetallePago(context, pago),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ProveedorLogo(
                  nombre: pago.nombreServicio, logoUrl: pago.logoUrl, tamano: 46),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pago.nombreServicio,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tema.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                      '${pago.tipoPago == TipoPago.recarga ? 'Tel.' : 'Ref.'} ${pago.destino}'
                      ' · ${formatearFechaCorta(pago.fechaCreacion)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.bodySmall
                          ?.copyWith(color: esquema.onSurfaceVariant),
                    ),
                    const SizedBox(height: 6),
                    EstadoChip(estado: pago.estado),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatearMonto(pago.monto),
                    style: tema.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: resultado == ResultadoVisual.rechazado ||
                              resultado == ResultadoVisual.expirado
                          ? esquema.outline
                          : null,
                      decoration: resultado == ResultadoVisual.rechazado
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: esquema.outline),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void mostrarDetallePago(BuildContext contexto, Pago pago) {
  showModalBottomSheet<void>(
    context: contexto,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 640),
    showDragHandle: true,
    builder: (_) => ChangeNotifierProvider<HistorialController>.value(
      value: contexto.read<HistorialController>(),
      child: _DetallePago(pago: pago),
    ),
  );
}

class _DetallePago extends StatefulWidget {
  const _DetallePago({required this.pago});

  final Pago pago;

  @override
  State<_DetallePago> createState() => _DetallePagoState();
}

class _DetallePagoState extends State<_DetallePago> {
  late Pago _pago = widget.pago;
  bool _verificando = false;
  String? _error;

  Future<void> _verificar() async {
    setState(() {
      _verificando = true;
      _error = null;
    });
    try {
      final actualizado = await context.read<HistorialController>().verificar(_pago);
      if (actualizado != null && mounted) setState(() => _pago = actualizado);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.mensaje);
    } finally {
      if (mounted) setState(() => _verificando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final pago = _pago;
    final resultado = pago.estado.resultado;
    final color = colorResultado(resultado, tema.colorScheme);
    final esRecarga = pago.tipoPago == TipoPago.recarga;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ProveedorLogo(
                  nombre: pago.nombreServicio, logoUrl: pago.logoUrl, tamano: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pago.nombreServicio,
                        style: tema.textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    if (pago.nombreProducto.isNotEmpty)
                      Text(pago.nombreProducto, style: tema.textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(iconoResultado(resultado), color: color),
              const SizedBox(width: 8),
              Text(resultado.etiqueta,
                  style: tema.textTheme.titleMedium
                      ?.copyWith(color: color, fontWeight: FontWeight.w700)),
              const Spacer(),
              Text(formatearMonto(pago.monto),
                  style: tema.textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800)),
            ],
          ),
          const Divider(height: 28),
          FilaDato(etiqueta: esRecarga ? 'Teléfono' : 'Referencia', valor: pago.destino),
          FilaDato(etiqueta: 'Folio', valor: pago.folio),
          if ((pago.numAutorizacion ?? '').isNotEmpty)
            FilaDato(etiqueta: 'Autorización', valor: pago.numAutorizacion!),
          FilaDato(etiqueta: 'Cuenta', valor: enmascarar(pago.numeroCuenta)),
          FilaDato(etiqueta: 'Creado', valor: formatearFecha(pago.fechaCreacion)),
          if (pago.fechaConfirmacion != null)
            FilaDato(etiqueta: 'Confirmado', valor: formatearFecha(pago.fechaConfirmacion)),
          if ((pago.mensajeProveedor ?? '').isNotEmpty)
            FilaDato(etiqueta: 'Estado proveedor', valor: pago.mensajeProveedor!),
          if ((pago.pinProveedor ?? '').isNotEmpty)
            FilaDato(etiqueta: 'PIN', valor: pago.pinProveedor!),
          if ((pago.leyendaProveedor ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(pago.leyendaProveedor!, style: tema.textTheme.bodySmall),
            ),
          if (pago.bitacora.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text('Seguimiento',
                style: tema.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final b in pago.bitacora)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6, right: 10),
                      child: Icon(Icons.circle,
                          size: 8,
                          color: colorResultado(b.estadoNuevo.resultado, tema.colorScheme)),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(formatearDetalleBitacora(b.detalle), style: tema.textTheme.bodySmall),
                          Text(formatearFecha(b.fecha),
                              style: tema.textTheme.labelSmall?.copyWith(
                                  color: tema.colorScheme.outline)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    final leyendaCat = context
                        .read<CatalogoController>()
                        .leyendaDeProducto(pago.idServicio, pago.idProd);
                    TicketPdfService.mostrarDialogoTicket(
                      context,
                      pago,
                      leyendaAlternativa: leyendaCat,
                    );
                  },
                  icon: const Icon(Icons.receipt_long_rounded),
                  label: const Text('Ver Ticket'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    final leyendaCat = context
                        .read<CatalogoController>()
                        .leyendaDeProducto(pago.idServicio, pago.idProd);
                    TicketPdfService.imprimirComprobante(
                      context,
                      pago,
                      leyendaAlternativa: leyendaCat,
                    );
                  },
                  icon: const Icon(Icons.picture_as_pdf_rounded),
                  label: const Text('Descargar PDF'),
                ),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            BannerMensaje(texto: _error!),
          ],
          if (resultado == ResultadoVisual.pendiente &&
              pago.estado != EstadoPago.pendienteConfirmacion) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _verificando ? null : _verificar,
              icon: _verificando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2))
                  : const Icon(Icons.sync_rounded),
              label: const Text('Verificar estado'),
            ),
          ],
        ],
      ),
    );
  }
}
