import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/sound.dart';
import '../widgets/controls.dart';
import 'common.dart';
import '../l10n/tr.dart';

/// m·x'' + c·x' + k·x = 0: a mass on a spring with a damper.
class SpringLab extends StatefulWidget {
  const SpringLab({super.key});

  @override
  State<SpringLab> createState() => _SpringLabState();
}

class _SpringLabState extends State<SpringLab> with SingleTickerProviderStateMixin {
  static const tEnd = 10.0;
  double m = 1, k = 20, damping = 1.5;
  late final SimClock clock = SimClock(this);

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  /// Numerically integrates the motion from x = 1 m, v = 0.
  List<Offset> _simulate() {
    const dt = 0.002;
    var x = 1.0, v = 0.0;
    final pts = <Offset>[const Offset(0, 1)];
    for (var i = 1; i <= tEnd / dt; i++) {
      v += (-k * x - damping * v) / m * dt; // semi-implicit Euler: update v first
      x += v * dt;
      if (i % 10 == 0) pts.add(Offset(i * dt, x));
    }
    return pts;
  }

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final wn = math.sqrt(k / m);
    final zeta = damping / (2 * math.sqrt(k * m));
    final regime = zeta == 0
        ? tl('No damping')
        : zeta < 0.97
            ? tl('Under-damped')
            : (zeta <= 1.03 ? tl('Critically damped') : tl('Over-damped'));
    final regimeColor = zeta < 0.97 ? c.accent : (zeta <= 1.03 ? c.good : c.secondary);
    final pts = _simulate();
    return LabLayout(
      // The mass whooshes with its speed: fast through the middle, silent at each turning point.
      // Heavy damping = the sound dies away quickly.
      sounds: [
        SoundSpec(SoundKind.whoosh, (_) {
          if (!clock.running) return SoundFrame.silent;
          final t = clock.time % tEnd;
          final i = (t / tEnd * (pts.length - 1)).round().clamp(1, pts.length - 1);
          final v = (pts[i].dy - pts[i - 1].dy) / (pts[i].dx - pts[i - 1].dx);
          return SoundFrame(300 + 260 * v.abs(), (v.abs() / 5).clamp(0.0, 1.0));
        }),
      ],
      canvas: CanvasBox(aspectRatio: 16 / 11, painter: _SpringPainter(pts, m, damping, zeta, wn, clock, c)),
      toolbar: Row(children: [PlaybackBar(clock: clock)]),
      readouts: [
        Readout(tl('Natural freq. ωₙ = √(k/m)'), fmt(wn, 2), unit: 'rad/s', color: c.primary),
        Readout(tl('Damping ratio ζ'), fmt(zeta, 2), color: regimeColor),
        Readout(tl('Behaviour'), regime, color: regimeColor),
        Readout(tl('Settles in ≈ 4/(ζωₙ)'), zeta > 0 ? fmt(4 / (zeta * wn), 1) : '∞', unit: zeta > 0 ? 's' : ''),
      ],
      controls: [
        ParamSlider(
          symbol: 'm',
          label: tl('Mass'),
          value: m,
          min: 0.2,
          max: 5,
          unit: 'kg',
          decimals: 2,
          onChanged: (v) => setState(() => m = v),
        ),
        ParamSlider(
          symbol: 'k',
          label: tl('Spring stiffness'),
          value: k,
          min: 2,
          max: 100,
          unit: 'N/m',
          decimals: 0,
          color: c.accent,
          onChanged: (v) => setState(() => k = v),
        ),
        ParamSlider(
          symbol: 'c',
          label: tl('Damping coefficient'),
          value: damping,
          min: 0,
          max: 30,
          unit: 'N·s/m',
          decimals: 1,
          color: c.secondary,
          onChanged: (v) => setState(() => damping = v),
        ),
      ],
    );
  }
}

class _SpringPainter extends CustomPainter {
  _SpringPainter(this.pts, this.m, this.damping, this.zeta, this.wn, this.clock, this.c) : super(repaint: clock);
  final List<Offset> pts;
  final double m, damping, zeta, wn;
  final SimClock clock;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    const tEnd = _SpringLabState.tEnd;
    final t = clock.time % tEnd;
    final idx = (t / tEnd * (pts.length - 1)).round().clamp(0, pts.length - 1);
    final x = pts[idx].dy;

    // ---- Physical picture ----
    final w = size.width;
    final yLine = size.height * 0.2;
    const wallX = 24.0;
    final pxPerM = w * 0.22;
    final boxW = 40 + 10 * math.sqrt(m);
    final eqLeft = w * 0.55 - boxW / 2;
    final massLeft = eqLeft + x * pxPerM;

