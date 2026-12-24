import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../auth/application/auth_notifier.dart';
import '../application/splash_controller.dart';

/// Launch screen: the logo (a transparent cut-out, `logo_mark.png`) is extruded into a 3D slab, spins in on a perspective stage, gets a
/// light sweep and settles while the title reveals. One finite controller drives everything,
/// so the screen is always done after [_duration]. Reduced-motion users get a short fade.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 2800);
  static const _reducedDuration = Duration(milliseconds: 600);

  late final AnimationController _controller = AnimationController(vsync: this);
  bool _started = false;
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reduced = AppMotion.reducedMotion(context);
    _controller.duration = _reduced ? _reducedDuration : _duration;
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        ref.read(splashDoneProvider.notifier).finish();
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final restoring = ref.watch(authProvider).isLoading;
    final done = ref.watch(splashDoneProvider);
    final shortest = MediaQuery.sizeOf(context).shortestSide;
    final logoHeight = (shortest * 0.38).clamp(130.0, 200.0);

    // White clock and battery icons on the dark background.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.primaryDark,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.25),
              radius: 1.15,
              colors: [AppColors.splashGlow, AppColors.primary, AppColors.primaryDark],
              stops: [0, 0.45, 1],
            ),
          ),
          child: SizedBox.expand(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = _reduced ? 1.0 : _controller.value;
                final fade = _reduced ? _controller.value : 1.0;
                return Opacity(
                  opacity: fade,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _Stage(t: t, logoHeight: logoHeight),
                      SizedBox(height: logoHeight * 0.18),
                      _Title(t: t),
                      const SizedBox(height: AppSpacing.xxxl + 4),
                      SizedBox(
                        height: 3,
                        width: 120,
                        child: done && restoring
                            ? const LinearProgressIndicator(
                                color: AppColors.accentBright,
                                backgroundColor: AppColors.trackOnDark,
                              )
                            : null,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Maps [t] into the 0..1 progress of the sub-interval [a, b].
double _iv(double t, double a, double b, [Curve curve = Curves.linear]) =>
    curve.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

class _Stage extends StatelessWidget {
  final double t;
  final double logoHeight;

  const _Stage({required this.t, required this.logoHeight});

  static const _layers = 12;
  static const _depthStep = 1.7;

  @override
  Widget build(BuildContext context) {
    final logoWidth = logoHeight * 618 / 740;
    final stageWidth = logoWidth * 2.6;
    final stageHeight = logoHeight * 1.55;

    final appear = _iv(t, 0, 0.14);
    final drop = _iv(t, 0, 0.42, Curves.easeOutCubic);
    final spin = _iv(t, 0.02, 0.62, Curves.easeOutBack);
    // Rest at a slight three-quarter angle so the extrusion stays visible.
    const restY = -0.32;
    final angleY = restY - (1 - spin) * math.pi * 2;
    final angleX = 0.10 + (1 - drop) * 0.35;
    final dy = -(1 - drop) * logoHeight * 1.2;
    final scale = 0.55 + 0.45 * drop;

    final base = Matrix4.identity()
      ..setEntry(3, 2, 0.0011)
      ..multiply(Matrix4.translationValues(0, dy, 0))
      ..multiply(Matrix4.diagonal3Values(scale, scale, scale))
      ..multiply(Matrix4.rotationX(angleX))
      ..multiply(Matrix4.rotationY(angleY));

    Widget layer(int i) {
      final front = i == 0;
      final depth = i * _depthStep;
      final shade = Color.lerp(AppColors.extrusionNear, AppColors.extrusionFar, i / _layers)!;
      Widget image = Image.asset(
        AppAssets.logoMark,
        height: logoHeight,
        width: logoWidth,
        fit: BoxFit.contain,
        semanticLabel: front ? '${AppConfig.appName} logo' : null,
        excludeFromSemantics: !front,
        errorBuilder: (_, _, _) =>
            Icon(Icons.location_on_rounded, size: logoHeight * 0.8, color: AppColors.accent),
      );
      if (front) {
        image = _LightSweep(progress: _iv(t, 0.50, 0.80, Curves.easeInOut), child: image);
      } else {
        image = ColorFiltered(colorFilter: ColorFilter.mode(shade, BlendMode.srcIn), child: image);
      }
      return Transform(
        alignment: Alignment.center,
        transform: base.multiplied(Matrix4.translationValues(0, 0, depth)),
        child: image,
      );
    }

    // Paint far layers first; when the slab faces away, the order flips.
    var order = [for (var i = _layers; i >= 0; i--) i];
    if (math.cos(angleY) < 0) order = order.reversed.toList();

    return SizedBox(
      width: stageWidth,
      height: stageHeight,
      child: Opacity(
        opacity: appear,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _GroundPainter(t: t, logoWidth: logoWidth, logoHeight: logoHeight),
              ),
            ),
            Positioned.fill(
              child: CustomPaint(
                painter: _OrbitPainter(t: t, front: false, logoWidth: logoWidth),
              ),
            ),
            for (final i in order) layer(i),
            Positioned.fill(
              child: CustomPaint(
                painter: _OrbitPainter(t: t, front: true, logoWidth: logoWidth),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A diagonal band of light that crosses the front face of the logo once.
class _LightSweep extends StatelessWidget {
  final double progress;
  final Widget child;

  const _LightSweep({required this.progress, required this.child});

  @override
  Widget build(BuildContext context) {
    if (progress <= 0 || progress >= 1) return child;
    final c = -0.25 + progress * 1.5;
    double s(double v) => v.clamp(0.0, 1.0);
    return ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (rect) => LinearGradient(
        begin: const Alignment(-1, -0.6),
        end: const Alignment(1, 0.6),
        colors: const [AppColors.highlightClear, AppColors.highlight, AppColors.highlightClear],
        stops: [s(c - 0.14), s(c), s(c + 0.14)],
      ).createShader(rect),
      child: child,
    );
  }
}

/// Soft contact shadow plus ripple rings on a tilted floor below the logo.
class _GroundPainter extends CustomPainter {
  final double t;
  final double logoWidth;
  final double logoHeight;

  _GroundPainter({required this.t, required this.logoWidth, required this.logoHeight});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + logoHeight * 0.56);
    final drop = _iv(t, 0, 0.42, Curves.easeOutCubic);

    final shadow = Paint()
      ..color = AppColors.black.withValues(alpha: 0.45 * drop)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: logoWidth * (0.5 + 0.5 * drop),
        height: logoWidth * 0.16 * (0.5 + 0.5 * drop),
      ),
      shadow,
    );

    // Three rings leave the landing point one after another.
    for (var k = 0; k < 3; k++) {
      final p = _iv(t, 0.36 + k * 0.12, 0.86 + k * 0.05, Curves.easeOutCubic);
      if (p <= 0 || p >= 1) continue;
      final w = logoWidth * (0.6 + 1.7 * p);
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Color.lerp(
          AppColors.accentBright,
          AppColors.teal,
          p,
        )!.withValues(alpha: (1 - p) * 0.7);
      canvas.drawOval(Rect.fromCenter(center: center, width: w, height: w * 0.24), ring);
    }

    // A faint resting halo that stays after the rings fade.
    final halo = _iv(t, 0.6, 1.0);
    if (halo > 0) {
      final w = logoWidth * 1.35;
      canvas.drawOval(
        Rect.fromCenter(center: center, width: w, height: w * 0.24),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = AppColors.accentBright.withValues(alpha: 0.28 * halo),
      );
    }
  }

  @override
  bool shouldRepaint(_GroundPainter old) => old.t != t || old.logoWidth != logoWidth;
}

/// Small particles circling the logo on a tilted ellipse; [front] paints the near half.
class _OrbitPainter extends CustomPainter {
  final double t;
  final bool front;
  final double logoWidth;

  _OrbitPainter({required this.t, required this.front, required this.logoWidth});

  static const _count = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final visible = _iv(t, 0.30, 0.55);
    if (visible <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final rx = logoWidth * 0.95;
    final ry = logoWidth * 0.26;
    const tilt = -0.22;
    final turn = Curves.easeOutQuad.transform(t) * math.pi * 2.2;

    for (var i = 0; i < _count; i++) {
      final a = i / _count * math.pi * 2 + turn;
      final isFront = math.sin(a) > 0;
      if (isFront != front) continue;
      final x = math.cos(a) * rx;
      final y = math.sin(a) * ry;
      final p =
          center +
          Offset(x * math.cos(tilt) - y * math.sin(tilt), x * math.sin(tilt) + y * math.cos(tilt));
      final nearness = (math.sin(a) + 1) / 2; // 0 far .. 1 near
      final r = 1.4 + 2.2 * nearness * (i.isEven ? 1 : 0.6);
      final color = i % 3 == 0 ? AppColors.accentBright : AppColors.orbit;
      canvas.drawCircle(
        p,
        r,
        Paint()..color = color.withValues(alpha: visible * (0.35 + 0.6 * nearness)),
      );
    }
  }

  @override
  bool shouldRepaint(_OrbitPainter old) => old.t != t || old.logoWidth != logoWidth;
}

class _Title extends StatelessWidget {
  final double t;

  const _Title({required this.t});

  @override
  Widget build(BuildContext context) {
    final title = _iv(t, 0.52, 0.80, Curves.easeOutCubic);
    final tagline = _iv(t, 0.68, 0.95, Curves.easeOut);
    return Column(
      children: [
        Opacity(
          opacity: title,
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - title)),
            child: ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (rect) => const LinearGradient(
                colors: [AppColors.white, AppColors.mint],
              ).createShader(rect),
              child: Text(
                AppConfig.appName,
                style: AppTextStyles.brandTitle.copyWith(
                  fontSize: 28,
                  letterSpacing: 3 + 9 * (1 - title),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Opacity(
          opacity: tagline,
          child: Text(
            'Field sales & workforce management',
            style: AppTextStyles.body.copyWith(
              color: AppColors.textOnDarkMuted,
              fontSize: 13.5,
              letterSpacing: 0.4,
            ),
          ),
        ),
      ],
    );
  }
}
