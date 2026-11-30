import 'package:flutter/material.dart' show BuildContext;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/formato.dart';
import '../../data/modelos.dart';

/// Servicio para generar e imprimir el comprobante oficial (Ticket) en PDF
/// con diseño bancario premium para operaciones Exitosas, en Revisión y Rechazadas.
class TicketPdfService {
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

    final leyenda = (pago.leyendaProveedor != null && pago.leyendaProveedor!.isNotEmpty)
        ? pago.leyendaProveedor!
        : (leyendaAlternativa ?? 'Conserva este comprobante para cualquier duda o aclaración.');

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
