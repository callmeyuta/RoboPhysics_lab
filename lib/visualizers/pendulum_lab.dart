import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../widgets/controls.dart';
import 'common.dart';

/// T = 2π√(L/g): a swinging pendulum with a scrolling θ(t) graph.
class PendulumLab extends StatefulWidget {
  const PendulumLab({super.key});

  @override
  State<PendulumLab> createState() => _PendulumLabState();
}

class _PendulumLabState extends State<PendulumLab> with SingleTickerProviderStateMixin {
  double length = 1.5, theta0 = 25, mass = 1, g = 9.81;
  late final SimClock clock = SimClock(this);

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final period = 2 * math.pi * math.sqrt(length / g);
    return LabLayout(
      canvas: CanvasBox(painter: _PendulumPainter(length, theta0, mass, g, clock, c)),
      toolbar: Row(children: [PlaybackBar(clock: clock)]),
      readouts: [
        Readout('Period T', fmt(period, 2), unit: 's', color: c.primary),
        Readout('Frequency f = 1/T', fmt(1 / period, 2), unit: 'Hz'),
        Readout('Swings per minute', fmt(60 / period, 0)),
        Readout('Effect of mass on T', 'none', color: c.good),
      ],
      controls: [
        ParamSlider(
          symbol: 'L',
          label: 'String length',
          value: length,
          min: 0.2,
          max: 3,
          unit: 'm',
          decimals: 2,
          onChanged: (v) => setState(() => length = v),
        ),
        ParamSlider(
          symbol: 'θ₀',
          label: 'Release angle',
          value: theta0,
          min: 3,
          max: 45,
          unit: '°',
          decimals: 0,
          color: c.accent,
          onChanged: (v) => setState(() => theta0 = v),
        ),
        ParamSlider(
          symbol: 'm',
          label: 'Bob mass (try it: T does not change!)',
          value: mass,
          min: 0.1,
          max: 5,
          unit: 'kg',
          color: c.secondary,
          onChanged: (v) => setState(() => mass = v),
        ),
        ChoiceRow<double>(
          label: 'Gravity g',
          value: g,
          options: {9.81: 'Earth', 3.71: 'Mars', 1.62: 'Moon', 24.79: 'Jupiter'},
          onChanged: (v) => setState(() => g = v),
        ),
      ],
    );
  }
}

class _PendulumPainter extends CustomPainter {
  _PendulumPainter(this.length, this.theta0, this.mass, this.g, this.clock, this.c) : super(repaint: clock);
  final double length, theta0, mass, g;
  final SimClock clock;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.time;
    final omega = math.sqrt(g / length);
    final th0 = deg2rad(theta0);
    double theta(double tt) => th0 * math.cos(omega * tt); // small-angle solution

    final pivot = Offset(size.width * 0.3, size.height * 0.1);
    final pxPerM = size.height * 0.72 / 3.0;
    final lenPx = length * pxPerM;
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

    // Fading trail.
    for (var i = 12; i >= 1; i--) {
      canvas.drawCircle(bobAt(theta(t - i * 0.035)), 4, fillPaint(c.primary.withValues(alpha: 0.35 * (1 - i / 13))));
    }

    final th = theta(t);
    final bob = bobAt(th);
    canvas.drawLine(pivot, bob, strokePaint(c.text, 2));
    canvas.drawCircle(pivot, 4, fillPaint(c.text));
    final r = 8 + 6 * math.sqrt(mass);
    canvas.drawCircle(bob, r, fillPaint(c.primary));
    canvas.drawCircle(bob, r, strokePaint(c.background, 1.5));
    drawText(canvas, 'θ = ${fmt(rad2deg(th), 0)}°', pivot + const Offset(10, 18), color: c.accent, size: 12, weight: FontWeight.w700);
    drawText(canvas, 'L = ${fmt(length, 2)} m', pivot + Offset(-8, lenPx / 2), color: c.textDim, size: 11, anchor: Alignment.centerRight);

    // θ(t) graph for the last 6 seconds.
    final rect = Rect.fromLTWH(size.width * 0.6, size.height * 0.16, size.width * 0.37, size.height * 0.66);
    const window = 6.0;
    final graph = Graph(rect, xMin: t - window, xMax: t, yMin: -50, yMax: 50);
    graph.drawFrame(canvas, c, xLabel: 't (s)', yLabel: 'θ (°)');
    graph.plot(canvas, [for (var i = 0; i <= 200; i++) Offset(t - window + window * i / 200, rad2deg(theta(t - window + window * i / 200)))],
        strokePaint(c.primary, 2.2));
    canvas.drawCircle(graph.map(t, rad2deg(th)), 4, fillPaint(c.primary));
    drawText(canvas, 'T = 2π√(L/g) = ${fmt(2 * math.pi / omega, 2)} s', Offset(rect.left, rect.top - 6),
        color: c.text, size: 12, weight: FontWeight.w700, anchor: Alignment.bottomLeft);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
