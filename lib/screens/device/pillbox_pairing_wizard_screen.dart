//* Asistente de vinculación del Pastillero — UI 70+, sin jerga técnica.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/constants/spacing.dart';
import '../../core/routing/app_routes.dart';
import '../../models/pillbox_network_kind.dart';
import '../../presentation/providers/pillbox_status_provider.dart';
import '../../presentation/widgets/feedback/mediamigo_loader.dart';
import '../../presentation/widgets/layout/standard_page_scaffold.dart';
import '../../services/device/pillbox_client.dart';
import '../../services/device/pillbox_config_service.dart';
import '../../services/device/pillbox_discovery_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/accessible_text_field.dart';

enum _PairStep { welcome, network, guide, checklist, searching, result }

class PillboxPairingWizardScreen extends ConsumerStatefulWidget {
  const PillboxPairingWizardScreen({
    super.key,
    this.onCompleted,
    this.onSkipped,
    this.allowSkip = false,
    this.skipLabel = 'Intentarlo más tarde',
  });

  /// Si se define, al terminar con éxito se llama en lugar de ir a «Mi pastillero».
  final VoidCallback? onCompleted;

  /// Omitir vinculación (p. ej. durante el alta de cuenta).
  final VoidCallback? onSkipped;
  final bool allowSkip;
  final String skipLabel;

  @override
  ConsumerState<PillboxPairingWizardScreen> createState() =>
      _PillboxPairingWizardScreenState();
}

