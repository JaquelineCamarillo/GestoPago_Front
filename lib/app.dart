import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/api_client.dart';
import 'core/tema.dart';
import 'data/gestopago_api.dart';
import 'state/auth_controller.dart';
import 'state/catalogo_controller.dart';
import 'state/historial_controller.dart';
import 'state/navegacion.dart';
import 'ui/pages/home_shell.dart';
import 'ui/pages/login_page.dart';

class GestoPagoApp extends StatelessWidget {
  const GestoPagoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>(
          create: (_) => ApiClient(),
          dispose: (_, cliente) => cliente.cerrar(),
        ),
        ProxyProvider<ApiClient, GestoPagoApi>(
          update: (_, cliente, _) => GestoPagoApi(cliente),
        ),
        ChangeNotifierProvider<AuthController>(
          create: (contexto) => AuthController(contexto.read<GestoPagoApi>()),
        ),
      ],
      child: MaterialApp(
        title: 'GestoPago',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.dark,
        theme: construirTema(Brightness.light),
        darkTheme: construirTema(Brightness.dark),
        builder: (contexto, hijo) => _EstadoDeSesion(
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) =>
                contexto.read<AuthController>().registrarInteraccion(),
            onPointerSignal: (_) =>
                contexto.read<AuthController>().registrarInteraccion(),
            child: hijo ?? const SizedBox.shrink(),
          ),
        ),
        home: const _PuertaDeAcceso(),
      ),
    );
  }
}

/// Los controladores de la sesión (catálogo, historial, navegación) se recrean con cada inicio de sesión,
/// así que al cerrar sesión no queda ningún dato del usuario anterior en memoria.
class _EstadoDeSesion extends StatelessWidget {
  const _EstadoDeSesion({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final token = context.select<AuthController, String?>((a) => a.sesion?.token);
    return MultiProvider(
      key: ValueKey(token),
      providers: [
        ChangeNotifierProvider<CatalogoController>(
          create: (c) => CatalogoController(c.read<GestoPagoApi>()),
        ),
        ChangeNotifierProvider<HistorialController>(
          create: (c) => HistorialController(
            c.read<GestoPagoApi>(),
            c.read<AuthController>(),
          ),
        ),
        ChangeNotifierProvider<Navegacion>(create: (_) => Navegacion()),
      ],
      child: child,
    );
  }
}

class _PuertaDeAcceso extends StatelessWidget {
  const _PuertaDeAcceso();

  @override
  Widget build(BuildContext context) {
    final autenticado =
        context.select<AuthController, bool>((a) => a.autenticado);
    return autenticado ? const HomeShell() : const LoginPage();
  }
}
