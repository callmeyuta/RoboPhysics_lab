import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/sound.dart';
import '../widgets/controls.dart';
import 'common.dart';
import '../l10n/tr.dart';

/// s = ut + ½at², v = u + at: a car on a track plus s–t and v–t graphs.
class KinematicsLab extends StatefulWidget {
  const KinematicsLab({super.key});

  @override
  State<KinematicsLab> createState() => _KinematicsLabState();
}

class _KinematicsLabState extends State<KinematicsLab> with SingleTickerProviderStateMixin {
  static const tEnd = 8.0;
  double u = 4, a = 1.5;
  late final SimClock clock = SimClock(this);

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final vEnd = u + a * tEnd;
    final sEnd = u * tEnd + 0.5 * a * tEnd * tEnd;
    final tTurn = a != 0 ? -u / a : double.nan;
    final turns = tTurn > 0 && tTurn < tEnd;
    return LabLayout(
      // The car's motor: pitch follows the speed v = u + a·t, so you hear it speed up, slow down and
      // (if a is negative) go quiet at the moment it stops and turns around.
      sounds: [
        SoundSpec(SoundKind.motor,
            (_) => clock.running ? motorHum(u + a * (clock.time % tEnd), 16, low: 55, high: 300) : SoundFrame.silent),
      ],
      canvas: CanvasBox(aspectRatio: 16 / 11, painter: _KinematicsPainter(u, a, clock, c)),
      toolbar: Row(children: [PlaybackBar(clock: clock)]),
      readouts: [
        Readout(tl('Velocity at t = 8 s'), fmt(vEnd, 1), unit: 'm/s', color: c.primary),
        Readout(tl('Displacement at t = 8 s'), fmt(sEnd, 1), unit: 'm', color: c.secondary),
        Readout(tl('Stops & turns around at'), turns ? fmt(tTurn, 1) : tl('never'), unit: turns ? 's' : ''),
      ],
      controls: [
        ParamSlider(
          symbol: 'u',
          label: tl('Initial velocity'),
          value: u,
          min: -10,
          max: 15,
          unit: 'm/s',
          onChanged: (v) => setState(() => u = v),
        ),
        ParamSlider(
          symbol: 'a',
          label: tl('Acceleration'),
          value: a,
          min: -5,
          max: 5,
          unit: 'm/s²',
          color: c.accent,
          onChanged: (v) => setState(() => a = v),
        ),
      ],
    );
  }
}

class _KinematicsPainter extends CustomPainter {
  _KinematicsPainter(this.u, this.a, this.clock, this.c) : super(repaint: clock);
  final double u, a;
  final SimClock clock;
  final VizColors c;

  double s(double t) => u * t + 0.5 * a * t * t;
  double v(double t) => u + a * t;

