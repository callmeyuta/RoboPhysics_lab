import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/sound.dart';
import '../widgets/controls.dart';
import 'common.dart';
import '../l10n/tr.dart';

/// Arithmetic–geometric mean, used for the exact pendulum period.
double _agm(double a, double b) {
  for (var i = 0; i < 30 && (a - b).abs() > 1e-15; i++) {
    final m = (a + b) / 2;
    b = math.sqrt(a * b);
    a = m;
  }
  return a;
}

/// Period from the textbook formula T = 2π√(L/g) (small angles only).
double smallAnglePeriod(double length, double g) => 2 * math.pi * math.sqrt(length / g);

/// The true period of a pendulum released from [theta0Deg]: T = 2π√(L/g) / AGM(1, cos(θ₀/2)).
double exactPeriod(double length, double g, double theta0Deg) =>
    smallAnglePeriod(length, g) / _agm(1, math.cos(deg2rad(theta0Deg) / 2));

/// The real swing, θ̈ = −(g/L)·sin θ, integrated over one exact period (it repeats after that).
class PendulumExact {
  PendulumExact(this.length, this.g, this.theta0Deg) : period = exactPeriod(length, g, theta0Deg) {
    const n = 2000;
    final dt = period / n;
    var th = deg2rad(theta0Deg), w = 0.0;
    double acc(double x) => -g / length * math.sin(x);
    for (var i = 0; i <= n; i++) {
      theta.add(th);
      omega.add(w);
      // Runge–Kutta 4: accurate even for large swings.
      final k1t = w, k1w = acc(th);
      final k2t = w + k1w * dt / 2, k2w = acc(th + k1t * dt / 2);
      final k3t = w + k2w * dt / 2, k3w = acc(th + k2t * dt / 2);
      final k4t = w + k3w * dt, k4w = acc(th + k3t * dt);
      th += dt / 6 * (k1t + 2 * k2t + 2 * k3t + k4t);
      w += dt / 6 * (k1w + 2 * k2w + 2 * k3w + k4w);
    }
  }

  final double length, g, theta0Deg, period;
  final theta = <double>[], omega = <double>[];

  int _index(double t) => ((t % period) / period * (theta.length - 1)).round();
  double thetaAt(double t) => theta[_index(t)];
  double omegaAt(double t) => omega[_index(t)];
}

/// Exact pendulum vs the small-angle formula T = 2π√(L/g).
class PendulumLab extends StatefulWidget {
  const PendulumLab({super.key});

  @override
  State<PendulumLab> createState() => _PendulumLabState();
}

class _PendulumLabState extends State<PendulumLab> with SingleTickerProviderStateMixin {
  double length = 1.5, theta0 = 25, mass = 1, g = 9.81;
  bool showApprox = true;
  late final SimClock clock = SimClock(this);

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  void _update(VoidCallback f) => setState(() {
        f();
        clock.reset();
      });

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final exact = PendulumExact(length, g, theta0);
    final approx = smallAnglePeriod(length, g);
    // How much longer the true period is than the formula's, measured against the formula, the same way
    // the lesson text says it ("18 % at 90°").
    final error = (exact.period - approx) / approx * 100;
    return LabLayout(
      // Air rushing past the bob: loudest at the bottom of the swing (fastest), silent at each end.
      sounds: [
        SoundSpec(SoundKind.whoosh, (_) {
          if (!clock.running) return SoundFrame.silent;
          final v = (exact.omegaAt(clock.time) * length).abs();
          return SoundFrame(250 + 220 * v, (v / 6).clamp(0.0, 1.0));
        }),
      ],
      canvas: CanvasBox(painter: _PendulumPainter(exact, mass, showApprox, clock, c)),
      toolbar: Row(children: [PlaybackBar(clock: clock)]),
      readouts: [
        Readout(tl('Formula T = 2π√(L/g)'), fmt(approx, 3), unit: 's', color: c.secondary),
        Readout(tl('True period'), fmt(exact.period, 3), unit: 's', color: c.primary),
        Readout(tl('True period is longer by'), '${fmt(error, error < 1 ? 2 : 1)} %', color: error > 2 ? c.danger : c.good),
        Readout(tl('Effect of mass on T'), tl('none'), color: c.good),
      ],
      controls: [
        ParamSlider(symbol: 'L', label: tl('String length'), value: length, min: 0.2, max: 3, unit: 'm', decimals: 2,
            onChanged: (v) => _update(() => length = v)),
        ParamSlider(symbol: 'θ₀', label: tl('Release angle (try a big one!)'), value: theta0, min: 3, max: 170, unit: '°',
            decimals: 0, color: c.accent, onChanged: (v) => _update(() => theta0 = v)),
        ParamSlider(symbol: 'm', label: tl('Bob mass (try it: T does not change!)'), value: mass, min: 0.1, max: 5, unit: 'kg',
            color: c.secondary, onChanged: (v) => setState(() => mass = v)),
        ChoiceRow<double>(
          label: tl('Gravity g'),
          value: g,
          options: {9.81: '${tl('Earth')} 9.81', 3.71: '${tl('Mars')} 3.71', 1.62: '${tl('Moon')} 1.62', 24.79: '${tl('Jupiter')} 24.8'},
          onChanged: (v) => _update(() => g = v),
        ),
        ToggleRow(
          label: tl('Show the small-angle formula as a ghost'),
          subtitle: tl('The faint bob follows θ₀·cos(√(g/L)·t). At small angles it matches; at large angles it runs ahead.'),
          value: showApprox,
          onChanged: (v) => setState(() => showApprox = v),
        ),
      ],
    );
  }
}

