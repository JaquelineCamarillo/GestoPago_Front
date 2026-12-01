import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/formato.dart';
import '../../data/modelos.dart';

/// Servicio para generar e imprimir el comprobante oficial (Ticket) en PDF
/// y mostrar el modal interactivo con diseño bancario premium.
class TicketPdfService {
  /// Abre un modal emergente interactivo que muestra el Ticket Digital de la compra
  /// y permite imprimirlo o descargarlo en PDF.
  static void mostrarDialogoTicket(
    BuildContext context,
    Pago pago, {
    String? leyendaAlternativa,
  }) {
    final leyenda = (pago.leyendaProveedor != null && pago.leyendaProveedor!.trim().isNotEmpty)
        ? pago.leyendaProveedor!.trim()
        : ((leyendaAlternativa != null && leyendaAlternativa.trim().isNotEmpty)
            ? leyendaAlternativa.trim()
            : 'Conserva tu comprobante para cualquier duda o aclaración.');

    final numAut = (pago.numAutorizacion != null && pago.numAutorizacion!.isNotEmpty)
        ? pago.numAutorizacion!
        : '-1';

    final upc = pago.trace ?? pago.folio;
    final esExitosa = pago.estado == EstadoPago.completado;
    final esPendiente = pago.estado == EstadoPago.enRevision ||
        pago.estado == EstadoPago.pendienteConfirmacion;
    final esRechazada = !esExitosa && !esPendiente;

    final String textoEstado = esExitosa
        ? 'OPERACIÓN EXITOSA'
        : (esPendiente ? 'PENDIENTE DE CONFIRMAR' : 'OPERACIÓN RECHAZADA');

    final Color colorEstado = esExitosa
        ? const Color(0xFF10B981)
        : (esPendiente ? const Color(0xFFF59E0B) : const Color(0xFFEF4444));

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.receipt_long_rounded, color: Color(0xFF38BDF8), size: 24),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Comprobante Oficial de Pago',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF0B132B),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colorEstado.withValues(alpha: 0.4), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.4),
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
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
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
                  const SizedBox(height: 14),

