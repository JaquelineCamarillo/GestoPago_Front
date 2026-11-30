import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Monto en pesos con separador de miles: $1,234.50
String formatearMonto(num valor) {
  final negativo = valor < 0;
  final partes = valor.abs().toStringAsFixed(2).split('.');
  final entera = partes[0];
  final buffer = StringBuffer();
  for (var i = 0; i < entera.length; i++) {
    if (i > 0 && (entera.length - i) % 3 == 0) buffer.write(',');
    buffer.write(entera[i]);
  }
  return '${negativo ? '-' : ''}\$$buffer.${partes[1]}';
}

/// El servidor envía las fechas como "yyyy/MM/dd HH:mm:ss".
DateTime? parsearFechaServidor(String? texto) {
  if (texto == null || texto.isEmpty) return null;
  return DateTime.tryParse(texto.replaceAll('/', '-'));
}

String _dos(int n) => n.toString().padLeft(2, '0');

String formatearFecha(DateTime? fecha) {
  if (fecha == null) return '—';
  return '${_dos(fecha.day)}/${_dos(fecha.month)}/${fecha.year} '
      '${_dos(fecha.hour)}:${_dos(fecha.minute)}';
}

String formatearFechaCorta(DateTime? fecha) {
  if (fecha == null) return '—';
  const meses = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun',
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];
  return '${fecha.day} ${meses[fecha.month - 1]} ${fecha.year}';
}

/// "CFE Recibos" -> "CR"; "Telcel" -> "TE".
String iniciales(String nombre) {
  final palabras = nombre
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (palabras.isEmpty) return '?';
  if (palabras.length == 1) {
    final p = palabras.first;
    return p.substring(0, math.min(2, p.length)).toUpperCase();
  }
  return (palabras[0][0] + palabras[1][0]).toUpperCase();
}

/// Color estable para un nombre (para el avatar cuando no hay logotipo).
Color colorParaNombre(String nombre) {
  var hash = 0;
  for (final unidad in nombre.codeUnits) {
    hash = (hash * 31 + unidad) & 0x7fffffff;
  }
  return HSLColor.fromAHSL(1, (hash % 360).toDouble(), 0.55, 0.42).toColor();
}

/// Oculta parte de un número (cuenta, teléfono): 7904••••••••9512.
String enmascarar(String valor, {int inicio = 4, int fin = 4}) {
  if (valor.length <= inicio + fin) return valor;
  final ocultos = '•' * (valor.length - inicio - fin);
  return valor.substring(0, inicio) +
      ocultos +
      valor.substring(valor.length - fin);
}

/// Convierte detalles técnicos o crudos de bitácora en mensajes comprensibles y bancarios.
String formatearDetalleBitacora(String detalle) {
  final d = detalle.trim();
  if (d.contains('Solicitud de pago iniciada') || d.contains('trace=')) {
    return 'Solicitud de pago iniciada. Código de seguridad enviado al correo del titular.';
  }
  if (d.contains('Segunda verificacion exitosa') || d.contains('monto retenido') || d.contains('Verificación exitosa')) {
    return 'Verificación exitosa. Saldo reservado para procesar la transacción.';
  }
  if (d.contains('Sin confirmacion definitiva') ||
      d.contains('confirmTx.do') ||
      d.contains('EN_REVISION') ||
      d.contains('En espera de confirmación')) {
    return 'En espera de confirmación del proveedor. El sistema verificará el resultado automáticamente.';
  }
  if (d.contains('completado con exito') ||
      d.contains('completado con éxito') ||
      d.contains('cargo definitivo')) {
    return 'Pago aplicado exitosamente ante el proveedor.';
  }
  if (d.contains('rechazo la transaccion') ||
      d.contains('rechazada por el proveedor') ||
      d.contains('reembolsado') ||
      d.contains('reintegrado')) {
    return 'Operación declinada por el proveedor. El saldo fue reembolsado a tu cuenta.';
  }
  if (d.contains('Intento fallido de')) {
    return 'Código de seguridad incorrecto. Intenta nuevamente.';
  }
  if (d.contains('agotaron los') || d.contains('pago bloqueado') || d.contains('Límite de intentos')) {
    return 'Límite de intentos de seguridad alcanzado. Operación cancelada.';
  }

  // Limpieza genérica de posibles artefactos técnicos como (trace=...), (codigo=...), endpoints
  return d
      .replaceAll(RegExp(r'\(trace=[^)]+\);?\s*'), '')
      .replaceAll(RegExp(r'\(codigo=[^)]+\):?\s*'), '')
      .replaceAll(RegExp(r'\(aut=[^)]+\);?\s*'), '')
      .replaceAll(RegExp(r'para conciliacion con\s+\S+'), '')
      .trim();
}