  @override
  void paint(Canvas canvas, Size size) {
    const tEnd = _KinematicsLabState.tEnd;
    final t = clock.time % tEnd;

    // Range of positions over the whole run.
    var sMin = 0.0, sMax = 0.0;
    for (var i = 0; i <= 80; i++) {
      final sv = s(tEnd * i / 80);
      sMin = math.min(sMin, sv);
      sMax = math.max(sMax, sv);
    }
    if (sMax - sMin < 10) sMax = sMin + 10;
    final pad = (sMax - sMin) * 0.05;
    sMin -= pad;
    sMax += pad;

    // ---- Track with the car ----
    final trackL = 40.0, trackR = size.width - 20;
    final trackY = size.height * 0.24;
    double sx(double sv) => trackL + (sv - sMin) / (sMax - sMin) * (trackR - trackL);
    canvas.drawLine(Offset(trackL, trackY), Offset(trackR, trackY), strokePaint(c.axis, 2));
    final step = niceStep(sMax - sMin, targetTicks: 8);
    for (var i = (sMin / step).ceil(); i <= (sMax / step).floor(); i++) {
      final x = sx(i * step);
      canvas.drawLine(Offset(x, trackY), Offset(x, trackY + (i == 0 ? 10 : 5)), strokePaint(c.axis, i == 0 ? 2 : 1));
      drawText(canvas, '${(i * step).toStringAsFixed(decimalsFor(step))} m', Offset(x, trackY + 10),
          color: c.textDim, size: 10, anchor: Alignment.topCenter);
    }
    final carX = sx(s(t));
    final body = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(carX, trackY - 14), width: 38, height: 16),
        const Radius.circular(5));
    canvas.drawRRect(body, fillPaint(c.primary));
    canvas.drawCircle(Offset(carX - 11, trackY - 5), 5, fillPaint(c.text));
    canvas.drawCircle(Offset(carX + 11, trackY - 5), 5, fillPaint(c.text));
    // Velocity arrow (blue) and acceleration arrow (orange).
    drawArrow(canvas, Offset(carX, trackY - 30), Offset(carX + v(t) * 4, trackY - 30), c.primary);
    drawArrow(canvas, Offset(carX, trackY - 44), Offset(carX + a * 10, trackY - 44), c.accent, width: 2);
    drawText(canvas, 't = ${fmt(t, 1)} s    s = ${fmt(s(t), 1)} m    v = ${fmt(v(t), 1)} m/s', const Offset(12, 8),
        color: c.text, size: 13, weight: FontWeight.w700);
    drawText(canvas, tl('→ acceleration'), Offset(size.width - 12, 8),
        color: c.accent, size: 11, weight: FontWeight.w700, anchor: Alignment.topRight);
    drawText(canvas, tl('→ velocity'), Offset(size.width - 12, 24),
        color: c.primary, size: 11, weight: FontWeight.w700, anchor: Alignment.topRight);

    // ---- Graphs ----
    final top = size.height * 0.40;
    final h = size.height - top - 22;
    final gw = (size.width - 40 - 48 - 14) / 2;
    final sGraph = Graph(Rect.fromLTWH(40, top, gw, h), xMin: 0, xMax: tEnd, yMin: sMin, yMax: sMax);
    var vMin = math.min(0.0, math.min(v(0), v(tEnd)));
    var vMax = math.max(0.0, math.max(v(0), v(tEnd)));
    if (vMax - vMin < 4) vMax = vMin + 4;
    vMin -= 1;
    vMax += 1;
    final vGraph = Graph(Rect.fromLTWH(40 + gw + 48, top, gw, h), xMin: 0, xMax: tEnd, yMin: vMin, yMax: vMax);

    sGraph.drawFrame(canvas, c, xLabel: 't (s)', yLabel: 's (m)');
    vGraph.drawFrame(canvas, c, xLabel: 't (s)', yLabel: 'v (m/s)');

    // Area under v–t up to now = displacement.
    final area = Path()..moveTo(vGraph.map(0, 0).dx, vGraph.map(0, 0).dy);
    for (var i = 0; i <= 40; i++) {
      final tt = t * i / 40;
      final p = vGraph.map(tt, v(tt));
      area.lineTo(p.dx, p.dy);
    }
    final end = vGraph.map(t, 0);
    area
      ..lineTo(end.dx, end.dy)
      ..close();
    canvas.drawPath(area, fillPaint(c.secondary.withValues(alpha: 0.22)));
    drawText(canvas, tl('shaded area = displacement'), Offset(vGraph.rect.right - 4, vGraph.rect.top + 4),
        color: c.secondary, size: 10, anchor: Alignment.topRight);

    final sPts = [for (var i = 0; i <= 100; i++) Offset(tEnd * i / 100, s(tEnd * i / 100))];
    sGraph.plot(canvas, sPts, strokePaint(c.secondary, 2.5));
    vGraph.plot(canvas, [Offset(0, v(0)), Offset(tEnd, v(tEnd))], strokePaint(c.primary, 2.5));

    for (final g in [sGraph, vGraph]) {
      drawDashedLine(canvas, Offset(g.map(t, 0).dx, g.rect.top), Offset(g.map(t, 0).dx, g.rect.bottom),
          strokePaint(c.textDim, 1));
    }
    canvas.drawCircle(sGraph.map(t, s(t)), 5, fillPaint(c.secondary));
    canvas.drawCircle(vGraph.map(t, v(t)), 5, fillPaint(c.primary));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
