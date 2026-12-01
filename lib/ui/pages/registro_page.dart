import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../state/auth_controller.dart';
import '../widgets/comunes.dart';

/// Formulario de registro de cliente estructurado en 4 pasos (Wizard)
/// con barra de progreso superior y validaciones visuales en tiempo real.
class RegistroPage extends StatefulWidget {
  const RegistroPage({super.key});

  @override
  State<RegistroPage> createState() => _RegistroPageState();
}

class _RegistroPageState extends State<RegistroPage> {
  int _pasoActual = 0;
  final int _totalPasos = 4;

  final _formKeyPaso0 = GlobalKey<FormState>();
  final _formKeyPaso1 = GlobalKey<FormState>();
  final _formKeyPaso2 = GlobalKey<FormState>();
  final _formKeyPaso3 = GlobalKey<FormState>();

  // Paso 0: Datos Personales
  final _nombre = TextEditingController();
  final _segundoNombre = TextEditingController();
  final _apellidoPaterno = TextEditingController();
  final _apellidoMaterno = TextEditingController();
  DateTime? _fechaNacimiento;
  String _sexo = 'M';
  final _curp = TextEditingController();
  final _rfc = TextEditingController();

  // Paso 1: Contacto y Seguridad (Verificación real por correo electrónico)
  final _correo = TextEditingController();
  final _telefono = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _verPassword = false;
  final _codigoCorreo = TextEditingController();
  bool _correoVerificado = false;
  String? _correoVerificadoValor;
  bool _codigoEnviado = false;
  bool _enviandoCodigoCorreo = false;
  bool _verificandoCodigoCorreo = false;
  String? _errorCodigoCorreo;

  // Paso 2: Perfil Laboral y Socioeconómico
  static const List<String> _profesiones = [
    'Ama de casa / Labores del hogar',
    'Comerciante / Negocio propio / Ventas',
    'Oficios y servicios (Mecánica, Carpintería, etc.)',
    'Agricultor / Ganadero / Campo',
    'Empleado general / Operativo',
    'Estudiante',
    'Jubilado / Pensionado',
    'Ingeniero / Tecnología y Sistemas',
    'Licenciado / Administración y Leyes',
    'Médico / Ciencias de la Salud',
    'Docente / Profesor / Educación',
    'Contador / Finanzas',
    'Trabajador independiente / Freelance',
    'Otro / Sin especificar',
  ];
  String _profesionSeleccionada = _profesiones.first;

  static const Map<String, double> _rangosSueldo = {
    r'$1,000 a $5,000 MXN': 3500.0,
    r'$5,000 a $10,000 MXN': 7500.0,
    r'$10,000 a $20,000 MXN': 15000.0,
    r'$20,000 a $35,000 MXN': 27500.0,
    r'$35,000 a $50,000 MXN': 42500.0,
    r'Más de $50,000 MXN': 60000.0,
  };
  String _rangoSueldoSeleccionado = r'$10,000 a $20,000 MXN';
  final _empresa = TextEditingController(text: 'Particular');

  // Paso 3: Domicilio con API SEPOMEX
  final _cp = TextEditingController();
  final _estado = TextEditingController(text: 'Guanajuato');
  final _municipio = TextEditingController();
  final _colonia = TextEditingController();
  final _calle = TextEditingController();
  final _numExt = TextEditingController();
  final _numInt = TextEditingController();

  bool _buscandoCp = false;
  String? _mensajeCp;
  List<String> _coloniasDisponibles = [];
  String? _coloniaSeleccionada;
  bool _coloniaManual = false;

  bool _intentoPaso0 = false;
  bool _intentoPaso1 = false;
  bool _intentoPaso2 = false;
  bool _intentoPaso3 = false;

  final _correoFocus = FocusNode();
  final _rfcFocus = FocusNode();
  final _curpFocus = FocusNode();

  String? _correoYaRegistrado;
  String? _rfcYaRegistrado;
  String? _curpYaRegistrado;
  bool _validandoPaso = false;