    canvas.drawLine(Offset(wallX, yLine - 50), Offset(wallX, yLine + 40), strokePaint(c.axis, 3));
    for (var y = -48.0; y < 40; y += 10) {
      canvas.drawLine(Offset(wallX, yLine + y), Offset(wallX - 8, yLine + y + 8), strokePaint(c.gridStrong, 1.2));
    }
    canvas.drawLine(Offset(wallX, yLine + 40), Offset(w - 10, yLine + 40), strokePaint(c.gridStrong, 1.5));

    // Spring zig-zag (upper attachment).
    final sy = yLine - 14;
    final spring = Path()..moveTo(wallX, sy);
    const coils = 14;
    final sStart = wallX + 10, sEnd = massLeft - 8;
    spring.lineTo(sStart, sy);
    for (var i = 0; i < coils; i++) {
      final x0 = sStart + (sEnd - sStart) * (i + 0.5) / coils;
      spring.lineTo(x0, sy + (i.isEven ? -10 : 10));
    }
    spring
      ..lineTo(sEnd, sy)
      ..lineTo(massLeft, sy);
    canvas.drawPath(spring, strokePaint(c.accent, 2));

    // Damper (dash-pot, lower attachment).
    if (damping > 0) {
      final dy = yLine + 16;
      final cylLeft = wallX + 16, cylRight = cylLeft + 2 * pxPerM + 24;
      final cylCenter = (cylLeft + cylRight) / 2;
      final rod = eqLeft - cylCenter;
      canvas.drawLine(Offset(wallX, dy), Offset(cylLeft, dy), strokePaint(c.secondary, 2));
      final cyl = Path()
        ..moveTo(cylRight, dy - 9)
        ..lineTo(cylLeft, dy - 9)
        ..lineTo(cylLeft, dy + 9)
        ..lineTo(cylRight, dy + 9);
      canvas.drawPath(cyl, strokePaint(c.secondary, 2));
      final pistonX = massLeft - rod;
      canvas.drawLine(Offset(pistonX, dy - 7), Offset(pistonX, dy + 7), strokePaint(c.secondary, 3));
      canvas.drawLine(Offset(pistonX, dy), Offset(massLeft, dy), strokePaint(c.secondary, 2));
    }

    // Mass block: fixed height so both attachments land on it; width grows with mass.
    final box = Rect.fromLTRB(massLeft, yLine - 28, massLeft + boxW, yLine + 40);
    canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(6)), fillPaint(c.primary.withValues(alpha: 0.85)));
    drawText(canvas, '${fmt(m, 1)} kg', box.center, color: c.background, size: 11, weight: FontWeight.w800, anchor: Alignment.center);
    // Equilibrium marker.
    final eqCenter = eqLeft + boxW / 2;
    drawDashedLine(canvas, Offset(eqCenter, yLine - 44), Offset(eqCenter, yLine + 40), strokePaint(c.textDim, 1));
    drawText(canvas, 'x = 0', Offset(eqCenter, yLine - 46), color: c.textDim, size: 10, anchor: Alignment.bottomCenter);
    drawText(canvas, 'x = ${fmt(x, 2)} m', const Offset(12, 8), color: c.text, size: 13, weight: FontWeight.w700);

    // ---- x(t) graph ----
    final graph = Graph(Rect.fromLTWH(40, size.height * 0.46, size.width - 54, size.height * 0.46),
        xMin: 0, xMax: tEnd, yMin: -1.2, yMax: 1.2);
    graph.drawFrame(canvas, c, xLabel: 't (s)', yLabel: 'x (m)');
    if (zeta > 0 && zeta < 1) {
      final env = [for (var i = 0; i <= 100; i++) Offset(tEnd * i / 100, math.exp(-zeta * wn * tEnd * i / 100))];
      graph.plot(canvas, env, strokePaint(c.accent.withValues(alpha: 0.7), 1.2), dashed: true);
      graph.plot(canvas, [for (final p in env) Offset(p.dx, -p.dy)], strokePaint(c.accent.withValues(alpha: 0.7), 1.2),
          dashed: true);
      drawText(canvas, tl('envelope e^(−ζωₙt)'), graph.map(tEnd * 0.55, math.exp(-zeta * wn * tEnd * 0.55)) + const Offset(0, -4),
          color: c.accent, size: 10, anchor: Alignment.bottomLeft);
    }
    graph.plot(canvas, pts, strokePaint(c.primary, 2.4));
    final cur = graph.map(t, x);
    drawDashedLine(canvas, Offset(cur.dx, graph.rect.top), Offset(cur.dx, graph.rect.bottom), strokePaint(c.textDim, 1));
    canvas.drawCircle(cur, 5, fillPaint(c.primary));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
