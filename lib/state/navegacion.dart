import 'package:flutter/foundation.dart';

/// Pestaña seleccionada del menú principal (catálogo, historial, cuenta).
class Navegacion extends ChangeNotifier {
  int _indice = 0;

  int get indice => _indice;

  void ir(int indice) {
    if (indice == _indice) return;
    _indice = indice;
    notifyListeners();
  }
}
