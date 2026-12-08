import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../widgets/controls.dart';
import 'common.dart';
import '../l10n/tr.dart';

class PidRun {
  PidRun(this.x, this.u, this.overshoot, this.settle, this.finalError);
  final List<Offset> x; // position vs time
  final List<Offset> u; // controller output vs time
  final double overshoot; // percent
  final double? settle; // seconds, before the load hits
  final double finalError;
}

/// Simulates a PID controller moving a 1 kg cart (with friction) to x = 1 m.
PidRun simulatePid(double kp, double ki, double kd, {required bool load}) {
  const dt = 0.001, tEnd = 10.0, mass = 1.0, friction = 1.0, uMax = 20.0, setpoint = 1.0;
  var x = 0.0, v = 0.0, integral = 0.0, prevError = setpoint;
  final xs = <Offset>[], us = <Offset>[];
  var peak = 0.0;
  double? lastOutside;
  for (var i = 0; i <= tEnd / dt; i++) {
    final t = i * dt;
    final error = setpoint - x;
    final derivative = (error - prevError) / dt;
    prevError = error;
    final raw = kp * error + ki * (integral + error * dt) + kd * derivative;
    final out = raw.clamp(-uMax, uMax);
    if (out == raw) integral += error * dt; // anti-windup: stop integrating while saturated
    final disturbance = load && t >= 5 ? 2.0 : 0.0;
    final acc = (out - friction * v - disturbance) / mass;
    v += acc * dt;
    x += v * dt;
    if (t < 5) {
      peak = math.max(peak, x);
      if ((x - setpoint).abs() > 0.02) lastOutside = t;
    }
    if (i % 20 == 0) {
      xs.add(Offset(t, x));
      us.add(Offset(t, out));
    }
  }
  final settled = lastOutside == null || lastOutside < 4.9;
  return PidRun(xs, us, math.max(0, (peak - setpoint) / setpoint * 100), settled ? (lastOutside ?? 0) : null, setpoint - x);
}

class PidLab extends StatefulWidget {
  const PidLab({super.key});

  @override
  State<PidLab> createState() => _PidLabState();
}

class _PidLabState extends State<PidLab> {
  double kp = 6, ki = 0, kd = 1;
  bool load = true;

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final run = simulatePid(kp, ki, kd, load: load);
    return LabLayout(
      canvas: CanvasBox(aspectRatio: 16 / 11, painter: _PidPainter(run, load, c)),
      readouts: [
        Readout(tl('Overshoot'), fmt(run.overshoot, 1), unit: '%', color: run.overshoot > 20 ? c.danger : c.good),
        Readout(tl('Settling time (±2%)'), run.settle == null ? tl('not settled') : fmt(run.settle!, 2), unit: run.settle == null ? '' : 's',
            color: run.settle == null ? c.danger : null),
        Readout(tl('Error at t = 10 s'), fmt(run.finalError, 3), unit: 'm', color: run.finalError.abs() > 0.02 ? c.danger : c.good),
      ],
      controls: [
        ParamSlider(symbol: 'Kp', label: tl('Proportional gain: push harder when far away'), value: kp, min: 0, max: 30,
            decimals: 1, color: c.primary, onChanged: (v) => setState(() => kp = v)),
        ParamSlider(symbol: 'Ki', label: tl('Integral gain: fix leftover error over time'), value: ki, min: 0, max: 15,
            decimals: 1, color: c.good, onChanged: (v) => setState(() => ki = v)),
        ParamSlider(symbol: 'Kd', label: tl('Derivative gain: brake when approaching fast'), value: kd, min: 0, max: 6,
            decimals: 2, color: c.secondary, onChanged: (v) => setState(() => kd = v)),
        ToggleRow(
          label: tl('Apply a constant load at t = 5 s'),
          subtitle: tl('Like a robot arm suddenly picking up a weight. Watch what Ki does.'),
          value: load,
          onChanged: (v) => setState(() => load = v),
        ),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final p in [
            (tl('P only'), 6.0, 0.0, 0.0),
            ('PD', 6.0, 0.0, 1.5),
            (tl('PID (tuned)'), 12.0, 6.0, 3.0),
            (tl('Too aggressive'), 30.0, 10.0, 0.2),
          ])
            ActionChip(label: Text(p.$1), onPressed: () => setState(() {
                  kp = p.$2;
                  ki = p.$3;
                  kd = p.$4;
                })),
        ]),
      ],
    );
  }
}

class _PidPainter extends CustomPainter {
  _PidPainter(this.run, this.load, this.c);
  final PidRun run;
  final bool load;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final maxX = run.x.map((p) => p.dy).reduce(math.max);
    final minX = run.x.map((p) => p.dy).reduce(math.min);
    final top = Graph(Rect.fromLTWH(44, 28, size.width - 58, size.height * 0.56),
        xMin: 0, xMax: 10, yMin: math.max(-1, math.min(-0.1, minX - 0.1)), yMax: math.min(3, math.max(1.5, maxX + 0.1)));
    final bottom = Graph(Rect.fromLTWH(44, size.height * 0.56 + 52, size.width - 58, size.height * 0.44 - 74),
        xMin: 0, xMax: 10, yMin: -22, yMax: 22);

    for (final g in [top, bottom]) {
      if (load) {
        final l = g.map(5, 0).dx;
        canvas.drawRect(Rect.fromLTRB(l, g.rect.top, g.rect.right, g.rect.bottom), fillPaint(c.danger.withValues(alpha: 0.07)));
      }
    }
    top.drawFrame(canvas, c, xLabel: 't (s)', yLabel: tl('position (m)'));
    bottom.drawFrame(canvas, c, xLabel: 't (s)', yLabel: tl('motor command u (N)'));

    // ±2% band and setpoint.
    final band = Rect.fromPoints(top.map(0, 1.02), top.map(10, 0.98));
    canvas.drawRect(band, fillPaint(c.good.withValues(alpha: 0.15)));
    top.plot(canvas, const [Offset(0, 1), Offset(10, 1)], strokePaint(c.good, 1.5), dashed: true);
    top.plot(canvas, run.x, strokePaint(c.primary, 2.6));
    bottom.plot(canvas, run.u, strokePaint(c.accent, 2));
    bottom.plot(canvas, const [Offset(0, 20), Offset(10, 20)], strokePaint(c.danger.withValues(alpha: 0.5), 1), dashed: true);
    bottom.plot(canvas, const [Offset(0, -20), Offset(10, -20)], strokePaint(c.danger.withValues(alpha: 0.5), 1), dashed: true);

    drawText(canvas, tl('setpoint = 1 m'), top.map(0.1, 1) + const Offset(4, -4), color: c.good, size: 11,
        weight: FontWeight.w700, anchor: Alignment.bottomLeft);
    if (load) {
      drawText(canvas, tl('load applied →'), top.map(5, top.yMax) + const Offset(4, 18), color: c.danger, size: 11);
    }
    drawText(canvas, tl('motor limit ±20 N'), bottom.map(10, 20) + const Offset(-4, -2), color: c.danger, size: 10,
        anchor: Alignment.bottomRight);
    drawText(canvas, tl('Cart position response'), const Offset(12, 6), color: c.text, size: 13, weight: FontWeight.w700);
  }

  @override
  bool shouldRepaint(covariant _PidPainter old) => old.run != run || old.c != c || old.load != load;
}
