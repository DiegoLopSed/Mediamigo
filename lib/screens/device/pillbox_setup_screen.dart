//* Configuración y pruebas del Pastillero MediAmigo — UI 70+.
//? La vinculación inicial vive en PillboxPairingWizardScreen.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/constants/spacing.dart';
import '../../core/routing/app_routes.dart';
import '../../models/pillbox_compartment.dart';
import '../../models/pillbox_network_kind.dart';
import '../../presentation/providers/pillbox_status_provider.dart';
import '../../presentation/widgets/feedback/mediamigo_loader.dart';
import '../../presentation/widgets/layout/standard_page_scaffold.dart';
import '../../services/device/pillbox_client.dart';
import '../../services/device/pillbox_config_service.dart';
import '../../services/device/pillbox_discovery_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/accessible_text_field.dart';

class PillboxSetupScreen extends ConsumerStatefulWidget {
  const PillboxSetupScreen({super.key});

  @override
  ConsumerState<PillboxSetupScreen> createState() => _PillboxSetupScreenState();
}

class _PillboxSetupScreenState extends ConsumerState<PillboxSetupScreen> {
  final _hostController = TextEditingController();
  final _config = PillboxConfigService.instance;
  final _client = PillboxClient.instance;
  final _discovery = PillboxDiscoveryService.instance;

  bool _enabled = false;
  bool _loading = true;
  bool _busy = false;
  bool _discovering = false;
  bool? _connected;
  String? _status;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final host = await _config.getHost();
    final enabled = await _config.isEnabled();
    if (!mounted) return;
    setState(() {
      _hostController.text = host ?? '';
      _enabled = enabled;
      _loading = false;
    });

