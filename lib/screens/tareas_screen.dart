import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import '../services/auth_service.dart';
import '../models/tarea.dart';
import '../utils/theme.dart';

class TareasScreen extends StatefulWidget {
  const TareasScreen({super.key});

  @override
  State<TareasScreen> createState() => _TareasScreenState();
}

class _TareasScreenState extends State<TareasScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<DatabaseService?>(context);
    final auth = Provider.of<AuthService>(context);

    if (db == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final userEmail = auth.user?.email ?? 'Operador';
    final isDesktop = MediaQuery.sizeOf(context).width >= 1024;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Tareas Operativas', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: AppTheme.surfaceColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_task, color: AppTheme.primaryColor),
            onPressed: () => _showAddTaskDialog(context, db, userEmail),
            tooltip: 'Crear Tarea',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<List<Tarea>>(
        stream: db.getTareasStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final tasks = snapshot.data ?? [];

          // Filtrar por tab: 0 -> Pendientes, 1 -> Todas
          List<Tarea> tabFiltered = [];
          if (_tabController.index == 0) {
            tabFiltered = tasks.where((t) => t.estado.toLowerCase() == 'pendiente').toList();
          } else {
            tabFiltered = tasks;
          }

          // Filtrar por buscador
          final filteredTasks = tabFiltered.where((t) {
            final matchesQuery = t.titulo.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                t.descripcion.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                t.tipo.toLowerCase().contains(_searchQuery.toLowerCase());
            return matchesQuery;
          }).toList();

          return Padding(
            padding: EdgeInsets.all(isDesktop ? 32.0 : 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // BUSCADOR Y PESTAÑAS
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (val) => setState(() => _searchQuery = val),
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Buscar tarea por título o descripción...',
                          prefixIcon: const Icon(Icons.search, size: 18, color: AppTheme.textSecondary),
                          contentPadding: const EdgeInsets.symmetric(vertical: 12),
                          fillColor: AppTheme.surfaceColor,
                          filled: true,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // TabBar de Estados
                TabBar(
                  controller: _tabController,
                  isScrollable: false,
                  labelColor: AppTheme.primaryColor,
                  unselectedLabelColor: AppTheme.textSecondary,
                  indicatorColor: AppTheme.primaryColor,
                  dividerColor: Colors.white10,
                  tabs: const [
                    Tab(text: 'PENDIENTES'),
                    Tab(text: 'TODAS LAS TAREAS'),
                  ],
                ),
                const SizedBox(height: 20),

                // LISTA DE TARJETAS DE TAREA
                Expanded(
                  child: filteredTasks.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.assignment_turned_in_outlined, size: 48, color: AppTheme.textMuted),
                              SizedBox(height: 12),
                              Text('No se registran tareas en este estado', style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: filteredTasks.length,
                          itemBuilder: (context, idx) {
                            final t = filteredTasks[idx];
                            final isPending = t.estado.toLowerCase() == 'pendiente';

                            Color priorityColor = AppTheme.successColor;
                            if (t.prioridad == 'alta') priorityColor = AppTheme.errorColor;
                            if (t.prioridad == 'media') priorityColor = AppTheme.warningColor;

                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceColor,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isPending ? priorityColor.withOpacity(0.12) : Colors.white.withOpacity(0.02),
                                  width: 1.2,
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Icono indicador de tipo
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: priorityColor.withOpacity(0.08),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      _getTaskIcon(t.tipo),
                                      size: 18,
                                      color: priorityColor,
                                    ),
                                  ),
                                  const SizedBox(width: 14),

                                  // Detalle
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              t.titulo,
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                                color: Colors.white,
                                                decoration: isPending ? TextDecoration.none : TextDecoration.lineThrough,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: priorityColor.withOpacity(0.1),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                t.prioridad.toUpperCase(),
                                                style: TextStyle(fontSize: 8, color: priorityColor, fontWeight: FontWeight.bold),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          t.descripcion,
                                          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            const Icon(Icons.person_outline, size: 12, color: AppTheme.textMuted),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Asignado: ${t.asignadoA}',
                                              style: const TextStyle(fontSize: 10, color: AppTheme.textMuted, fontWeight: FontWeight.w500),
                                            ),
                                            const SizedBox(width: 16),
                                            const Icon(Icons.calendar_today, size: 10, color: AppTheme.textMuted),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Creado: ${DateFormat('dd/MM HH:mm').format(t.creadoEn)}h',
                                              style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                                            ),
                                            if (!isPending && t.completadoEn != null) ...[
                                              const SizedBox(width: 16),
                                              const Icon(Icons.check_circle_outline, size: 10, color: AppTheme.successColor),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Fin: ${DateFormat('dd/MM HH:mm').format(t.completadoEn!)}h',
                                                style: const TextStyle(fontSize: 10, color: AppTheme.successColor, fontWeight: FontWeight.w500),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Accion completar
                                  if (isPending)
                                    IconButton(
                                      icon: const Icon(Icons.check_circle, color: AppTheme.successColor, size: 28),
                                      onPressed: () async {
                                        try {
                                          await db.completarTarea(t.id);
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              const SnackBar(content: Text('Tarea completada ✓'), backgroundColor: AppTheme.successColor),
                                            );
                                          }
                                        } catch (e) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text('Error al completar tarea: $e'), backgroundColor: AppTheme.errorColor),
                                            );
                                          }
                                        }
                                      },
                                      tooltip: 'Marcar como Completada',
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  IconData _getTaskIcon(String tipo) {
    switch (tipo.toLowerCase()) {
      case 'picking':
        return Icons.shopping_basket_outlined;
      case 'reposicion':
        return Icons.unarchive_outlined;
      case 'traslado':
        return Icons.local_shipping_outlined;
      default:
        return Icons.assignment_outlined;
    }
  }

  void _showAddTaskDialog(BuildContext context, DatabaseService db, String userEmail) {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final assignedController = TextEditingController(text: userEmail);
    String tipo = 'picking';
    String prioridad = 'media';

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Crear Nueva Tarea', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Título de la Tarea',
                      prefixIcon: Icon(Icons.assignment, color: AppTheme.textSecondary),
                    ),
                    validator: (v) => v!.isEmpty ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descController,
                    maxLines: 2,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Descripción / Instrucciones',
                      prefixIcon: Icon(Icons.description, color: AppTheme.textSecondary),
                    ),
                    validator: (v) => v!.isEmpty ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: tipo,
                    dropdownColor: AppTheme.surfaceColor,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Tipo de Operación',
                      prefixIcon: Icon(Icons.merge_type, color: AppTheme.textSecondary),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'picking', child: Text('Picking (Recolección)')),
                      DropdownMenuItem(value: 'reposicion', child: Text('Reposición de stock')),
                      DropdownMenuItem(value: 'traslado', child: Text('Traslado interno')),
                    ],
                    onChanged: (val) {
                      tipo = val ?? 'picking';
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: prioridad,
                    dropdownColor: AppTheme.surfaceColor,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Prioridad',
                      prefixIcon: Icon(Icons.priority_high, color: AppTheme.textSecondary),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'alta', child: Text('Alta')),
                      DropdownMenuItem(value: 'media', child: Text('Media')),
                      DropdownMenuItem(value: 'baja', child: Text('Baja')),
                    ],
                    onChanged: (val) {
                      prioridad = val ?? 'media';
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: assignedController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Asignada A (Email/ID)',
                      prefixIcon: Icon(Icons.person, color: AppTheme.textSecondary),
                    ),
                    validator: (v) => v!.isEmpty ? 'Requerido' : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar', style: TextStyle(color: AppTheme.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final tarea = Tarea(
                    id: '',
                    titulo: titleController.text.trim(),
                    descripcion: descController.text.trim(),
                    tipo: tipo,
                    prioridad: prioridad,
                    asignadoA: assignedController.text.trim(),
                    estado: 'pendiente',
                    creadoEn: DateTime.now(),
                  );

                  try {
                    await db.crearTarea(tarea);
                    if (context.mounted) Navigator.pop(context);
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error al crear tarea: $e'), backgroundColor: AppTheme.errorColor),
                      );
                    }
                  }
                }
              },
              child: const Text('Asignar Tarea'),
            ),
          ],
        );
      },
    );
  }
}
