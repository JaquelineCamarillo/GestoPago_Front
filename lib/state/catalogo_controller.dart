import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../data/gestopago_api.dart';
import '../data/modelos.dart';

enum EstadoCarga { inicial, cargando, listo, error }

enum CategoriaFiltro {
  todos('Todos'),
  recargas('Recargas'),
  luz('Luz (CFE)'),
  agua('Agua'),
  gas('Gas'),
  internetTv('Internet y TV'),
  entretenimiento('Entretenimiento'),
  gobierno('Gobierno y Peajes'),
  otros('Otros');

  const CategoriaFiltro(this.etiqueta);
  final String etiqueta;
}

/// Catálogo de proveedores, siempre obtenido de la API (nada estático).
class CatalogoController extends ChangeNotifier {
  CatalogoController(this._api);

  final GestoPagoApi _api;

  List<Proveedor> _todos = const [];
  EstadoCarga _estado = EstadoCarga.inicial;
  String? _error;
  String _busqueda = '';
  TipoPago? _filtro;
  CategoriaFiltro _categoria = CategoriaFiltro.todos;

  EstadoCarga get estado => _estado;
  String? get error => _error;
  TipoPago? get filtro => _filtro;
  CategoriaFiltro get categoria => _categoria;
  int get total => _todos.length;

  List<Proveedor> get visibles {
    final consulta = _busqueda.trim().toLowerCase();
    return _todos.where((p) {
      if (!_coincideCategoria(p)) return false;
      if (consulta.isEmpty) return true;
      return p.nombre.toLowerCase().contains(consulta) ||
          p.productos.any((x) => x.nombreProducto.toLowerCase().contains(consulta));
    }).toList();
  }

  bool _coincideCategoria(Proveedor p) {
    if (_categoria == CategoriaFiltro.todos) {
      if (_filtro != null && p.tipoPago != _filtro) return false;
      return true;
    }
    if (_categoria == CategoriaFiltro.recargas) {
      return p.tipoPago == TipoPago.recarga;
    }

    final texto =
        '${p.nombre} ${p.productos.map((x) => x.nombreProducto).join(' ')}'.toLowerCase();

    switch (_categoria) {
      case CategoriaFiltro.luz:
        return p.tipoPago == TipoPago.servicio &&
            (texto.contains('cfe') ||
                texto.contains('luz') ||
                texto.contains('comision federal') ||
                texto.contains('electric'));
      case CategoriaFiltro.agua:
        return p.tipoPago == TipoPago.servicio &&
            (texto.contains('agua') ||
                texto.contains('sacmex') ||
                texto.contains('sapal') ||
                texto.contains('cea') ||
                texto.contains('cespt') ||
                texto.contains('comapa') ||
                texto.contains('japami') ||
                texto.contains('interapas') ||
                texto.contains('siapa') ||
                texto.contains('veolia') ||
                texto.contains('aguakan') ||
                texto.contains('saltillo') ||
                texto.contains('jmas') ||
                texto.contains('sadm'));
      case CategoriaFiltro.gas:
        return p.tipoPago == TipoPago.servicio &&
            (texto.contains('gas') ||
                texto.contains('naturgy') ||
                texto.contains('engie') ||
                texto.contains('maxigas') ||
                texto.contains('ecogas') ||
                texto.contains('noel'));
      case CategoriaFiltro.internetTv:
        return p.tipoPago == TipoPago.servicio &&
            (texto.contains('telmex') ||
                texto.contains('totalplay') ||
                texto.contains('izzi') ||
                texto.contains('megacable') ||
                texto.contains('dish') ||
                texto.contains('sky') ||
                texto.contains('cable') ||
                texto.contains('internet') ||
                texto.contains('telecomm') ||
                texto.contains('axtel') ||
                texto.contains('star tv') ||
                texto.contains('wizz') ||
                texto.contains('maxcom') ||
                texto.contains('blue telecomm'));
      case CategoriaFiltro.entretenimiento:
        return texto.contains('netflix') ||
            texto.contains('spotify') ||
            texto.contains('playstation') ||
            texto.contains('xbox') ||
            texto.contains('nintendo') ||
            texto.contains('amazon') ||
            texto.contains('cine') ||
            texto.contains('inbursa') ||
            texto.contains('blim') ||
            texto.contains('paramount') ||
            texto.contains('disney') ||
            texto.contains('apple') ||
            texto.contains('crunchyroll') ||
            texto.contains('roblox') ||
            texto.contains('minecraft') ||
            texto.contains('free fire') ||
            texto.contains('itunes') ||
            texto.contains('steam') ||
            texto.contains('google play');
      case CategoriaFiltro.gobierno:
        return texto.contains('tag') ||
            texto.contains('pase') ||
            texto.contains('televia') ||
            texto.contains('predial') ||
            texto.contains('tenencia') ||
            texto.contains('multa') ||
            texto.contains('finanzas') ||
            texto.contains('gobierno') ||
            texto.contains('infonavit') ||
            texto.contains('sat') ||
            texto.contains('tesoreria') ||
            texto.contains('repuve') ||
            texto.contains('viapass') ||
            texto.contains('televía') ||
            texto.contains('cdmx') ||
            texto.contains('edomex');
      case CategoriaFiltro.otros:
        if (p.tipoPago != TipoPago.servicio) return false;
        final esConocida = texto.contains('cfe') ||
            texto.contains('luz') ||
            texto.contains('agua') ||
            texto.contains('sacmex') ||
            texto.contains('sapal') ||
            texto.contains('gas') ||
            texto.contains('naturgy') ||
            texto.contains('telmex') ||
            texto.contains('totalplay') ||
            texto.contains('izzi') ||
            texto.contains('megacable') ||
            texto.contains('dish') ||
            texto.contains('sky') ||
            texto.contains('netflix') ||
            texto.contains('spotify') ||
            texto.contains('amazon') ||
            texto.contains('tag') ||
            texto.contains('pase') ||
            texto.contains('televia') ||
            texto.contains('predial') ||
            texto.contains('tenencia');
        return !esConocida;
      default:
        return true;
    }
  }

