import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/logistics_service.dart';
import '../utils/theme.dart';
import '../widgets/responsive_layout.dart';
import 'inventory_screen.dart';
import 'login_screen.dart';
import 'wms_screen.dart';
import 'sales_dashboard_screen.dart';
import 'consulting_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  final List<_NavItem> _navItems = const [
    _NavItem(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard_rounded, label: 'Dashboard'),
    _NavItem(icon: Icons.inventory_2_outlined, activeIcon: Icons.inventory_2_rounded, label: 'Inventario'),
    _NavItem(icon: Icons.grid_view_outlined, activeIcon: Icons.grid_view_rounded, label: 'WMS'),
    _NavItem(icon: Icons.point_of_sale_outlined, activeIcon: Icons.point_of_sale_rounded, label: 'Ventas'),
    _NavItem(icon: Icons.videocam_outlined, activeIcon: Icons.videocam_rounded, label: 'Consultoría'),
  ];

  void _onNavTap(int index) => setState(() => _selectedIndex = index);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthService>();

    final List<Widget> screens = [
      _DashboardHome(onModuleTap: _onNavTap),
      const InventoryScreen(),
      const WmsScreen(),
      const SalesDashboardScreen(),
      const ConsultingScreen(),
    ];

    return ResponsiveLayout(
      // ── MÓVIL: BottomNavigationBar ──
      mobileBody: Scaffold(
        appBar: AppBar(
          title: Text(_navItems[_selectedIndex].label,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout_rounded),
              tooltip: 'Cerrar sesión',
              onPressed: () => _confirmSignOut(context, auth),
            ),
          ],
        ),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: screens[_selectedIndex],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _onNavTap,
          backgroundColor: AppTheme.surfaceColor,
          indicatorColor: AppTheme.primaryColor.withValues(alpha: 0.15),
          destinations: _navItems
              .map((item) => NavigationDestination(
                    icon: Icon(item.icon),
                    selectedIcon: Icon(item.activeIcon, color: AppTheme.primaryColor),
                    label: item.label,
                  ))
              .toList(),
        ),
      ),

      // ── DESKTOP: Sidebar + Contenido ──
      desktopBody: Scaffold(
        body: Row(
          children: [
            // Sidebar
            Container(
              width: 240,
              color: const Color(0xFF0A0E1A),
              child: Column(
                children: [
                  // Logo
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.inventory_2_outlined,
                              color: AppTheme.primaryColor, size: 22),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('SaintLogic',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: AppTheme.textPrimary)),
                            Text('LITE',
                                style: TextStyle(
                                    color: AppTheme.primaryColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 2)),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Info empresa
                  Container(
                    margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                          child: Text(
                            (auth.currentUser?.name ?? 'U')[0].toUpperCase(),
                            style: const TextStyle(
                                color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(auth.currentUser?.name ?? 'Usuario',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textPrimary),
                                  overflow: TextOverflow.ellipsis),
                              Text(auth.currentUser?.companyName ?? 'Empresa',
                                  style: const TextStyle(
                                      fontSize: 11, color: AppTheme.textMuted),
                                  overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text('MENÚ PRINCIPAL',
                          style: TextStyle(
                              fontSize: 10,
                              letterSpacing: 1.5,
                              color: AppTheme.textMuted,
                              fontWeight: FontWeight.bold)),
                    ),
                  ),

                  // Items de navegación
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      itemCount: _navItems.length,
                      itemBuilder: (context, index) {
                        final item = _navItems[index];
                        final isSelected = _selectedIndex == index;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => _onNavTap(index),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppTheme.primaryColor.withValues(alpha: 0.12)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      isSelected ? item.activeIcon : item.icon,
                                      size: 20,
                                      color: isSelected
                                          ? AppTheme.primaryColor
                                          : AppTheme.textMuted,
                                    ),
                                    const SizedBox(width: 12),
                                    Text(item.label,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: isSelected
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          color: isSelected
                                              ? AppTheme.textPrimary
                                              : AppTheme.textMuted,
                                        )),
                                    if (isSelected)
                                      Expanded(
                                        child: Align(
                                          alignment: Alignment.centerRight,
                                          child: Container(
                                            width: 5,
                                            height: 5,
                                            decoration: const BoxDecoration(
                                              color: AppTheme.primaryColor,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Botón cerrar sesión
                  Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => _confirmSignOut(context, auth),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            border: Border.all(
                                color: AppTheme.textMuted.withValues(alpha: 0.2)),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.logout_rounded, size: 18, color: AppTheme.textMuted),
                              SizedBox(width: 12),
                              Text('Cerrar Sesión',
                                  style: TextStyle(fontSize: 14, color: AppTheme.textMuted)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Contenido principal
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: screens[_selectedIndex],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmSignOut(BuildContext context, AuthService auth) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Text('Cerrar Sesión'),
        content: const Text('¿Estás seguro de que deseas salir?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await auth.signOut();
              if (context.mounted) {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
              }
            },
            child: const Text('Salir'),
          ),
        ],
      ),
    );
  }
}

// ── Elementos de navegación ──
class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem({required this.icon, required this.activeIcon, required this.label});
}

// ── Pantalla de inicio del Dashboard ──
class _DashboardHome extends StatelessWidget {
  final void Function(int index) onModuleTap;
  const _DashboardHome({required this.onModuleTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthService>();
    final logistics = context.watch<LogisticsService>();
    final isDesktop = MediaQuery.sizeOf(context).width >= 1024;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SingleChildScrollView(
        padding: EdgeInsets.all(isDesktop ? 32 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Encabezado
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '¡Hola, ${auth.currentUser?.name ?? 'Usuario'}!',
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text('Bienvenido a tu panel de control',
                        style: theme.textTheme.bodyMedium),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.06)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.circle, size: 8, color: Color(0xFF10B981)),
                      const SizedBox(width: 8),
                      Text('Modo Demo',
                          style: theme.textTheme.bodyMedium?.copyWith(
                              color: const Color(0xFF10B981), fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),

            // KPIs principales en tiempo real
            LayoutBuilder(
              builder: (context, constraints) {
                final crossAxisCount = constraints.maxWidth > 700 ? 4 : 2;
                return GridView.count(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: constraints.maxWidth > 700 ? 1.8 : 1.4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _KpiCard(
                      title: 'Productos',
                      value: '${logistics.totalProductsCount}',
                      subtitle: 'en catálogo',
                      icon: Icons.inventory_2_rounded,
                      color: const Color(0xFF6366F1),
                    ),
                    _KpiCard(
                      title: 'Posiciones',
                      value: '${logistics.warehouseOccupationPercentage.toStringAsFixed(1)}%',
                      subtitle: 'ocupadas',
                      icon: Icons.grid_view_rounded,
                      color: const Color(0xFF38BDF8),
                    ),
                    _KpiCard(
                      title: 'Ventas Hoy',
                      value: '\$${logistics.totalFacturadoHistorico.toStringAsFixed(0)}',
                      subtitle: '${logistics.totalSalesCount} transacciones',
                      icon: Icons.point_of_sale_rounded,
                      color: const Color(0xFF10B981),
                    ),
                    _KpiCard(
                      title: 'Bajo Stock',
                      value: '${logistics.lowStockCount}',
                      subtitle: 'productos urgentes',
                      icon: Icons.warning_amber_rounded,
                      color: const Color(0xFFEF4444),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 28),

            // Accesos rápidos a módulos
            Text('Módulos', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final crossAxisCount = constraints.maxWidth > 700 ? 4 : 2;
                return GridView.count(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 1.15,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _ModuleCard(title: 'Inventario', subtitle: 'Stock y productos', icon: Icons.inventory_2_rounded, color: const Color(0xFF6366F1), onTap: () => onModuleTap(1)),
                    _ModuleCard(title: 'WMS', subtitle: 'Posiciones y ubicaciones', icon: Icons.grid_view_rounded, color: const Color(0xFF38BDF8), onTap: () => onModuleTap(2)),
                    _ModuleCard(title: 'Ventas', subtitle: 'Caja y punto de venta', icon: Icons.point_of_sale_rounded, color: const Color(0xFF10B981), onTap: () => onModuleTap(3)),
                    _ModuleCard(title: 'Consultoría', subtitle: 'Grabación de mejoras', icon: Icons.videocam_rounded, color: const Color(0xFFF59E0B), onTap: () => onModuleTap(4)),
                  ],
                );
              },
            ),
            const SizedBox(height: 28),

            // Últimos movimientos (simulados)
            Text('Últimos Movimientos', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            Card(
              child: Column(
                children: [
                  _MovementTile(tipo: 'Ingreso', producto: 'Cajas cartón 20x30', cantidad: '+50 ud.', hora: 'Hace 15 min', color: const Color(0xFF10B981)),
                  _MovementTile(tipo: 'Venta', producto: 'Cinta adhesiva transparente', cantidad: '-12 ud.', hora: 'Hace 32 min', color: const Color(0xFF38BDF8)),
                  _MovementTile(tipo: 'Reubicación', producto: 'Pallets plásticos', cantidad: '20 ud.', hora: 'Hace 1 hora', color: const Color(0xFFF59E0B)),
                  _MovementTile(tipo: 'Ajuste', producto: 'Guantes de nitrilo', cantidad: '-3 ud.', hora: 'Hace 2 horas', color: const Color(0xFFEF4444), isLast: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _KpiCard({required this.title, required this.value, required this.subtitle, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: color),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
              Text(subtitle, style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ModuleCard({required this.title, required this.subtitle, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surfaceColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.15)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 22, color: color),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary)),
                  const SizedBox(height: 3),
                  Text(subtitle, style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MovementTile extends StatelessWidget {
  final String tipo;
  final String producto;
  final String cantidad;
  final String hora;
  final Color color;
  final bool isLast;

  const _MovementTile({
    required this.tipo, required this.producto, required this.cantidad,
    required this.hora, required this.color, this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(tipo, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(producto, style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary)),
              ),
              Text(cantidad, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(width: 12),
              Text(hora, style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
            ],
          ),
        ),
        if (!isLast) const Divider(height: 1, color: Color(0xFF1E293B)),
      ],
    );
  }
}
