import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formato.dart';
import '../../data/modelos.dart';
import '../../state/catalogo_controller.dart';
import '../widgets/comunes.dart';
import 'pago_page.dart';

class CatalogoPage extends StatefulWidget {
  const CatalogoPage({super.key});

  @override
  State<CatalogoPage> createState() => _CatalogoPageState();
}

class _CatalogoPageState extends State<CatalogoPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<CatalogoController>().cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final catalogo = context.watch<CatalogoController>();
    final tema = Theme.of(context);

    return ContenedorAncho(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text('¿Qué quieres pagar hoy?',
              style: tema.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          TextField(
            onChanged: catalogo.buscar,
            decoration: const InputDecoration(
              hintText: 'Buscar proveedor o producto',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: CategoriaFiltro.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = CategoriaFiltro.values[index];
                final seleccionada = catalogo.categoria == cat;
                return ChoiceChip(
                  avatar: Icon(
                    _iconoCategoria(cat),
                    size: 18,
                    color: seleccionada
                        ? tema.colorScheme.onPrimary
                        : tema.colorScheme.primary,
                  ),
                  label: Text(cat.etiqueta),
                  selected: seleccionada,
                  onSelected: (_) => catalogo.filtrarCategoria(cat),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Expanded(child: _contenido(context, catalogo)),
        ],
      ),
    );
  }

  Widget _contenido(BuildContext contexto, CatalogoController catalogo) {
    switch (catalogo.estado) {
      case EstadoCarga.inicial:
      case EstadoCarga.cargando:
        return const Center(child: CircularProgressIndicator());
      case EstadoCarga.error:
        return EstadoVacio(
          icono: Icons.cloud_off_rounded,
          titulo: 'No se pudo cargar el catálogo',
          mensaje: catalogo.error,
          accion: FilledButton.icon(
            onPressed: () => catalogo.cargar(forzar: true),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Reintentar'),
          ),
        );
      case EstadoCarga.listo:
        final lista = catalogo.visibles;
        if (lista.isEmpty) {
          return const EstadoVacio(
            icono: Icons.search_off_rounded,
            titulo: 'No encontramos resultados',
            mensaje: 'Prueba con otro nombre o cambia el filtro.',
          );
        }
        return RefreshIndicator(
          onRefresh: () => catalogo.cargar(forzar: true),
          child: GridView.builder(
            padding: const EdgeInsets.only(bottom: 24),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 260,
              mainAxisExtent: 168,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: lista.length,
            itemBuilder: (_, i) => _TarjetaProveedor(proveedor: lista[i]),
          ),
        );
    }
  }
}

class _TarjetaProveedor extends StatelessWidget {
  const _TarjetaProveedor({required this.proveedor});

  final Proveedor proveedor;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esRecarga = proveedor.tipoPago == TipoPago.recarga;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ProveedorPage(proveedor: proveedor),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProveedorLogo(
                    nombre: proveedor.nombre,
                    logoUrl: proveedor.logoUrl,
                    tamano: 48,
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: esRecarga
                          ? const Color(0xFF00D2FF).withValues(alpha: 0.15)
                          : const Color(0xFF0066FF).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: esRecarga
                            ? const Color(0xFF00D2FF).withValues(alpha: 0.4)
                            : const Color(0xFF0066FF).withValues(alpha: 0.5),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      esRecarga ? 'RECARGA' : 'SERVICIO',
                      style: TextStyle(
                        color: esRecarga ? const Color(0xFF00D2FF) : const Color(0xFF60A5FA),
                        fontWeight: FontWeight.w800,
                        fontSize: 9,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                proveedor.nombre,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: tema.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${proveedor.productos.length} ${proveedor.productos.length == 1 ? 'opción' : 'opciones disponibles'}',
                style: tema.textTheme.bodySmall?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Productos de un proveedor: aquí se elige cuál pagar.
class ProveedorPage extends StatelessWidget {
  const ProveedorPage({super.key, required this.proveedor});

  final Proveedor proveedor;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(proveedor.nombre)),
      body: ContenedorAncho(
        anchoMaximo: 760,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Row(
              children: [
                ProveedorLogo(
                    nombre: proveedor.nombre, logoUrl: proveedor.logoUrl, tamano: 64),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(proveedor.nombre,
                          style: tema.textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      Text(proveedor.tipoPago.etiqueta,
                          style: tema.textTheme.bodyMedium?.copyWith(
                              color: tema.colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
              ],
            ),
            if ((proveedor.productos.first.leyenda ?? '').isNotEmpty) ...[
              const SizedBox(height: 16),
              BannerMensaje(
                texto: proveedor.productos.first.leyenda!,
                icono: Icons.info_outline_rounded,
                esError: false,
              ),
            ],
            const SizedBox(height: 20),
            Text('Elige una opción',
                style: tema.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            for (final producto in proveedor.productos)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    title: Text(producto.nombreProducto.isEmpty
                        ? proveedor.nombre
                        : producto.nombreProducto),
                    subtitle: Text(producto.precioFijo
                        ? 'Monto fijo'
                        : 'Tú eliges el monto'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (producto.precioFijo)
                          Text(formatearMonto(producto.precio),
                              style: tema.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700)),
                        const SizedBox(width: 8),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PagoPage(producto: producto),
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
}

IconData _iconoCategoria(CategoriaFiltro cat) {
  switch (cat) {
    case CategoriaFiltro.todos:
      return Icons.apps_rounded;
    case CategoriaFiltro.recargas:
      return Icons.phone_android_rounded;
    case CategoriaFiltro.luz:
      return Icons.electric_bolt_rounded;
    case CategoriaFiltro.agua:
      return Icons.water_drop_rounded;
    case CategoriaFiltro.gas:
      return Icons.local_fire_department_rounded;
    case CategoriaFiltro.internetTv:
      return Icons.wifi_rounded;
    case CategoriaFiltro.entretenimiento:
      return Icons.sports_esports_rounded;
    case CategoriaFiltro.gobierno:
      return Icons.account_balance_rounded;
    case CategoriaFiltro.otros:
      return Icons.receipt_long_rounded;
  }
}
