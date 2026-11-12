//* Carga visual MediAmigo (animación) — reemplaza spinners numéricos / genéricos.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/colors.dart';

class MediAmigoLoader extends StatefulWidget {
  const MediAmigoLoader({
    super.key,
    this.message = 'Un momento…',
    this.compact = false,
  });

  final String message;
  final bool compact;

  @override
  State<MediAmigoLoader> createState() => _MediAmigoLoaderState();
}

class _MediAmigoLoaderState extends State<MediAmigoLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.compact ? 56.0 : 88.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size + 24,
          height: size + 24,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final t = _controller.value;
              return Stack(
                alignment: Alignment.center,
                children: [
                  Transform.rotate(
                    angle: t * math.pi * 2,
                    child: CustomPaint(
                      size: Size(size + 20, size + 20),
                      painter: _OrbitPainter(
                        progress: t,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primary,
                          AppColors.primaryDark,
                          AppColors.primaryLight,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        transform: GradientRotation(t * math.pi * 2),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.35),
                          blurRadius: 16,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Icon(
                      Symbols.medication,
                      size: widget.compact ? 28 : 42,
                      color: Colors.white,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        if (widget.message.isNotEmpty) ...[
          SizedBox(height: widget.compact ? 12 : 20),
          Text(
            widget.message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: widget.compact ? 16 : 19,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryDark,
              height: 1.3,
            ),
          ),
        ],
      ],
    );
  }
}

class _OrbitPainter extends CustomPainter {
  _OrbitPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;
    final track = Paint()
      ..color = color.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawCircle(center, radius, track);

    final arc = Paint()
      ..shader = SweepGradient(
        colors: [
          color.withValues(alpha: 0.05),
          color,
          AppColors.medicalAccent,
          color.withValues(alpha: 0.05),
        ],
        transform: GradientRotation(progress * math.pi * 2),
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 1.4,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Pantalla completa de carga con fondo suave.
class MediAmigoLoadingPage extends StatelessWidget {
  const MediAmigoLoadingPage({
    super.key,
    this.message = 'Preparando MediAmigo…',
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFFFEF7ED),
              Color(0xFFE6FFFA),
              Color(0xFFFEF7ED),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: MediAmigoLoader(message: message),
        ),
      ),
    );
  }
}