  Future<void> cargar({bool forzar = false}) async {
    if (_estado == EstadoCarga.cargando) return;
    if (_estado == EstadoCarga.listo && !forzar) return;
    _estado = EstadoCarga.cargando;
    _error = null;
    notifyListeners();
    try {
      final productos = await _api.productos();
      _todos = Proveedor.agrupar(productos);
      _estado = EstadoCarga.listo;
    } on ApiException catch (e) {
      _error = e.mensaje;
      _estado = EstadoCarga.error;
    }
    notifyListeners();
  }

  void buscar(String texto) {
    _busqueda = texto;
    notifyListeners();
  }

  void filtrar(TipoPago? tipo) {
    _filtro = tipo;
    if (tipo == TipoPago.recarga) {
      _categoria = CategoriaFiltro.recargas;
    } else if (tipo == TipoPago.servicio) {
      _categoria = CategoriaFiltro.otros;
    } else {
      _categoria = CategoriaFiltro.todos;
    }
    notifyListeners();
  }

  String? leyendaDeProducto(int idServicio, int idProducto) {
    for (final prov in _todos) {
      if (prov.idServicio != idServicio) continue;
      for (final prod in prov.productos) {
        if (prod.idProducto == idProducto && (prod.leyenda ?? '').trim().isNotEmpty) {
          return prod.leyenda!.trim();
        }
      }
      if (prov.productos.isNotEmpty && (prov.productos.first.leyenda ?? '').trim().isNotEmpty) {
        return prov.productos.first.leyenda!.trim();
      }
    }
    return null;
  }

  void filtrarCategoria(CategoriaFiltro cat) {
    _categoria = cat;
    if (cat == CategoriaFiltro.todos) {
      _filtro = null;
    } else if (cat == CategoriaFiltro.recargas) {
      _filtro = TipoPago.recarga;
    } else {
      _filtro = TipoPago.servicio;
    }
    notifyListeners();
  }
}