  bool _enviando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _correoFocus.addListener(() {
      if (!_correoFocus.hasFocus) {
        _verificarCorreoDuplicado();
      }
    });
    _rfcFocus.addListener(() {
      if (!_rfcFocus.hasFocus) {
        _verificarRfcDuplicado();
      }
    });
    _curpFocus.addListener(() {
      if (!_curpFocus.hasFocus) {
        _verificarCurpDuplicado();
      }
    });
  }

  Future<void> _verificarCorreoDuplicado() async {
    final t = _correo.text.trim();
    if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$').hasMatch(t)) return;
    final existe = await context.read<AuthController>().verificarDuplicado(correo: t);
    if (existe && mounted) {
      setState(() {
        _correoYaRegistrado = t;
        _error = 'Ya existe un cliente registrado con el correo: $t';
      });
      _formKeyPaso1.currentState?.validate();
    }
  }

  Future<void> _verificarRfcDuplicado() async {
    final t = _rfc.text.trim().toUpperCase();
    if (t.length != 13) return;
    final existe = await context.read<AuthController>().verificarDuplicado(rfc: t);
    if (existe && mounted) {
      setState(() {
        _rfcYaRegistrado = t;
        _error = 'Ya existe un cliente registrado con el RFC: $t';
      });
      _formKeyPaso0.currentState?.validate();
    }
  }

  Future<void> _verificarCurpDuplicado() async {
    final t = _curp.text.trim().toUpperCase();
    if (t.length != 18) return;
    final existe = await context.read<AuthController>().verificarDuplicado(curp: t);
    if (existe && mounted) {
      setState(() {
        _curpYaRegistrado = t;
        _error = 'Ya existe un cliente registrado con la CURP: $t';
      });
      _formKeyPaso0.currentState?.validate();
    }
  }

  @override
  void dispose() {
    _correoFocus.dispose();
    _rfcFocus.dispose();
    _curpFocus.dispose();
    _nombre.dispose();
    _segundoNombre.dispose();
    _apellidoPaterno.dispose();
    _apellidoMaterno.dispose();
    _curp.dispose();
    _rfc.dispose();
    _correo.dispose();
    _telefono.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    _codigoCorreo.dispose();
    _empresa.dispose();
    _cp.dispose();
    _estado.dispose();
    _municipio.dispose();
    _colonia.dispose();
    _calle.dispose();
    _numExt.dispose();
    _numInt.dispose();
    super.dispose();
  }

  // Consulta API oficial de Correos de México (SEPOMEX) con contingencia independiente
  Future<void> _consultarCodigoPostal(String cp) async {
    final limpio = cp.trim();
    if (limpio.length != 5) return;

    setState(() {
      _buscandoCp = true;
      _mensajeCp = 'Consultando catálogo SEPOMEX…';
      _error = null;
    });

    try {
      // 1. Fuente principal: API SEPOMEX (con per_page=100 y 12s de espera por arranque en frío)
      try {
        final url = Uri.parse('https://sepomex.kurenn.dev/api/v1/zip_codes?zip_code=$limpio&per_page=100');
        final resp = await http.get(url).timeout(const Duration(seconds: 12));

        if (resp.statusCode == 200) {
          final decoded = jsonDecode(resp.body);
          if (decoded is Map && decoded['zip_codes'] is List && (decoded['zip_codes'] as List).isNotEmpty) {
            final lista = decoded['zip_codes'] as List;
            final primerItem = lista.first as Map;
            final estado = (primerItem['d_estado'] as String?)?.trim() ?? '';
            final municipio = (primerItem['d_mnpio'] as String?)?.trim() ?? '';

            final colonias = lista
                .map((x) => (x['d_asenta'] as String?)?.trim() ?? '')
                .where((s) => s.isNotEmpty)
                .toSet()
                .toList()
              ..sort();

            if (mounted) {
              setState(() {
                if (estado.isNotEmpty) _estado.text = estado;
                if (municipio.isNotEmpty) _municipio.text = municipio;
                _coloniasDisponibles = colonias;
                if (colonias.isNotEmpty) {
                  _coloniaSeleccionada = colonias.first;
                  _colonia.text = colonias.first;
                  _coloniaManual = false;
                }
                _mensajeCp = '✓ Catálogo SEPOMEX cargado (${colonias.length} colonia${colonias.length == 1 ? '' : 's'})';
              });
              return;
            }
          }
        }
      } catch (_) {
        // Continúa automáticamente al respaldo de Zippopotam
      }

      // 2. Respaldo independiente: Zippopotam México
      try {
        final urlZip = Uri.parse('https://api.zippopotam.us/mx/$limpio');
        final respZip = await http.get(urlZip).timeout(const Duration(seconds: 6));
        if (respZip.statusCode == 200) {
          final decoded = jsonDecode(respZip.body);
          if (decoded is Map && decoded['places'] is List && (decoded['places'] as List).isNotEmpty) {
            final places = decoded['places'] as List;
            final estado = (places.first['state'] as String?)?.trim() ?? '';
            final colonias = places
                .map((x) => (x['place name'] as String?)?.trim() ?? '')
                .where((s) => s.isNotEmpty)
                .toSet()
                .toList()
              ..sort();

            if (mounted) {
              setState(() {
                if (estado.isNotEmpty) _estado.text = estado;
                _coloniasDisponibles = colonias;
                if (colonias.isNotEmpty) {
                  _coloniaSeleccionada = colonias.first;
                  _colonia.text = colonias.first;
                  _coloniaManual = false;
                }
                _mensajeCp = '✓ Código postal encontrado (${colonias.length} colonia${colonias.length == 1 ? '' : 's'}). Verifica el municipio.';
              });
              return;
            }
          }
        }
      } catch (_) {
        // Permite captura manual si ambos servicios fallan
      }

      if (mounted) {
        setState(() {
          _coloniasDisponibles = [];
          _coloniaSeleccionada = null;
          _mensajeCp = 'No se encontraron datos para el CP $limpio. Puedes reintentar con la lupa o escribirlos manualmente.';
        });
      }
    } finally {
      if (mounted) setState(() => _buscandoCp = false);
    }
  }

  Future<void> _seleccionarFechaNacimiento() async {
    final hoy = DateTime.now();
    final fechaMaxima = DateTime(hoy.year - 18, hoy.month, hoy.day);
    final fechaInicial = _fechaNacimiento ?? DateTime(hoy.year - 24, 1, 1);

    final seleccionada = await showDatePicker(
      context: context,
      initialDate: fechaInicial.isBefore(fechaMaxima) ? fechaInicial : fechaMaxima,
      firstDate: DateTime(1920),
      lastDate: fechaMaxima,
      helpText: 'SELECCIONA TU FECHA DE NACIMIENTO (MAYOR DE EDAD)',
    );

    if (seleccionada != null) {
      setState(() => _fechaNacimiento = seleccionada);
    }
  }

  // Diccionarios oficiales SAT / RENAPO para cálculo de dígitos verificadores
  static const String _diccionarioRfc = "0123456789ABCDEFGHIJKLMN&OPQRSTUVWXYZ \u00D1";
  static const String _diccionarioCurp = "0123456789ABCDEFGHIJKLMN\u00D1OPQRSTUVWXYZ";
  static const Set<String> _entidadesCurp = {
    'AS', 'BC', 'BS', 'CC', 'CL', 'CM', 'CS', 'CH', 'DF', 'DG', 'GT', 'GR',
    'HG', 'JC', 'MC', 'MN', 'MS', 'NT', 'NL', 'OC', 'PL', 'QT', 'QR', 'SP',
    'SL', 'SR', 'TC', 'TS', 'TL', 'VZ', 'YN', 'ZS', 'NE'
  };

  /// Validador estricto de RFC bajo normativa del SAT (persona física 13 caracteres)
  String? _validarRfc(String? v) {
    final t = v?.trim().toUpperCase() ?? '';
    if (t.isEmpty) return _intentoPaso0 ? 'El RFC es obligatorio' : null;

    if (_rfcYaRegistrado != null && t == _rfcYaRegistrado) {
      return 'Ya existe un cliente registrado con este RFC';
    }

    // RFC genéricos del SAT permitidos
    if (t == 'XAXX010101000' || t == 'XEXX010101000') return null;

    if (t.length != 13) {
      return 'El RFC de persona física debe tener 13 caracteres (tienes ${t.length})';
    }
    if (!RegExp(r'^[A-Z0-9\u00D1&]+$').hasMatch(t)) {
      return 'El RFC solo puede contener letras y números';
    }
    if (!RegExp(r'^[A-Z\u00D1][AEIOUX][A-Z\u00D1]{2}').hasMatch(t)) {
      return 'Las 4 letras iniciales deben ser válidas y la 2ª vocal o X';
    }

    final mes = int.tryParse(t.substring(6, 8));
    final dia = int.tryParse(t.substring(8, 10));
    if (mes == null || mes < 1 || mes > 12 || dia == null || dia < 1 || dia > 31) {
      return 'La fecha AAMMDD en el RFC (${t.substring(4, 10)}) no es válida';
    }

    if (!RegExp(r'^[A-Z0-9]{2}$').hasMatch(t.substring(10, 12))) {
      return 'Posiciones 11 y 12 (homoclave) deben ser letras o números';
    }

    final ultimo = t[12];
    if (!RegExp(r'^[0-9A]$').hasMatch(ultimo)) {
      return 'La última posición (dígito verificador) debe ser un número o la letra A';
    }

    // Cálculo oficial SAT del dígito verificador
    int suma = 0;
    for (int i = 0; i < 12; i++) {
      final idx = _diccionarioRfc.indexOf(t[i]);
      if (idx == -1) return 'Carácter inválido en RFC';
      suma += idx * (13 - i);
    }
    final residuo = 11 - (suma % 11);
    final digitoEsperado = residuo == 11 ? '0' : (residuo == 10 ? 'A' : residuo.toString());

    if (ultimo != digitoEsperado) {
      return 'Dígito verificador incorrecto (según SAT debería ser $digitoEsperado)';
    }

    return null;
  }

  /// Validador estricto de CURP bajo normativa oficial RENAPO (18 caracteres)
  String? _validarCurp(String? v) {
    final t = v?.trim().toUpperCase() ?? '';
    if (t.isEmpty) return _intentoPaso0 ? 'La CURP es obligatoria' : null;

    if (_curpYaRegistrado != null && t == _curpYaRegistrado) {
      return 'Ya existe un cliente registrado con esta CURP';
    }

    if (t.length != 18) {
      return 'La CURP debe tener exactamente 18 caracteres (tienes ${t.length})';
    }
    if (!RegExp(r'^[A-Z0-9]+$').hasMatch(t)) {
      return 'La CURP solo puede contener letras y números';
    }
    if (!RegExp(r'^[A-Z][AEIOUX][A-Z]{2}$').hasMatch(t.substring(0, 4))) {
      return 'Primeras 4 letras inválidas (la 2ª debe ser vocal o X)';
    }

    final mes = int.tryParse(t.substring(6, 8));
    final dia = int.tryParse(t.substring(8, 10));
    if (mes == null || mes < 1 || mes > 12 || dia == null || dia < 1 || dia > 31) {
      return 'Fecha AAMMDD en CURP (${t.substring(4, 10)}) no es válida';
    }

    final sexo = t[10];
    if (sexo != 'H' && sexo != 'M' && sexo != 'X') {
      return 'Posición 11 (sexo) debe ser H, M o X';
    }

    final entidad = t.substring(11, 13);
    if (!_entidadesCurp.contains(entidad)) {
      return 'Clave de entidad "$entidad" inválida (ej. GT, DF, JC, NE)';
    }

    if (!RegExp(r'^[B-DF-HJ-NP-TV-Z]{3}$').hasMatch(t.substring(13, 16))) {
      return 'Posiciones 14 a 16 deben ser 3 consonantes internas';
    }

    final ultimo = t[17];
    if (!RegExp(r'^\d$').hasMatch(ultimo)) {
      return 'La posición 18 (dígito verificador) debe ser un número';
    }

    // Algoritmo oficial RENAPO
    int suma = 0;
    for (int i = 0; i < 17; i++) {
      final idx = _diccionarioCurp.indexOf(t[i]);
      if (idx == -1) return 'Carácter inválido en CURP';
      suma += idx * (18 - i);
    }
    final residuo = suma % 10;
    final digitoEsperado = ((10 - residuo) % 10).toString();

    if (ultimo != digitoEsperado) {
      return 'Dígito verificador de CURP incorrecto (debería ser $digitoEsperado)';
    }

    return null;
  }

  Future<void> _avanzarPaso() async {
    setState(() => _error = null);

    if (_pasoActual == 0) {
      setState(() => _intentoPaso0 = true);
      if (!_formKeyPaso0.currentState!.validate()) return;
      if (_fechaNacimiento == null) {
        setState(() => _error = 'Debes seleccionar tu fecha de nacimiento (mayor de 18 años)');
        return;
      }
      final errRfc = _validarRfc(_rfc.text);
      if (errRfc != null) {
        setState(() => _error = errRfc);
        return;
      }
      final errCurp = _validarCurp(_curp.text);
      if (errCurp != null) {
        setState(() => _error = errCurp);
        return;
      }

      setState(() => _validandoPaso = true);
      final auth = context.read<AuthController>();
      final existeRfc = await auth.verificarDuplicado(rfc: _rfc.text.trim());
      if (existeRfc && mounted) {
        setState(() {
          _validandoPaso = false;
          _rfcYaRegistrado = _rfc.text.trim().toUpperCase();
          _error = 'Ya existe un cliente registrado con el RFC: ${_rfc.text.trim().toUpperCase()}';
        });
        _formKeyPaso0.currentState?.validate();
        return;
      }

      final existeCurp = await auth.verificarDuplicado(curp: _curp.text.trim());
      if (existeCurp && mounted) {
        setState(() {
          _validandoPaso = false;
          _curpYaRegistrado = _curp.text.trim().toUpperCase();
          _error = 'Ya existe un cliente registrado con la CURP: ${_curp.text.trim().toUpperCase()}';
        });
        _formKeyPaso0.currentState?.validate();
        return;
      }
      if (mounted) setState(() => _validandoPaso = false);

    } else if (_pasoActual == 1) {
      setState(() => _intentoPaso1 = true);
      if (!_formKeyPaso1.currentState!.validate()) return;
      if (_password.text != _confirmPassword.text) {
        setState(() => _error = 'Las contraseñas no coinciden');
        return;
      }
      final correoActual = _correo.text.trim().toLowerCase();
      final verificadoParaEsteCorreo = _correoVerificado &&
          _correoVerificadoValor != null &&
          _correoVerificadoValor!.toLowerCase() == correoActual;
      if (!verificadoParaEsteCorreo) {
        setState(() => _error = 'Debes verificar tu correo electrónico con el código de 6 dígitos enviado a tu bandeja antes de continuar.');
        return;
      }

      setState(() => _validandoPaso = true);
      final auth = context.read<AuthController>();
      final existeCorreo = await auth.verificarDuplicado(correo: _correo.text.trim());
      if (existeCorreo && mounted) {
        setState(() {
          _validandoPaso = false;
          _correoYaRegistrado = _correo.text.trim();
          _error = 'Ya existe un cliente registrado con el correo: ${_correo.text.trim()}';
        });
        _formKeyPaso1.currentState?.validate();
        return;
      }
      if (mounted) setState(() => _validandoPaso = false);

    } else if (_pasoActual == 2) {
      setState(() => _intentoPaso2 = true);
      if (!_formKeyPaso2.currentState!.validate()) return;
    }

    if (_pasoActual < _totalPasos - 1 && mounted) {
      setState(() => _pasoActual++);
    }
  }

  Future<void> _enviarCodigoVerificacionCorreo() async {
    final correo = _correo.text.trim();
    if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$').hasMatch(correo)) {
      setState(() {
        _intentoPaso1 = true;
        _error = 'Escribe un correo electrónico válido antes de solicitar el código.';
      });
      _formKeyPaso1.currentState?.validate();
      return;
    }

    setState(() {
      _enviandoCodigoCorreo = true;
      _error = null;
      _errorCodigoCorreo = null;
    });

    try {
      final auth = context.read<AuthController>();
      await auth.enviarCodigoVerificacionCorreo(correo);
      if (!mounted) return;
      setState(() {
        _enviandoCodigoCorreo = false;
        _codigoEnviado = true;
        _correoVerificado = false;
        _correoVerificadoValor = correo;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✓ Enviamos un código de 6 dígitos a $correo. Revisa tu bandeja o spam.'),
          backgroundColor: Colors.green,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      final lower = e.mensaje.toLowerCase();
      setState(() {
        _enviandoCodigoCorreo = false;
        if (lower.contains('correo') && lower.contains('existe')) {
          _correoYaRegistrado = correo;
        }
        _error = e.mensaje;
      });
      _formKeyPaso1.currentState?.validate();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enviandoCodigoCorreo = false;
        _error = 'No se pudo enviar el código al correo. Intenta nuevamente.';
      });
    }
  }

  Future<void> _confirmarCodigoVerificacionCorreo() async {
    final correo = _correo.text.trim();
    final codigo = _codigoCorreo.text.trim();
    if (codigo.length != 6) {
      setState(() => _errorCodigoCorreo = 'Ingresa los 6 dígitos que llegaron a tu correo.');
      return;
    }

    setState(() {
      _verificandoCodigoCorreo = true;
      _errorCodigoCorreo = null;
      _error = null;
    });

    try {
      final auth = context.read<AuthController>();
      await auth.confirmarCodigoVerificacionCorreo(correo, codigo);
      if (!mounted) return;
      setState(() {
        _verificandoCodigoCorreo = false;
        _correoVerificado = true;
        _correoVerificadoValor = correo;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ ¡Correo electrónico verificado con éxito! Ya puedes continuar.'),
          backgroundColor: Colors.green,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _verificandoCodigoCorreo = false;
        _errorCodigoCorreo = e.mensaje;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _verificandoCodigoCorreo = false;
        _errorCodigoCorreo = 'No se pudo validar el código. Intenta nuevamente.';
      });
    }
  }

  void _retrocederPaso() {
    if (_pasoActual > 0) {
      setState(() {
        _error = null;
        _pasoActual--;
      });
    }
  }

  Future<void> _registrar() async {
    setState(() => _intentoPaso3 = true);
    if (!_formKeyPaso3.currentState!.validate()) return;

    setState(() {
      _enviando = true;
      _error = null;
    });

    final fn = _fechaNacimiento!;
    final fechaStr = '${fn.year.toString().padLeft(4, '0')}/'
        '${fn.month.toString().padLeft(2, '0')}/'
        '${fn.day.toString().padLeft(2, '0')}';

    final coloniaFinal = (_coloniaManual || _coloniasDisponibles.isEmpty)
        ? _colonia.text.trim()
        : (_coloniaSeleccionada ?? _colonia.text.trim());

    final ingresoMensual = _rangosSueldo[_rangoSueldoSeleccionado] ?? 15000.0;

    final payload = {
      'nombre': _nombre.text.trim(),
      if (_segundoNombre.text.trim().isNotEmpty) 'segundoNombre': _segundoNombre.text.trim(),
      'apellidoPaterno': _apellidoPaterno.text.trim(),
      'apellidoMaterno': _apellidoMaterno.text.trim(),
      'fechaNacimiento': fechaStr,
      'curp': _curp.text.trim().toUpperCase(),
      'rfc': _rfc.text.trim().toUpperCase(),
      'sexo': _sexo,
      'nacionalidad': 'MX',
      'estadoCivil': 'Soltero',
      'correoElectronico': _correo.text.trim(),
      'telefonoMovil': _telefono.text.trim(),
      'ocupacion': _profesionSeleccionada.split(' / ').first,
      'empresa': _empresa.text.trim().isEmpty ? 'Particular' : _empresa.text.trim(),
      'ingresoMensual': ingresoMensual,
      'calle': _calle.text.trim(),
      'numeroExterior': _numExt.text.trim(),
      if (_numInt.text.trim().isNotEmpty) 'numeroInterior': _numInt.text.trim(),
      'colonia': coloniaFinal,
      'municipio': _municipio.text.trim(),
      'estado': _estado.text.trim(),
      'codigoPostal': _cp.text.trim(),
      'pais': 'MX',
    };

    final auth = context.read<AuthController>();
    final exito = await auth.registrarNuevoCliente(payload, _password.text);

    if (!mounted) return;
    setState(() => _enviando = false);

    if (exito) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Cuenta creada y sesión iniciada exitosamente!'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      final msg = auth.error ?? 'No se pudo completar el registro.';
      final msgLower = msg.toLowerCase();
      int pasoDestino = _pasoActual;
      if (msgLower.contains('correo')) {
        pasoDestino = 1;
        _correoYaRegistrado = _correo.text.trim();
        _formKeyPaso1.currentState?.validate();
      } else if (msgLower.contains('rfc') || msgLower.contains('curp')) {
        pasoDestino = 0;
        if (msgLower.contains('rfc')) _rfcYaRegistrado = _rfc.text.trim().toUpperCase();
        if (msgLower.contains('curp')) _curpYaRegistrado = _curp.text.trim().toUpperCase();
        _formKeyPaso0.currentState?.validate();
      } else if (msgLower.contains('teléfono') || msgLower.contains('telefono')) {
        pasoDestino = 1;
      }
      setState(() {
        _pasoActual = pasoDestino;
        _error = msg;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final progreso = (_pasoActual + 1) / _totalPasos;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Registro de Usuario'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Barra de progreso y pasos superior
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              color: tema.colorScheme.surface,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Paso ${_pasoActual + 1} de $_totalPasos: ${_tituloPaso(_pasoActual)}',
                        style: tema.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: tema.colorScheme.primary,
                        ),
                      ),
                      Text(
                        '${(progreso * 100).toInt()}%',
                        style: tema.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: tema.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progreso,
                      minHeight: 7,
                      backgroundColor: tema.colorScheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(tema.colorScheme.primary),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Indicadores de pasos
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(_totalPasos, (index) {
                      final completado = index < _pasoActual;
                      final activo = index == _pasoActual;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            decoration: BoxDecoration(
                              color: completado
                                  ? tema.colorScheme.primary.withValues(alpha: 0.2)
                                  : (activo ? tema.colorScheme.primary : Colors.transparent),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: activo || completado
                                    ? tema.colorScheme.primary
                                    : tema.colorScheme.outline.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                _etiquetaCortaPaso(index),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: activo ? FontWeight.bold : FontWeight.w500,
                                  color: activo
                                      ? tema.colorScheme.onPrimary
                                      : (completado ? tema.colorScheme.primary : tema.colorScheme.outline),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Contenido del paso actual
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_error != null) ...[
                          BannerMensaje(texto: _error!),
                          const SizedBox(height: 16),
                        ],
                        _construirPasoActual(tema),
                        const SizedBox(height: 32),
                        // Botones de navegación
                        Row(
                          children: [
                            if (_pasoActual > 0)
                              Expanded(
                                flex: 1,
                                child: OutlinedButton.icon(
                                  onPressed: _enviando ? null : _retrocederPaso,
                                  icon: const Icon(Icons.arrow_back_rounded),
                                  label: const Text('Anterior'),
                                ),
                              ),
                            if (_pasoActual > 0) const SizedBox(width: 14),
                            Expanded(
                              flex: 2,
                              child: FilledButton.icon(
                                onPressed: (_enviando || _validandoPaso)
                                    ? null
                                    : (_pasoActual == _totalPasos - 1 ? _registrar : _avanzarPaso),
                                icon: (_enviando || _validandoPaso)
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(strokeWidth: 2.2),
                                      )
                                    : Icon(_pasoActual == _totalPasos - 1
                                        ? Icons.check_circle_rounded
                                        : Icons.arrow_forward_rounded),
                                label: Text(
                                  _enviando
                                      ? 'Creando cuenta…'
                                      : (_validandoPaso
                                          ? 'Verificando datos…'
                                          : (_pasoActual == _totalPasos - 1
                                              ? 'Crear mi cuenta'
                                              : 'Siguiente')),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _tituloPaso(int index) => switch (index) {
        0 => 'Datos Personales',
        1 => 'Contacto y Seguridad 2FA',
        2 => 'Perfil Laboral e Ingresos',
        3 => 'Domicilio',
        _ => '',
      };

  String _etiquetaCortaPaso(int index) => switch (index) {
        0 => '1. Personal',
        1 => '2. Seguridad',
        2 => '3. Laboral',
        3 => '4. Domicilio',
        _ => '',
      };

  Widget _construirPasoActual(ThemeData tema) {
    return switch (_pasoActual) {
      0 => _construirPaso0(tema),
      1 => _construirPaso1(tema),
      2 => _construirPaso2(tema),
      3 => _construirPaso3(tema),
      _ => const SizedBox.shrink(),
    };
  }

  // ---------------------------------------------------------------------------
  // PASO 0: DATOS PERSONALES
  // ---------------------------------------------------------------------------
  Widget _construirPaso0(ThemeData tema) {
    return Form(
      key: _formKeyPaso0,
      autovalidateMode: _intentoPaso0 ? AutovalidateMode.always : AutovalidateMode.disabled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _encabezadoSeccion(
            'Información Personal',
            'Ingresa tus nombres y apellidos completos tal como aparecen en tu identificación oficial.',
            Icons.person_outline_rounded,
            tema,
          ),
          const SizedBox(height: 18),

          // Nombre(s)
          TextFormField(
            controller: _nombre,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            inputFormatters: [LengthLimitingTextInputFormatter(53)],
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nombre(s) *',
              prefixIcon: Icon(Icons.person_rounded),
              helperText: 'Mínimo 2 letras, máximo 53 (norma oficial RENAPO)',
            ),
            validator: (v) {
              final t = v?.trim() ?? '';
              if (t.isEmpty) return _intentoPaso0 ? 'El nombre es obligatorio' : null;
              if (t.length < 2) return 'El nombre debe tener al menos 2 caracteres (no se aceptan iniciales)';
              if (!RegExp(r'^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]+$').hasMatch(t)) {
                return 'El nombre solo puede contener letras y espacios';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Segundo nombre (opcional)
          TextFormField(
            controller: _segundoNombre,
            inputFormatters: [LengthLimitingTextInputFormatter(53)],
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Segundo Nombre (Opcional)',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 14),

          // Apellidos Paterno y Materno
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _apellidoPaterno,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  inputFormatters: [LengthLimitingTextInputFormatter(53)],
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Apellido Paterno *',
                    helperText: 'Mínimo 2 letras',
                  ),
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    if (t.isEmpty) return _intentoPaso0 ? 'Requerido' : null;
                    if (t.length < 2) return 'Mínimo 2 caracteres';
                    if (!RegExp(r'^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]+$').hasMatch(t)) {
                      return 'Solo letras';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _apellidoMaterno,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  inputFormatters: [LengthLimitingTextInputFormatter(53)],
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Apellido Materno *',
                    helperText: 'Mínimo 2 letras',
                  ),
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    if (t.isEmpty) return _intentoPaso0 ? 'Requerido' : null;
                    if (t.length < 2) return 'Mínimo 2 caracteres';
                    if (!RegExp(r'^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]+$').hasMatch(t)) {
                      return 'Solo letras';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Fecha de Nacimiento
          InkWell(
            onTap: _seleccionarFechaNacimiento,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Fecha de nacimiento * (Mayor de 18 años)',
                suffixIcon: Icon(Icons.calendar_today_rounded),
              ),
              child: Text(
                _fechaNacimiento == null
                    ? 'Toca para seleccionar tu fecha'
                    : '${_fechaNacimiento!.day.toString().padLeft(2, '0')}/'
                      '${_fechaNacimiento!.month.toString().padLeft(2, '0')}/'
                      '${_fechaNacimiento!.year}',
                style: TextStyle(
                  color: _fechaNacimiento == null ? tema.colorScheme.onSurfaceVariant : tema.colorScheme.onSurface,
                  fontWeight: _fechaNacimiento != null ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Sexo
          DropdownButtonFormField<String>(
            initialValue: _sexo,
            decoration: const InputDecoration(
              labelText: 'Sexo registrado en acta/INE *',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
            items: const [
              DropdownMenuItem(value: 'M', child: Text('Mujer')),
              DropdownMenuItem(value: 'H', child: Text('Hombre')),
            ],
            onChanged: (val) => setState(() => _sexo = val ?? 'M'),
          ),
          const SizedBox(height: 14),

          // CURP y RFC
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _curp,
                  focusNode: _curpFocus,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (val) {
                    if (_curpYaRegistrado != null && val.trim().toUpperCase() != _curpYaRegistrado) {
                      setState(() => _curpYaRegistrado = null);
                    }
                  },
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(18),
                    FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'CURP (18 car.) *',
                    hintText: 'ABCD980101MGT...',
                    helperText: '18 caracteres (RENAPO)',
                  ),
                  validator: _validarCurp,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _rfc,
                  focusNode: _rfcFocus,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (val) {
                    if (_rfcYaRegistrado != null && val.trim().toUpperCase() != _rfcYaRegistrado) {
                      setState(() => _rfcYaRegistrado = null);
                    }
                  },
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(13),
                    FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'RFC (13 car.) *',
                    hintText: 'ABCD980101AB1',
                    helperText: '13 caracteres (SAT)',
                  ),
                  validator: _validarRfc,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // PASO 1: CONTACTO Y SEGURIDAD / 2FA GOOGLE AUTHENTICATOR
  // ---------------------------------------------------------------------------
  Widget _construirPaso1(ThemeData tema) {
    return Form(
      key: _formKeyPaso1,
      autovalidateMode: _intentoPaso1 ? AutovalidateMode.always : AutovalidateMode.disabled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _encabezadoSeccion(
            'Contacto y Seguridad Bancaria',
            'Tu correo y teléfono se utilizarán para autorizaciones y notificaciones de transferencias.',
            Icons.shield_outlined,
            tema,
          ),
          const SizedBox(height: 18),

          // Correo Electrónico
          TextFormField(
            controller: _correo,
            focusNode: _correoFocus,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            keyboardType: TextInputType.emailAddress,
            onChanged: (val) {
              final limpio = val.trim().toLowerCase();
              final cambioRegistrado = _correoYaRegistrado != null && limpio != _correoYaRegistrado!.toLowerCase();
              final cambioVerificado = (_correoVerificado || _codigoEnviado) &&
                  (_correoVerificadoValor == null || limpio != _correoVerificadoValor!.toLowerCase());
              if (cambioRegistrado || cambioVerificado) {
                setState(() {
                  if (cambioRegistrado) _correoYaRegistrado = null;
                  if (cambioVerificado) {
                    _correoVerificado = false;
                    _correoVerificadoValor = null;
                    _codigoEnviado = false;
                    _errorCodigoCorreo = null;
                    _codigoCorreo.clear();
                  }
                });
              }
            },
            decoration: const InputDecoration(
              labelText: 'Correo electrónico *',
              prefixIcon: Icon(Icons.email_outlined),
              hintText: 'usuario@gmail.com o @utng.edu.mx',
              helperText: 'Debe contener un dominio válido (.com, .edu, .mx, etc.)',
            ),
            validator: (v) {
              final t = v?.trim() ?? '';
              if (t.isEmpty) return _intentoPaso1 ? 'El correo electrónico es obligatorio' : null;
              if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$').hasMatch(t)) {
                return 'Ingresa un correo válido con dominio completo (ej. usuario@gmail.com)';
              }
              if (_correoYaRegistrado != null && t.toLowerCase() == _correoYaRegistrado!.toLowerCase()) {
                return 'Ya existe un cliente registrado con este correo';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Teléfono Celular
          TextFormField(
            controller: _telefono,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            decoration: const InputDecoration(
              labelText: 'Teléfono celular (10 dígitos) *',
              prefixIcon: Icon(Icons.phone_android_rounded),
              hintText: '4181234567',
              helperText: 'En México debe comenzar con dígitos del 2 al 9',
            ),
            validator: (v) {
              final t = v?.trim() ?? '';
              if (t.isEmpty) return _intentoPaso1 ? 'El teléfono celular es obligatorio' : null;
              if (t.length != 10) return 'Debe tener exactamente 10 dígitos (tienes ${t.length})';
              if (!RegExp(r'^[2-9]').hasMatch(t)) {
                return 'Número inválido: en México debe iniciar con dígitos del 2 al 9 (sin 0 ni 1)';
              }
              if (!RegExp(r'^[2-9]\d{9}$').hasMatch(t)) {
                return 'Ingresa un número celular de 10 dígitos válido';
              }
              if (RegExp(r'^(\d)\1{9}$').hasMatch(t)) {
                return 'El número no puede tener todos los dígitos repetidos';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Contraseña y Confirmar Contraseña
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _password,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  obscureText: !_verPassword,
                  decoration: InputDecoration(
                    labelText: 'Contraseña *',
                    helperText: 'Mínimo 8 caracteres',
                    suffixIcon: IconButton(
                      icon: Icon(_verPassword ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _verPassword = !_verPassword),
                    ),
                  ),
                  validator: (v) {
                    final t = v ?? '';
                    if (t.isEmpty) return _intentoPaso1 ? 'Requerida' : null;
                    if (t.length < 8) return 'Mínimo 8 caracteres';
                    if (!RegExp(r'^(?=.*[A-Za-z])(?=.*\d)').hasMatch(t)) {
                      return 'Al menos 1 letra y 1 número';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _confirmPassword,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  obscureText: !_verPassword,
                  decoration: const InputDecoration(
                    labelText: 'Confirmar *',
                    helperText: 'Debe coincidir',
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return _intentoPaso1 ? 'Confirma tu contraseña' : null;
                    if (v != _password.text) return 'Las contraseñas no coinciden';
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),

          // Tarjeta de verificación real por correo electrónico
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: tema.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _correoVerificado
                    ? Colors.green
                    : tema.colorScheme.primary.withValues(alpha: 0.3),
                width: 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      _correoVerificado ? Icons.mark_email_read_rounded : Icons.mark_email_unread_rounded,
                      color: _correoVerificado ? Colors.green : tema.colorScheme.primary,
                      size: 24,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Verificación de Correo Electrónico (2FA)',
                        style: tema.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (_correoVerificado)
                      const Chip(
                        label: Text('✓ Verificado', style: TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold)),
                        backgroundColor: Color(0x1B4CAF50),
                        padding: EdgeInsets.zero,
                      )
                    else
                      Chip(
                        label: Text(
                          _intentoPaso1 ? '⚠️ Verificación requerida' : 'Obligatorio',
                          style: TextStyle(
                            color: _intentoPaso1 ? Colors.redAccent : Colors.orange,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        backgroundColor: _intentoPaso1 ? const Color(0x22F44336) : const Color(0x1BFF9800),
                        padding: EdgeInsets.zero,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _correoVerificado
                      ? 'Tu correo electrónico (${_correo.text.trim()}) fue confirmado correctamente.'
                      : 'Te enviaremos un código de 6 dígitos al correo que escribiste arriba para confirmar que existe y te pertenece.',
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (!_correoVerificado) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _enviandoCodigoCorreo ? null : _enviarCodigoVerificacionCorreo,
                    icon: _enviandoCodigoCorreo
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded, size: 18),
                    label: Text(
                      _enviandoCodigoCorreo
                          ? 'Enviando código…'
                          : (_codigoEnviado
                              ? 'Reenviar código a mi correo'
                              : 'Enviar código de verificación a mi correo'),
                    ),
                  ),
                  if (_codigoEnviado) ...[
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _codigoCorreo,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(6),
                            ],
                            onChanged: (_) {
                              if (_errorCodigoCorreo != null) {
                                setState(() => _errorCodigoCorreo = null);
                              }
                            },
                            decoration: InputDecoration(
                              labelText: 'Código de 6 dígitos *',
                              hintText: '123456',
                              isDense: true,
                              errorText: _errorCodigoCorreo ??
                                  ((_intentoPaso1 && !_correoVerificado)
                                      ? 'Ingresa el código recibido y pulsa Verificar'
                                      : null),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton(
                          onPressed: _verificandoCodigoCorreo ? null : _confirmarCodigoVerificacionCorreo,
                          child: _verificandoCodigoCorreo
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Text('Verificar'),
                        ),
                      ],
                    ),
                  ],
                  if (!_correoVerificado && _intentoPaso1 && !_codigoEnviado) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Pulsa "Enviar código de verificación a mi correo" y confirma los 6 dígitos recibidos para avanzar.',
                      style: TextStyle(
                        color: tema.colorScheme.error,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // PASO 2: PERFIL LABORAL Y SOCIOECONÓMICO
  // ---------------------------------------------------------------------------
  Widget _construirPaso2(ThemeData tema) {
    return Form(
      key: _formKeyPaso2,
      autovalidateMode: _intentoPaso2 ? AutovalidateMode.always : AutovalidateMode.disabled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _encabezadoSeccion(
            'Perfil Laboral y Tabulador de Ingresos',
            'Requerido por la normativa de la Comisión Nacional Bancaria y de Valores (CNBV).',
            Icons.work_outline_rounded,
            tema,
          ),
          const SizedBox(height: 18),

          // Tabulador / Catálogo de Profesiones
          DropdownButtonFormField<String>(
            key: ValueKey('profesion_$_profesionSeleccionada'),
            initialValue: _profesionSeleccionada,
            decoration: const InputDecoration(
              labelText: 'Profesión u Ocupación Principal *',
              prefixIcon: Icon(Icons.business_center_outlined),
              helperText: 'Selecciona la opción más cercana a tu actividad',
            ),
            items: _profesiones.map((prof) {
              return DropdownMenuItem<String>(
                value: prof,
                child: Text(prof, overflow: TextOverflow.ellipsis),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) setState(() => _profesionSeleccionada = val);
            },
          ),
          const SizedBox(height: 16),

          // Rango de Sueldo Mensual
          DropdownButtonFormField<String>(
            key: ValueKey('rango_sueldo_$_rangoSueldoSeleccionado'),
            initialValue: _rangoSueldoSeleccionado,
            decoration: const InputDecoration(
              labelText: 'Rango de Sueldo / Ingreso Mensual Neto *',
              prefixIcon: Icon(Icons.attach_money_rounded),
              helperText: 'Rango aproximado de ingresos mensuales',
            ),
            items: _rangosSueldo.keys.map((rango) {
              return DropdownMenuItem<String>(
                value: rango,
                child: Text(rango),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) setState(() => _rangoSueldoSeleccionado = val);
            },
          ),
          const SizedBox(height: 16),

          // Empresa o Actividad Principal (Opcional / KYC)
          TextFormField(
            controller: _empresa,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Lugar de trabajo o actividad principal (Opcional)',
              prefixIcon: Icon(Icons.apartment_rounded),
              hintText: 'Ej. En el hogar, Negocio propio, UTNG o Particular',
              helperText: 'Norma CNBV: origen de recursos. Si trabajas por tu cuenta o en el hogar, déjalo como Particular.',
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // PASO 3: DOMICILIO Y SEPOMEX
  // ---------------------------------------------------------------------------
  Widget _construirPaso3(ThemeData tema) {
    return Form(
      key: _formKeyPaso3,
      autovalidateMode: _intentoPaso3 ? AutovalidateMode.always : AutovalidateMode.disabled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _encabezadoSeccion(
            'Domicilio Particular',
            'Ingresa tu Código Postal para autocompletar tu estado, municipio y colonias oficiales con la API de SEPOMEX.',
            Icons.location_on_outlined,
            tema,
          ),
          const SizedBox(height: 18),

          // Código Postal (5 dígitos)
          TextFormField(
            controller: _cp,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(5),
            ],
            decoration: InputDecoration(
              labelText: 'Código Postal (5 dígitos) *',
              prefixIcon: const Icon(Icons.markunread_mailbox_outlined),
              suffixIcon: _buscandoCp
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      ),
                    )
                  : IconButton(
                      tooltip: 'Consultar código postal',
                      icon: const Icon(Icons.search_rounded),
                      onPressed: () => _consultarCodigoPostal(_cp.text),
                    ),
              helperText: _mensajeCp ?? 'Autocompleta estado, municipio y lista de colonias',
              helperMaxLines: 2,
            ),
            onChanged: (val) {
              if (val.trim().length == 5) {
                _consultarCodigoPostal(val);
              }
            },
            validator: (v) {
              final t = v?.trim() ?? '';
              if (t.isEmpty) return _intentoPaso3 ? 'El código postal es obligatorio' : null;
              if (t.length != 5) return 'Debe tener exactamente 5 dígitos';
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Estado y Municipio
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _estado,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  decoration: const InputDecoration(
                    labelText: 'Estado *',
                    prefixIcon: Icon(Icons.map_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? (_intentoPaso3 ? 'Requerido' : null) : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _municipio,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  decoration: const InputDecoration(
                    labelText: 'Municipio / Alcaldía *',
                    prefixIcon: Icon(Icons.location_city_rounded),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? (_intentoPaso3 ? 'Requerido' : null) : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Colonia / Asentamiento
          if (_coloniasDisponibles.isNotEmpty && !_coloniaManual) ...[
            DropdownButtonFormField<String>(
              key: ValueKey('colonia_${_coloniasDisponibles.length}_$_coloniaSeleccionada'),
              initialValue: _coloniasDisponibles.contains(_coloniaSeleccionada)
                  ? _coloniaSeleccionada
                  : _coloniasDisponibles.first,
              decoration: InputDecoration(
                labelText: 'Colonia / Asentamiento (Catálogo SEPOMEX) *',
                prefixIcon: const Icon(Icons.apartment_rounded),
                suffixIcon: IconButton(
                  tooltip: 'Escribir colonia manual',
                  icon: const Icon(Icons.edit_note_rounded),
                  onPressed: () => setState(() => _coloniaManual = true),
                ),
              ),
              items: _coloniasDisponibles.map((col) {
                return DropdownMenuItem<String>(
                  value: col,
                  child: Text(col, overflow: TextOverflow.ellipsis),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _coloniaSeleccionada = val;
                    _colonia.text = val;
                  });
                }
              },
              validator: (v) => (v == null || v.trim().isEmpty) ? (_intentoPaso3 ? 'Selecciona tu colonia' : null) : null,
            ),
          ] else ...[
            TextFormField(
              controller: _colonia,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              decoration: InputDecoration(
                labelText: 'Colonia *',
                prefixIcon: const Icon(Icons.apartment_rounded),
                suffixIcon: _coloniasDisponibles.isNotEmpty
                    ? IconButton(
                        tooltip: 'Volver al catálogo SEPOMEX',
                        icon: const Icon(Icons.list_rounded),
                        onPressed: () => setState(() => _coloniaManual = false),
                      )
                    : null,
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? (_intentoPaso3 ? 'Requerido' : null) : null,
            ),
          ],
          const SizedBox(height: 14),

          // Calle
          TextFormField(
            controller: _calle,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            decoration: const InputDecoration(
              labelText: 'Calle *',
              prefixIcon: Icon(Icons.signpost_outlined),
            ),
            validator: (v) {
              final t = v?.trim() ?? '';
              if (t.isEmpty) return _intentoPaso3 ? 'La calle es obligatoria' : null;
              if (t.length < 3) return 'Mínimo 3 caracteres';
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Número Exterior e Interior
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _numExt,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(10),
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9/-]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Núm. Ext *',
                    hintText: '13 o 123-A',
                    helperText: 'Máx. 10 car. (Norma INEGI: 1-99999 o S/N)',
                  ),
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    if (t.isEmpty) return _intentoPaso3 ? 'Requerido' : null;
                    if (t.length > 10) return 'Máximo 10 caracteres';
                    // Si es exclusivamente numérico, verificar que no supere el rango catastral estándar (99999)
                    final soloNum = int.tryParse(t);
                    if (soloNum != null && soloNum > 99999) {
                      return 'Número muy grande (máx. 99999)';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _numInt,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(10),
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9/-]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Núm. Int (Opcional)',
                    hintText: 'B-2 o Depto 4',
                    helperText: 'Máx. 10 car.',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _encabezadoSeccion(String titulo, String descripcion, IconData icono, ThemeData tema) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icono, color: tema.colorScheme.primary, size: 24),
            const SizedBox(width: 10),
            Text(
              titulo,
              style: tema.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: tema.colorScheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          descripcion,
          style: tema.textTheme.bodySmall?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
