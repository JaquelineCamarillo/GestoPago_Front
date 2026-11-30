import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formato.dart';
import '../../state/auth_controller.dart';
import '../../state/historial_controller.dart';
import '../../state/navegacion.dart';
import 'catalogo_page.dart';
import 'cuenta_page.dart';
import 'historial_page.dart';

class _Destino {
  const _Destino(this.etiqueta, this.icono, this.iconoActivo);

  final String etiqueta;
  final IconData icono;
  final IconData iconoActivo;
}

const _destinos = [
  _Destino('Catálogo', Icons.storefront_outlined, Icons.storefront_rounded),
  _Destino('Historial', Icons.receipt_long_outlined, Icons.receipt_long_rounded),
  _Destino('Mi cuenta', Icons.account_circle_outlined, Icons.account_circle_rounded),
];

/// Estructura principal: barra lateral en pantallas anchas, barra inferior en móvil.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  void _cambiar(BuildContext contexto, int indice) {
    contexto.read<Navegacion>().ir(indice);
    if (indice == 1) contexto.read<HistorialController>().cargar();
  }

  @override
  Widget build(BuildContext context) {
    final indice = context.select<Navegacion, int>((n) => n.indice);
    final perfil = context.select<AuthController, double?>(
        (a) => a.perfil?.saldoDisponible);
    final esquema = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (contexto, restricciones) {
        final ancho = restricciones.maxWidth >= 840;
        final contenido = IndexedStack(
          index: indice,
          children: const [CatalogoPage(), HistorialPage(), CuentaPage()],
        );

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 20,
            title: Row(
              children: [
                Icon(Icons.account_balance_wallet_rounded, color: esquema.primary),
                const SizedBox(width: 10),
                const Text('GestoPago',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ],
            ),
            actions: [
              if (perfil != null)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Chip(
                    avatar: const Icon(Icons.payments_outlined, size: 18),
                    label: Text(formatearMonto(perfil)),
                    side: BorderSide.none,
                    backgroundColor: esquema.secondaryContainer,
                  ),
                ),
              IconButton(
                tooltip: 'Cerrar sesión',
                icon: const Icon(Icons.logout_rounded),
                onPressed: () => contexto.read<AuthController>().cerrarSesion(),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: ancho
              ? Row(
                  children: [
                    NavigationRail(
                      selectedIndex: indice,
                      extended: restricciones.maxWidth >= 1200,
                      onDestinationSelected: (i) => _cambiar(contexto, i),
                      destinations: [
                        for (final d in _destinos)
                          NavigationRailDestination(
                            icon: Icon(d.icono),
                            selectedIcon: Icon(d.iconoActivo),
                            label: Text(d.etiqueta),
                          ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: contenido),
                  ],
                )
              : contenido,
          bottomNavigationBar: ancho
              ? null
              : NavigationBar(
                  selectedIndex: indice,
                  onDestinationSelected: (i) => _cambiar(contexto, i),
                  destinations: [
                    for (final d in _destinos)
                      NavigationDestination(
                        icon: Icon(d.icono),
                        selectedIcon: Icon(d.iconoActivo),
                        label: d.etiqueta,
                      ),
                  ],
                ),
        );
      },
    );
  }
}
