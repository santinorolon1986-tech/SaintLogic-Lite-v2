import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/logistics_service.dart';
import '../utils/theme.dart';

class ConsultingScreen extends StatefulWidget {
  const ConsultingScreen({super.key});

  @override
  State<ConsultingScreen> createState() => _ConsultingScreenState();
}

class _ConsultingScreenState extends State<ConsultingScreen> {
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();
  String _selectedSector = 'Operaciones';
  String? _attachedVideoName;
  bool _isRecordingSimulated = false;

  final List<String> _sectors = ['Operaciones', 'Sistemas', 'Marketing', 'Gerencia', 'Seguridad'];

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _simulateVideoRecording() async {
    setState(() {
      _isRecordingSimulated = true;
    });

    // Simulamos que el usuario está grabando un video por 3 segundos
    await Future.delayed(const Duration(seconds: 3));

    if (mounted) {
      setState(() {
        _isRecordingSimulated = false;
        _attachedVideoName = 'consultoria_${_selectedSector.toLowerCase()}_${DateTime.now().millisecondsSinceEpoch}.mp4';
      });
      
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('¡Video grabado y adjuntado con éxito!'),
        backgroundColor: AppTheme.successColor,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  void _saveAudit(LogisticsService service) {
    if (_titleController.text.trim().isEmpty || _notesController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Por favor completa todos los campos'),
        backgroundColor: AppTheme.errorColor,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }

    service.addConsultingAudit(
      _titleController.text.trim(),
      _selectedSector,
      _notesController.text.trim(),
      _attachedVideoName,
    );

    // Limpiar form
    _titleController.clear();
    _notesController.clear();
    setState(() {
      _attachedVideoName = null;
      _selectedSector = 'Operaciones';
    });

    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Auditoría registrada y enviada a revisión'),
      backgroundColor: AppTheme.successColor,
      behavior: SnackBarBehavior.floating,
    ));
  }

  void _playMockVideo(ConsultingAudit audit) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.black,
        contentPadding: EdgeInsets.zero,
        titlePadding: const EdgeInsets.all(16),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                audit.title,
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.pop(ctx),
            )
          ],
        ),
        content: AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Fondo simulado de reproductor de video
              Container(
                color: const Color(0xFF0F172A),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.videocam_rounded, size: 48, color: AppTheme.primaryColor.withValues(alpha: 0.8)),
                      const SizedBox(height: 12),
                      Text(
                        'Reproduciendo: ${audit.videoName ?? 'video.mp4'}',
                        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Sector: ${audit.sector} • Estado: ${audit.status}',
                        style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
              // Simulación de barra de progreso y play
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  color: Colors.black54,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.pause, color: Colors.white, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: 0.35,
                          backgroundColor: Colors.white24,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text('0:12 / 0:35', style: TextStyle(color: Colors.white, fontSize: 11)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final service = context.watch<LogisticsService>();
    final isDesktop = MediaQuery.sizeOf(context).width >= 1024;

    Widget formPanel() {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Nueva Grabación de Consultoría', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 16),
              
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Título del hallazgo',
                  hintText: 'Ej. Obstrucción en pasillo A',
                ),
              ),
              const SizedBox(height: 14),

              DropdownButtonFormField<String>(
                initialValue: _selectedSector,
                dropdownColor: AppTheme.surfaceColor,
                decoration: const InputDecoration(labelText: 'Sector Auditado'),
                items: _sectors.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                onChanged: (v) => setState(() => _selectedSector = v!),
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notas / Observaciones',
                  hintText: 'Describe el problema y las posibles soluciones de mejora...',
                ),
              ),
              const SizedBox(height: 18),

              // Botón de Video
              if (_isRecordingSimulated)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.errorColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.errorColor.withValues(alpha: 0.3)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.circle, color: AppTheme.errorColor, size: 12),
                      SizedBox(width: 8),
                      Text('GRABANDO VIDEO CON CELULAR... (Simulación)', style: TextStyle(color: AppTheme.errorColor, fontWeight: FontWeight.bold, fontSize: 12)),
                    ],
                  ),
                )
              else
                OutlinedButton.icon(
                  onPressed: _simulateVideoRecording,
                  icon: Icon(_attachedVideoName != null ? Icons.videocam_rounded : Icons.camera_alt_outlined),
                  label: Text(_attachedVideoName != null ? 'Re-grabar Video' : 'Grabar Video con Celular'),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: _attachedVideoName != null ? AppTheme.successColor : AppTheme.textMuted,
                      width: 1.5,
                    ),
                    foregroundColor: _attachedVideoName != null ? AppTheme.successColor : AppTheme.textPrimary,
                  ),
                ),
              if (_attachedVideoName != null) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check_circle_rounded, color: AppTheme.successColor, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Adjunto: $_attachedVideoName',
                        style: const TextStyle(color: AppTheme.successColor, fontSize: 11),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),

              // Botón Guardar
              ElevatedButton.icon(
                onPressed: () => _saveAudit(service),
                icon: const Icon(Icons.send_rounded, size: 18),
                label: const Text('Registrar Auditoría'),
              ),
            ],
          ),
        ),
      );
    }

    Widget listPanel() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Auditorías y Mejoras Grabadas', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 14),
          Expanded(
            child: service.audits.isEmpty
                ? const Center(child: Text('No hay auditorías registradas', style: TextStyle(color: AppTheme.textMuted)))
                : ListView.builder(
                    itemCount: service.audits.length,
                    itemBuilder: (context, index) {
                      final audit = service.audits[index];
                      Color statusColor = AppTheme.warningColor;
                      if (audit.status == 'Analizado') statusColor = AppTheme.successColor;
                      if (audit.status == 'En Progreso') statusColor = AppTheme.accentColor;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(audit.sector,
                                        style: const TextStyle(color: AppTheme.primaryColor, fontSize: 11, fontWeight: FontWeight.bold)),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: statusColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      audit.status,
                                      style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(audit.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary)),
                              const SizedBox(height: 6),
                              Text(audit.notes, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.4)),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Fecha: ${audit.date.day}/${audit.date.month}/${audit.date.year}',
                                    style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
                                  ),
                                  if (audit.videoName != null)
                                    ElevatedButton.icon(
                                      onPressed: () => _playMockVideo(audit),
                                      icon: const Icon(Icons.play_arrow_rounded, size: 14),
                                      label: const Text('Ver Video', style: TextStyle(fontSize: 11)),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppTheme.accentColor.withValues(alpha: 0.15),
                                        foregroundColor: AppTheme.accentColor,
                                        minimumSize: const Size(0, 28),
                                        padding: const EdgeInsets.symmetric(horizontal: 10),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                      ),
                                    )
                                  else
                                    const Text('Sin video adjunto', style: TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Padding(
        padding: EdgeInsets.all(isDesktop ? 32 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isDesktop) ...[
              Text('Consultoría y Registro de Mejoras', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Graba videos del depósito y sectores operativos para realizar consultorías, auditorías y propuestas de orden.',
                  style: theme.textTheme.bodyMedium),
              const SizedBox(height: 20),
            ],

            Expanded(
              child: isDesktop
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 4, child: SingleChildScrollView(child: formPanel())),
                        const SizedBox(width: 24),
                        Expanded(flex: 6, child: listPanel()),
                      ],
                    )
                  : Column(
                      children: [
                        formPanel(),
                        const SizedBox(height: 18),
                        Expanded(child: listPanel()),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