class _PillboxPairingWizardScreenState
    extends ConsumerState<PillboxPairingWizardScreen> {
  final _discovery = PillboxDiscoveryService.instance;
  final _client = PillboxClient.instance;
  final _config = PillboxConfigService.instance;
  final _manualHost = TextEditingController();

  _PairStep _step = _PairStep.welcome;
  PillboxNetworkKind? _kind;
  bool _busy = false;
  bool _success = false;
  String? _message;
  String? _foundHost;
  String? _detectedWifiIp;
  String? _manualHint;
  bool _showManual = false;

  @override
  void dispose() {
    _manualHost.dispose();
    super.dispose();
  }

  int get _stepIndex => switch (_step) {
        _PairStep.welcome => 1,
        _PairStep.network || _PairStep.guide => 2,
        _PairStep.checklist => 3,
        _PairStep.searching || _PairStep.result => 4,
      };

  Future<void> _refreshManualHint() async {
    final kind = _kind ?? PillboxNetworkKind.shared;
    final prefix = await _discovery.suggestedSubnetPrefix();
    final wifi = await _discovery.currentWifiIpv4();
    if (!mounted) return;
    setState(() {
      _detectedWifiIp = wifi;
      _manualHint = prefix != null
          ? 'Ejemplo: $prefix.50 (su celular: ${wifi ?? '—'})'
          : kind.manualIpHint;
    });
  }

  Future<void> _startSearch() async {
    final kind = _kind ?? PillboxNetworkKind.home;
    setState(() {
      _step = _PairStep.searching;
      _busy = true;
      _success = false;
      _message = 'Buscando el pastillero...';
      _foundHost = null;
    });
    unawaited(_refreshManualHint());

    final result = await _discovery.discoverAndConnect(
      networkKind: kind,
      onProgress: (msg) {
        if (!mounted) return;
        setState(() => _message = msg);
      },
    );

    if (!mounted) return;
    setState(() {
      _busy = false;
      _step = _PairStep.result;
      _success = result.ok;
      _message = result.message;
      _foundHost = result.host;
      _detectedWifiIp = result.detectedWifiIp ?? _detectedWifiIp;
    });
    ref.invalidate(pillboxStatusProvider);
  }

  Future<void> _saveManual() async {
    final host = _manualHost.text.trim();
    if (host.isEmpty) {
      setState(() {
        _message = 'Escriba el número de red del pastillero.';
        _success = false;
      });
      return;
    }
    if (!RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(host)) {
      setState(() {
        _message =
            'IP no válida. Use cuatro números separados por punto '
            '(ej. 10.92.40.50).';
        _success = false;
      });
      return;
    }

    setState(() {
      _busy = true;
      _message = 'Probando vínculo...';
    });

    await _config.save(
      host: host,
      enabled: true,
      networkKind: _kind ?? PillboxNetworkKind.home,
    );
    final probe = await _client.testConnection();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _step = _PairStep.result;
      _success = probe.ok;
      _foundHost = host;
      _message = probe.ok
          ? 'Pastillero vinculado correctamente'
          : (probe.message ??
              'No respondió. En redes 10.x (universidad) puede haber '
                  'aislamiento: pruebe Hotspot o confirme la IP en App Lab.');
    });
    ref.invalidate(pillboxStatusProvider);
  }

  void _finishSuccess() {
    final onCompleted = widget.onCompleted;
    if (onCompleted != null) {
      onCompleted();
      return;
    }
    context.go(AppRoutes.pillboxSetup);
  }

  void _skip() {
    final onSkipped = widget.onSkipped;
    if (onSkipped != null) {
      onSkipped();
      return;
    }
    if (context.canPop()) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StandardPageScaffold(
      title: 'Vincular pastillero',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ProgressHeader(
            step: _stepIndex,
            total: 4,
            labels: const [
              'Bienvenida',
              'Su Wi‑Fi',
              'Preparar',
              'Vincular',
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            child: KeyedSubtree(
              key: ValueKey(_step),
              child: switch (_step) {
                _PairStep.welcome => _WelcomePane(
                    onContinue: () => setState(() => _step = _PairStep.network),
                    allowSkip: widget.allowSkip,
                    skipLabel: widget.skipLabel,
                    onSkip: widget.allowSkip ? _skip : null,
                  ),
                _PairStep.network => _NetworkPane(
                    selected: _kind,
                    onSelect: (k) => setState(() {
                      _kind = k;
                      _step = _PairStep.guide;
                    }),
                    onBack: () => setState(() => _step = _PairStep.welcome),
                  ),
                _PairStep.guide => _NetworkGuidePane(
                    kind: _kind!,
                    onBack: () => setState(() => _step = _PairStep.network),
                    onContinue: () => setState(() => _step = _PairStep.checklist),
                    onSwitchToHotspot: () => setState(() {
                      _kind = PillboxNetworkKind.hotspot;
                      _step = _PairStep.guide;
                    }),
                  ),
                _PairStep.checklist => _ChecklistPane(
                    kind: _kind!,
                    onBack: () => setState(() => _step = _PairStep.guide),
                    onSearch: _busy ? null : _startSearch,
                    showManual: _showManual,
                    onToggleManual: () {
                      final next = !_showManual;
                      setState(() => _showManual = next);
                      if (next) unawaited(_refreshManualHint());
                    },
                    manualController: _manualHost,
                    manualHint: _manualHint ?? _kind!.manualIpHint,
                    detectedWifiIp: _detectedWifiIp,
                    onSaveManual: _busy ? null : _saveManual,
                    busy: _busy,
                  ),
                _PairStep.searching => _SearchingPane(message: _message),
                _PairStep.result => _ResultPane(
                    success: _success,
                    message: _message ?? '',
                    host: _foundHost,
                    kind: _kind,
                    onRetry: () => setState(() {
                      _step = _PairStep.checklist;
                      _showManual = !_success;
                    }),
                    onChangeNetwork: () => setState(() {
                      _step = _PairStep.network;
                      _success = false;
                    }),
                    onUseHotspot: !_success
                        ? () => setState(() {
                              _kind = PillboxNetworkKind.hotspot;
                              _success = false;
                              _step = _PairStep.guide;
                            })
                        : null,
                    onFinish: _success ? _finishSuccess : null,
                    finishLabel: widget.onCompleted != null
                        ? 'Continuar'
                        : 'Continuar a pruebas',
                  ),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressHeader extends StatelessWidget {
  const _ProgressHeader({
    required this.step,
    required this.total,
    required this.labels,
  });

  final int step;
  final int total;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final title = labels[(step - 1).clamp(0, labels.length - 1)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Text(
            title,
            key: ValueKey(title),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDark,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (var i = 1; i <= total; i++) ...[
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  height: i == step ? 12 : 8,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    gradient: i <= step
                        ? const LinearGradient(
                            colors: [
                              AppColors.primary,
                              AppColors.primaryLight,
                            ],
                          )
                        : null,
                    color: i <= step ? null : AppColors.border,
                    boxShadow: i == step
                        ? [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.35),
                              blurRadius: 8,
                            ),
                          ]
                        : null,
                  ),
                ),
              ),
              if (i < total) const SizedBox(width: 8),
            ],
          ],
        ),
      ],
    );
  }
}

class _WelcomePane extends StatelessWidget {
  const _WelcomePane({
    required this.onContinue,
    this.allowSkip = false,
    this.skipLabel = 'Intentarlo más tarde',
    this.onSkip,
  });