class _PendulumPainter extends CustomPainter {
  _PendulumPainter(this.p, this.mass, this.showApprox, this.clock, this.c) : super(repaint: clock);
  final PendulumExact p;
  final double mass;
  final bool showApprox;
  final SimClock clock;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.time;
    final omega = math.sqrt(p.g / p.length);
    final th0 = deg2rad(p.theta0Deg);
    double approx(double tt) => th0 * math.cos(omega * tt); // small-angle solution

    final big = p.theta0Deg > 90;
    final pivot = Offset(size.width * 0.3, size.height * (big ? 0.45 : 0.1));
    final pxPerM = size.height * (big ? 0.4 : 0.72) / 3.0;
    final lenPx = p.length * pxPerM;
    Offset bobAt(double th) => pivot + Offset(math.sin(th), math.cos(th)) * lenPx;

    // Ceiling.
    canvas.drawLine(pivot - const Offset(50, 0), pivot + const Offset(50, 0), strokePaint(c.axis, 3));
    for (var x = -48.0; x <= 48; x += 10) {
      canvas.drawLine(pivot + Offset(x, 0), pivot + Offset(x + 8, -8), strokePaint(c.gridStrong, 1.2));
    }

    // Rest position and swing arc.
    drawDashedLine(canvas, pivot, pivot + Offset(0, lenPx), strokePaint(c.textDim, 1));
    final arc = Path()..addArc(Rect.fromCircle(center: pivot, radius: lenPx), math.pi / 2 - th0, 2 * th0);
    drawDashedPath(canvas, arc, strokePaint(c.accent.withValues(alpha: 0.6), 1.4));

    final r = 8 + 6 * math.sqrt(mass);
    if (showApprox) {
      final ghost = bobAt(approx(t));
      canvas.drawLine(pivot, ghost, strokePaint(c.secondary.withValues(alpha: 0.35), 1.5));
      canvas.drawCircle(ghost, r, strokePaint(c.secondary.withValues(alpha: 0.6), 2));
    }

    // Fading trail of the real pendulum.
    for (var i = 12; i >= 1; i--) {
      canvas.drawCircle(bobAt(p.thetaAt(t - i * 0.035)), 4, fillPaint(c.primary.withValues(alpha: 0.35 * (1 - i / 13))));
    }
    final th = p.thetaAt(t);
    final bob = bobAt(th);
    canvas.drawLine(pivot, bob, strokePaint(c.text, 2));
    canvas.drawCircle(pivot, 4, fillPaint(c.text));
    canvas.drawCircle(bob, r, fillPaint(c.primary));
    canvas.drawCircle(bob, r, strokePaint(c.background, 1.5));
    drawText(canvas, 'θ = ${fmt(rad2deg(th), 0)}°', pivot + const Offset(10, 18), color: c.accent, size: 12, weight: FontWeight.w700);
    // On the ceiling, left of the pivot: the string, arc and ghost bob never pass through here.
    drawText(canvas, 'L = ${fmt(p.length, 2)} m', pivot + const Offset(-56, -4), color: c.textDim, size: 11,
        anchor: Alignment.bottomRight);

    // θ(t) graph for the last 6 seconds: real (solid) and formula (dashed).
    final rect = Rect.fromLTWH(size.width * 0.6, size.height * 0.16, size.width * 0.37, size.height * 0.66);
    const window = 6.0;
    final yMax = math.max(50.0, p.theta0Deg + 10);
    final graph = Graph(rect, xMin: t - window, xMax: t, yMin: -yMax, yMax: yMax);
    graph.drawFrame(canvas, c, xLabel: 't (s)', yLabel: 'θ (°)');
    if (showApprox) {
      graph.plot(canvas, [for (var i = 0; i <= 200; i++) Offset(t - window + window * i / 200, rad2deg(approx(t - window + window * i / 200)))],
          strokePaint(c.secondary, 1.6), dashed: true);
    }
    graph.plot(canvas, [for (var i = 0; i <= 200; i++) Offset(t - window + window * i / 200, rad2deg(p.thetaAt(t - window + window * i / 200)))],
        strokePaint(c.primary, 2.2));
    canvas.drawCircle(graph.map(t, rad2deg(th)), 4, fillPaint(c.primary));
    drawText(canvas, tl('— real swing'), Offset(rect.left, rect.top - 22), color: c.primary, size: 11, weight: FontWeight.w700,
        anchor: Alignment.bottomLeft);
    if (showApprox) {
      drawText(canvas, tl('- - small-angle formula'), Offset(rect.left, rect.top - 6), color: c.secondary, size: 11,
          weight: FontWeight.w700, anchor: Alignment.bottomLeft);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