                  // Badge de Estado
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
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
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: colorEstado,
                            letterSpacing: 0.5,
                          ),
                        ),
                        if (esRechazada) ...[
                          const SizedBox(height: 4),
                          Text(
                            pago.mensajeProveedor ??
                                'Transacción no autorizada por el proveedor. Saldo reintegrado.',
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
                  const SizedBox(height: 14),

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
                  const SizedBox(height: 14),

                  // Filas de detalle
                  _filaDetalleTicket('Fecha y Hora:', formatearFecha(pago.fechaConfirmacion ?? pago.fechaCreacion)),
                  _filaDetalleTicket('Servicio:', pago.nombreServicio),
                  if (pago.nombreProducto.isNotEmpty)
                    _filaDetalleTicket('Producto:', pago.nombreProducto),
                  _filaDetalleTicket('ID Servicio / Prod:', '${pago.idServicio} / ${pago.idProd}'),
                  _filaDetalleTicket('Destino / Ref:', pago.destino),
                  _filaDetalleTicket('Cuenta Débito:', enmascarar(pago.numeroCuenta)),
                  _filaDetalleTicket('No. Autorización:', numAut),
                  _filaDetalleTicket('Código Único (UPC):', upc),

                  if (leyenda.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(8),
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
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            leyenda,
                            style: const TextStyle(
                              fontSize: 9.5,
                              color: Color(0xFFCBD5E1),
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),

                  // Simulación Código de barras
                  Center(
                    child: Column(
                      children: [
                        Container(
                          height: 30,
                          width: 220,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.95),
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
                            fontSize: 8.5,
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
              imprimirComprobante(context, pago, leyendaAlternativa: leyenda);
            },
            icon: const Icon(Icons.picture_as_pdf_rounded),
            label: const Text('Descargar / Imprimir PDF'),
          ),
        ],
      ),
    );
  }

  static Widget _filaDetalleTicket(String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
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
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
  static Future<void> imprimirComprobante(
    BuildContext context,
    Pago pago, {
    String? leyendaAlternativa,
  }) async {
    final doc = pw.Document(
      title: 'Comprobante_GestoPago_${pago.trace ?? pago.pagoId}',
      author: 'GestoPago Servicios Digitales',
    );

    final esExitosa = pago.estado == EstadoPago.completado;
    final esPendiente = pago.estado == EstadoPago.enRevision ||
        pago.estado == EstadoPago.pendienteConfirmacion;
    final esRechazada = !esExitosa && !esPendiente;

    final String textoEstado = esExitosa
        ? 'OPERACIÓN EXITOSA'
        : (esPendiente ? 'OPERACIÓN EN REVISIÓN' : 'OPERACIÓN RECHAZADA');

    final PdfColor colorEstado = esExitosa
        ? PdfColor.fromHex('#10B981')
        : (esPendiente ? PdfColor.fromHex('#F59E0B') : PdfColor.fromHex('#EF4444'));

    final PdfColor fondoEstado = esExitosa
        ? PdfColor.fromHex('#ECFDF5')
        : (esPendiente ? PdfColor.fromHex('#FFFBEB') : PdfColor.fromHex('#FEF2F2'));

    final numAut = (pago.numAutorizacion != null && pago.numAutorizacion!.isNotEmpty)
        ? pago.numAutorizacion!
        : '-1';

    final upc = (pago.trace != null && pago.trace!.isNotEmpty)
        ? pago.trace!
        : 'GP${pago.pagoId}';

    final leyenda = (pago.leyendaProveedor != null && pago.leyendaProveedor!.trim().isNotEmpty)
        ? pago.leyendaProveedor!.trim()
        : ((leyendaAlternativa != null && leyendaAlternativa.trim().isNotEmpty)
            ? leyendaAlternativa.trim()
            : 'Conserva este comprobante para cualquier duda o aclaración.');

    final destino = pago.telefono ?? pago.referencia ?? 'N/A';
    final fechaStr = formatearFecha(pago.fechaConfirmacion ?? pago.fechaCreacion);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 36),
        build: (pw.Context ctx) {
          return pw.Container(
            padding: const pw.EdgeInsets.all(24),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColor.fromHex('#D1D5DB'), width: 1.5),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                // 1. Encabezado Oficial
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'GESTOPAGO SERVICIOS DIGITALES',
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromHex('#1E3A8A'),
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'COMPROBANTE OFICIAL DE OPERACIÓN',
                          style: pw.TextStyle(
                            fontSize: 11,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromHex('#4B5563'),
                          ),
                        ),
                      ],
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: pw.BoxDecoration(
                        color: PdfColor.fromHex('#EFF6FF'),
                        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                        border: pw.Border.all(color: PdfColor.fromHex('#BFDBFE')),
                      ),
                      child: pw.Text(
                        'FOLIO: $upc',
                        style: pw.TextStyle(
                          font: pw.Font.courierBold(),
                          fontSize: 10,
                          color: PdfColor.fromHex('#1D4ED8'),
                        ),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 16),
                pw.Divider(color: PdfColor.fromHex('#E5E7EB'), thickness: 1.2),
                pw.SizedBox(height: 12),

                // 2. Banner de Estado
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: pw.BoxDecoration(
                    color: fondoEstado,
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                    border: pw.Border.all(color: colorEstado, width: 1.2),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text(
                        textoEstado,
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: colorEstado,
                        ),
                      ),
                      if (esRechazada) ...[
                        pw.SizedBox(height: 6),
                        pw.Text(
                          'Motivo: ${pago.mensajeProveedor ?? "El proveedor rechazó la transacción. El saldo retenido fue reintegrado de inmediato a tu cuenta."}',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            fontSize: 10,
                            color: PdfColor.fromHex('#991B1B'),
                          ),
                        ),
                      ] else if (esPendiente) ...[
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Aviso: Transacción en proceso de validación. Tu saldo permanece retenido en resguardo hasta la conciliación automática.',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            fontSize: 10,
                            color: PdfColor.fromHex('#92400E'),
                          ),
                        ),
                      ] else ...[
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Operación confirmada y aplicada en tiempo real ante el proveedor.',
                          style: pw.TextStyle(
                            fontSize: 10,
                            color: PdfColor.fromHex('#065F46'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),

                // 3. Monto destacado
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(vertical: 14),
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromHex('#F8FAFC'),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                    border: pw.Border.all(color: PdfColor.fromHex('#E2E8F0')),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Text(
                        'MONTO TOTAL DE LA OPERACIÓN',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromHex('#64748B'),
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        '\$${pago.monto.toStringAsFixed(2)} MXN',
                        style: pw.TextStyle(
                          fontSize: 26,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromHex('#0F172A'),
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),

                // 4. Tabla de detalles estructurada
                _filaDetallePdf('Fecha y Hora:', fechaStr),
                _filaDetallePdf('Servicio:', pago.nombreServicio),
                _filaDetallePdf('Producto:', pago.nombreProducto),
                _filaDetallePdf('ID Servicio / ID Producto:', '${pago.idServicio} / ${pago.idProd}'),
                _filaDetallePdf('Destino / Referencia:', destino),
                _filaDetallePdf('Cuenta de Débito:', pago.numeroCuenta),
                _filaDetallePdf('Número de Autorización:', numAut),
                _filaDetallePdf('Código Único (UPC):', upc),

                pw.SizedBox(height: 16),
                pw.Divider(color: PdfColor.fromHex('#E5E7EB'), thickness: 1),
                pw.SizedBox(height: 10),

                // 5. Leyenda del proveedor
                if (leyenda.isNotEmpty) ...[
                  pw.Container(
                    padding: const pw.EdgeInsets.all(10),
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromHex('#F9FAFB'),
                      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                      border: pw.Border.all(color: PdfColor.fromHex('#E5E7EB')),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'LEYENDA Y CONDICIONES DEL SERVICIO:',
                          style: pw.TextStyle(
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromHex('#374151'),
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          leyenda,
                          style: pw.TextStyle(
                            fontSize: 8.5,
                            color: PdfColor.fromHex('#4B5563'),
                            lineSpacing: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 18),
                ],

                // 6. Código de Barras Oficial
                pw.Center(
                  child: pw.Column(
                    children: [
                      pw.BarcodeWidget(
                        barcode: pw.Barcode.code128(),
                        data: upc,
                        width: 220,
                        height: 42,
                        drawText: true,
                        textStyle: const pw.TextStyle(fontSize: 8),
                      ),
                      pw.SizedBox(height: 6),
                      pw.Text(
                        'CONSERVE ESTE TICKET COMO PRUEBA OFICIAL DE SU TRANSACCIÓN',
                        style: pw.TextStyle(
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromHex('#6B7280'),
                        ),
                      ),
                    ],
                  ),
                ),

                pw.Spacer(),

                // 7. Pie institucional
                pw.Divider(color: PdfColor.fromHex('#E5E7EB'), thickness: 0.8),
                pw.SizedBox(height: 6),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'GestoPago Servicios Digitales S.A. de C.V.',
                      style: pw.TextStyle(fontSize: 8, color: PdfColor.fromHex('#9CA3AF')),
                    ),
                    pw.Text(
                      'Atención a clientes: *111 o 800 099 0802',
                      style: pw.TextStyle(fontSize: 8, color: PdfColor.fromHex('#9CA3AF')),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => doc.save(),
      name: 'Comprobante_GestoPago_$upc.pdf',
    );
  }

  static pw.Widget _filaDetallePdf(String etiqueta, String valor) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            etiqueta,
            style: pw.TextStyle(
              fontSize: 9.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('#4B5563'),
            ),
          ),
          pw.Text(
            valor,
            style: pw.TextStyle(
              fontSize: 9.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('#111827'),
            ),
          ),
        ],
      ),
    );
  }
}