  final VoidCallback onContinue;
  final bool allowSkip;
  final String skipLabel;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.primary.withValues(alpha: 0.14),
                AppColors.surface,
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.35),
              width: 2,
            ),
          ),
          child: Column(
            children: [
              const Icon(Symbols.medication, size: 64, color: AppColors.primary),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Pastillero MediAmigo',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Vamos a unir el pastillero con este celular.\n'
                'Solo necesita Wi‑Fi. No hace falta saber números técnicos.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 19, height: 1.35),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const _InfoBullet(
          icon: Symbols.wifi,
          text: 'Funciona en Wi‑Fi de casa, Hotspot del celular o redes de escuela / asilo.',
        ),
        const _InfoBullet(
          icon: Symbols.touch_app,
          text: 'Botones grandes. Un paso a la vez.',
        ),
        const _InfoBullet(
          icon: Symbols.shield,
          text: 'Si una red pública no deja conectar, le guiaremos a usar Hotspot.',
        ),
        const SizedBox(height: AppSpacing.xl),
        FilledButton(
          onPressed: onContinue,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(60),
            backgroundColor: AppColors.primary,
            textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          child: const Text('Empezar'),
        ),
        if (allowSkip && onSkip != null) ...[
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: onSkip,
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              textStyle:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            child: Text(skipLabel),
          ),
        ],
      ],
    );
  }
}

class _InfoBullet extends StatelessWidget {
  const _InfoBullet({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 32, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 18, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }
}

class _NetworkPane extends StatelessWidget {
  const _NetworkPane({
    required this.selected,
    required this.onSelect,
    required this.onBack,
  });

  final PillboxNetworkKind? selected;
  final ValueChanged<PillboxNetworkKind> onSelect;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '¿Qué Wi‑Fi van a usar?',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900,
              ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Toque una tarjeta. Luego verá cómo configurarla paso a paso.',
          style: TextStyle(fontSize: 18, color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.accent, width: 2),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Symbols.info, color: AppColors.accent, size: 28),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  '¿Está en la universidad o en una zona de proveedores? '
                  'Elija Hotspot para probar con más seguridad.',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final kind in PillboxNetworkKind.values) ...[
          _NetworkChoiceCard(
            kind: kind,
            selected: selected == kind,
            onTap: () => onSelect(kind),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        TextButton(
          onPressed: onBack,
          style: TextButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          child: const Text('Atrás'),
        ),
      ],
    );
  }
}

class _NetworkChoiceCard extends StatelessWidget {
  const _NetworkChoiceCard({
    required this.kind,
    required this.selected,
    required this.onTap,
  });

  final PillboxNetworkKind kind;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final border = selected ? AppColors.primary : AppColors.border;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border, width: selected ? 3 : 2),
            color: selected
                ? AppColors.primary.withValues(alpha: 0.08)
                : Colors.white,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(kind.icon, size: 32, color: AppColors.primary),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      kind.title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      kind.description,
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppColors.textSecondary,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected ? Symbols.check_circle : Symbols.chevron_right,
                size: 32,
                color: selected ? AppColors.primary : AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NetworkGuidePane extends StatefulWidget {
  const _NetworkGuidePane({
    required this.kind,
    required this.onBack,
    required this.onContinue,
    required this.onSwitchToHotspot,
  });

  final PillboxNetworkKind kind;
  final VoidCallback onBack;
  final VoidCallback onContinue;
  final VoidCallback onSwitchToHotspot;

  @override
  State<_NetworkGuidePane> createState() => _NetworkGuidePaneState();
}