    if (host != null && host.isNotEmpty) {
      final result = await _client.testConnection();
      if (!mounted) return;
      setState(() {
        _connected = result.ok;
        _status = result.ok
            ? 'Pastillero conectado y listo'
            : 'Sin respuesta. Toque «Buscar de nuevo» o «Volver a vincular».';
      });
    } else {
      setState(() {
        _connected = false;
        _status = 'Aún no hay pastillero vinculado.';
      });
    }
  }

  Future<void> _discover() async {
    setState(() {
      _discovering = true;
      _busy = true;
      _connected = null;
      _status = 'Buscando pastillero en su Wi‑Fi...';
    });

    final kind = await _config.getNetworkKind();
    final result = await _discovery.discoverAndConnect(
      networkKind: kind ?? PillboxNetworkKind.home,
      onProgress: (msg) {
        if (!mounted) return;
        setState(() => _status = msg);
      },
    );

    if (!mounted) return;
    setState(() {
      _discovering = false;
      _busy = false;
      _connected = result.ok;
      _status = result.message;
      if (result.ok && result.host != null) {
        _hostController.text = result.host!;
        _enabled = true;
      }
    });
    ref.invalidate(pillboxStatusProvider);
  }

  void _openPairingWizard() {
    context.push(AppRoutes.pillboxPair).then((_) {
      ref.invalidate(pillboxStatusProvider);
      _load();
    });
  }

  @override
  void dispose() {
    _hostController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final host = _hostController.text.trim();
    if (host.isEmpty) {
      setState(() {
        _status = 'Escriba el número de red o use «Volver a vincular».';
        _connected = false;
      });
      return;
    }

    setState(() => _busy = true);
    await _config.save(host: host, enabled: _enabled);
    ref.invalidate(pillboxStatusProvider);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = 'Configuración guardada.';
    });
  }

  Future<void> _test() async {
    await _save();
    setState(() {
      _busy = true;
      _status = 'Probando conexión...';
      _connected = null;
    });
    final result = await _client.testConnection();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _connected = result.ok;
      _status = result.ok ? 'Pastillero conectado y listo' : result.message;
    });
  }

  Future<void> _run(
    Future<PillboxResult> Function() action,
    String okMsg,
  ) async {
    setState(() {
      _busy = true;
      _status = null;
    });
    final result = await action();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = result.ok ? okMsg : result.message;
      if (!result.ok) _connected = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const MediAmigoLoadingPage(message: 'Cargando pastillero…');
    }

    return StandardPageScaffold(
      title: 'Mi pastillero',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _HeroBanner(connected: _connected, enabled: _enabled),
          const SizedBox(height: AppSpacing.lg),
          _SectionCard(
            title: 'Vínculo',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Usar pastillero',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Al sonar una alarma, gira la casilla y enciende la luz',
                    style: TextStyle(fontSize: 16),
                  ),
                  value: _enabled,
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.primary,
                  onChanged: (v) => setState(() => _enabled = v),
                ),
                const SizedBox(height: AppSpacing.sm),
                FilledButton.icon(
                  onPressed: (_busy || _discovering) ? null : _discover,
                  icon: _discovering
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Symbols.wifi_find, size: 28),
                  label: Text(
                    _discovering ? 'Buscando...' : 'Buscar de nuevo',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    backgroundColor: AppColors.primary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _openPairingWizard,
                  icon: const Icon(Symbols.link, size: 26),
                  label: const Text(
                    'Volver a vincular',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    side: const BorderSide(color: AppColors.primary, width: 2),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Celular y pastillero deben compartir la misma Wi‑Fi '
                  '(casa, Hotspot o red del lugar).',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 16,
                      ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AccessibleTextField(
                  label: 'Número de red (opcional)',
                  controller: _hostController,
                  hint: 'Solo si un técnico se lo indica',
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _busy ? null : _save,
                        child: const Text('Guardar'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: _busy ? null : _test,
                        child: const Text('Probar'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _SectionCard(
            title: 'Probar casillas A–H',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Toque una casilla para girar el pastillero y cambiar el color.',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: AppSpacing.md),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 4,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.92,
                  children: [
                    for (final c in PillboxCompartment.all)
                      _CompartmentButton(
                        compartment: c,
                        enabled: !_busy,
                        onTap: () => _run(
                          () => _client.activateCompartment(c.letter),
                          'Casilla ${c.letter} (${c.colorName}) activada',
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _SectionCard(
            title: 'Pantalla y báscula',
            child: Column(
              children: [
                _ActionTile(
                  icon: Symbols.medication,
                  label: 'Hora de pastilla',
                  onTap: _busy
                      ? null
                      : () => _run(
                            () => _client.showImage('pastilla'),
                            'Imagen: hora de pastilla',
                          ),
                ),
                _ActionTile(
                  icon: Symbols.check_circle,
                  label: 'Muy bien',
                  onTap: _busy
                      ? null
                      : () => _run(
                            () => _client.showImage('bien'),
                            'Imagen: muy bien',
                          ),
                ),
                _ActionTile(
                  icon: Symbols.sentiment_satisfied,
                  label: 'Carita feliz',
                  onTap: _busy
                      ? null
                      : () => _run(
                            () => _client.showImage('feliz'),
                            'Imagen: carita feliz',
                          ),
                ),
                _ActionTile(
                  icon: Symbols.light_off,
                  label: 'Apagar LEDs',
                  onTap: _busy
                      ? null
                      : () => _run(_client.turnOffLeds, 'LEDs apagados'),
                ),
                _ActionTile(
                  icon: Symbols.scale,
                  label: 'Tarar báscula',
                  onTap: _busy
                      ? null
                      : () => _run(_client.tare, 'Báscula tarada'),
                ),
              ],
            ),
          ),
          if (_status != null) ...[
            const SizedBox(height: AppSpacing.lg),
            _StatusBanner(message: _status!, ok: _connected),
          ],
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.connected, required this.enabled});

  final bool? connected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final Color accent;
    final String label;
    final IconData icon;

    if (!enabled) {
      accent = AppColors.textSecondary;
      label = 'Pastillero desactivado';
      icon = Symbols.power_settings_new;
    } else if (connected == true) {
      accent = AppColors.success;
      label = 'Conectado';
      icon = Symbols.wifi;
    } else if (connected == false) {
      accent = AppColors.error;
      label = 'Sin conexión';
      icon = Symbols.wifi_off;
    } else {
      accent = AppColors.primary;
      label = 'Listo para configurar';
      icon = Symbols.devices;
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.12),
            AppColors.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.35), width: 2),
      ),
      child: Column(
        children: [
          Icon(icon, size: 56, color: accent),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Pastillero MediAmigo',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: accent, width: 1.5),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: accent,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Celular y pastillero en la misma Wi‑Fi: casa, Hotspot o red del lugar.',
            style: Theme.of(context).textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

class _CompartmentButton extends StatelessWidget {
  const _CompartmentButton({
    required this.compartment,
    required this.enabled,
    required this.onTap,
  });

  final PillboxCompartment compartment;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = compartment.letter == 'A' ||
            compartment.letter == 'F' ||
            compartment.letter == 'G'
        ? Colors.black
        : Colors.white;

    return Material(
      color: compartment.color,
      borderRadius: BorderRadius.circular(14),
      elevation: 2,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.black26, width: 2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                compartment.letter,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: fg,
                ),
              ),
              Text(
                compartment.colorName,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border, width: 2),
            ),
            child: Row(
              children: [
                Icon(icon, size: 32, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, size: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.message, required this.ok});

  final String message;
  final bool? ok;

  @override
  Widget build(BuildContext context) {
    final color = ok == true
        ? AppColors.success
        : ok == false
            ? AppColors.error
            : AppColors.primary;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            ok == true
                ? Symbols.check_circle
                : ok == false
                    ? Symbols.error
                    : Symbols.info,
            color: color,
            size: 28,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