class _NetworkGuidePaneState extends State<_NetworkGuidePane> {
  final _pageController = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slides = widget.kind.guideSlides;
    final isShared = widget.kind == PillboxNetworkKind.shared;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.kind.title,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.kind.selectionNote,
          style: const TextStyle(
            fontSize: 17,
            color: AppColors.textSecondary,
            height: 1.35,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SizedBox(
          height: 260,
          child: PageView.builder(
            controller: _pageController,
            itemCount: slides.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, index) {
              final slide = slides[index];
              return Container(
                margin: const EdgeInsets.only(right: 4),
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.primary, width: 2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(slide.icon, size: 40, color: AppColors.primary),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      slide.title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Text(
                          slide.body,
                          style: const TextStyle(fontSize: 17, height: 1.35),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(slides.length, (i) {
            final active = i == _page;
            return Container(
              width: active ? 18 : 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: active ? AppColors.primary : AppColors.border,
                borderRadius: BorderRadius.circular(8),
              ),
            );
          }),
        ),
        const SizedBox(height: AppSpacing.md),
        if (isShared) ...[
          OutlinedButton.icon(
            onPressed: widget.onSwitchToHotspot,
            icon: const Icon(Symbols.smartphone, size: 26),
            label: const Text(
              'Mejor usar Hotspot',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              side: const BorderSide(color: AppColors.primary, width: 2),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        FilledButton(
          onPressed: () {
            if (_page < slides.length - 1) {
              _pageController.nextPage(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOut,
              );
            } else {
              widget.onContinue();
            }
          },
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(58),
            backgroundColor: AppColors.primary,
            textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          child: Text(
            _page < slides.length - 1
                ? 'Siguiente consejo'
                : 'Entendí, continuar',
          ),
        ),
        TextButton(
          onPressed: widget.onBack,
          style: TextButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          child: const Text('Elegir otra Wi‑Fi'),
        ),
      ],
    );
  }
}

class _ChecklistPane extends StatelessWidget {
  const _ChecklistPane({
    required this.kind,
    required this.onBack,
    required this.onSearch,
    required this.showManual,
    required this.onToggleManual,
    required this.manualController,
    required this.manualHint,
    this.detectedWifiIp,
    required this.onSaveManual,
    required this.busy,
  });

  final PillboxNetworkKind kind;
  final VoidCallback onBack;
  final VoidCallback? onSearch;
  final bool showManual;
  final VoidCallback onToggleManual;
  final TextEditingController manualController;
  final String manualHint;
  final String? detectedWifiIp;
  final VoidCallback? onSaveManual;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Prepare la conexión',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          kind.shortLabel,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border, width: 2),
          ),
          child: Text(
            kind.selectionNote,
            style: const TextStyle(fontSize: 16, height: 1.35),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (var i = 0; i < kind.setupSteps.length; i++) ...[
          _StepRow(number: i + 1, text: kind.setupSteps[i]),
          const SizedBox(height: AppSpacing.md),
        ],
        const SizedBox(height: AppSpacing.md),
        FilledButton.icon(
          onPressed: onSearch,
          icon: busy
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
            busy ? 'Buscando…' : 'Buscar pastillero',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(60),
            backgroundColor: AppColors.primary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          onPressed: busy ? null : onToggleManual,
          child: Text(
            showManual
                ? 'Ocultar opción avanzada'
                : 'No lo encuentra · opción avanzada',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ),
        if (showManual) ...[
          const SizedBox(height: AppSpacing.sm),
          if (detectedWifiIp != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                'IP de su celular en esta Wi‑Fi: $detectedWifiIp',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          AccessibleTextField(
            label: 'Número de red del pastillero',
            controller: manualController,
            hint: manualHint,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          FilledButton.tonal(
            onPressed: onSaveManual,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              textStyle:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            child: const Text('Probar este número'),
          ),
        ],
        TextButton(
          onPressed: busy ? null : onBack,
          style: TextButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          child: const Text('Cambiar tipo de Wi‑Fi'),
        ),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$number',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 18, height: 1.35),
          ),
        ),
      ],
    );
  }
}

class _SearchingPane extends StatelessWidget {
  const _SearchingPane({required this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: AppSpacing.lg),
        MediAmigoLoader(
          message: message ?? 'Buscando su pastillero…',
        ),
        const SizedBox(height: AppSpacing.xl),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.35), width: 2),
          ),
          child: const Text(
            'Puede tardar un momento.\n'
            'No apague el pastillero ni cambie de Wi‑Fi.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17, height: 1.35, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _ResultPane extends StatelessWidget {
  const _ResultPane({
    required this.success,
    required this.message,
    required this.host,
    required this.kind,
    required this.onRetry,
    required this.onChangeNetwork,
    this.onUseHotspot,
    required this.onFinish,
    this.finishLabel = 'Continuar a pruebas',
  });

  final bool success;
  final String message;
  final String? host;
  final PillboxNetworkKind? kind;
  final VoidCallback onRetry;
  final VoidCallback onChangeNetwork;
  final VoidCallback? onUseHotspot;
  final VoidCallback? onFinish;
  final String finishLabel;

  @override
  Widget build(BuildContext context) {
    final color = success ? AppColors.success : AppColors.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(
          success ? Symbols.check_circle : Symbols.error,
          size: 72,
          color: color,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          success ? '¡Listo!' : 'No se pudo vincular',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, height: 1.35),
        ),
        if (success && host != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'Vínculo guardado',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary.withValues(alpha: 0.9),
            ),
          ),
        ],
        if (!success && kind == PillboxNetworkKind.shared) ...[
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.medicalAccent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.medicalAccent, width: 2),
            ),
            child: const Text(
              'Si está en una zona de proveedores o Wi‑Fi de institución con '
              'aislamiento, el celular y el pastillero no se verán aunque tengan '
              'Internet. Eso no es un fallo del pastillero: use Hotspot.',
              style: TextStyle(
                fontSize: 17,
                height: 1.35,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        if (onFinish != null)
          FilledButton(
            onPressed: onFinish,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(60),
              backgroundColor: AppColors.primary,
              textStyle:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            child: Text(finishLabel),
          ),
        if (!success) ...[
          if (onUseHotspot != null) ...[
            FilledButton.icon(
              onPressed: onUseHotspot,
              icon: const Icon(Symbols.smartphone, size: 26),
              label: const Text('Probar con Hotspot'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                backgroundColor: AppColors.primary,
                textStyle:
                    const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          FilledButton.tonal(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              textStyle:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            child: const Text('Intentar de nuevo'),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: onChangeNetwork,
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              textStyle:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            child: const Text('Elegir otro tipo de Wi‑Fi'),
          ),
        ],
      ],
    );
  }
}
