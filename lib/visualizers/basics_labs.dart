import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/sound.dart';
import '../widgets/controls.dart';
import 'common.dart';
import '../l10n/tr.dart';

// ───────────────────────── Speed, distance & time ─────────────────────────

class SpeedLab extends StatefulWidget {
  const SpeedLab({super.key});

  @override
  State<SpeedLab> createState() => _SpeedLabState();
}

class _SpeedLabState extends State<SpeedLab> with SingleTickerProviderStateMixin {
  static const distance = 100.0;
  double va = 5, vb = 7, headStart = 20;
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
    final ta = distance / va, tb = (distance + headStart) / vb;
    final winner = (ta - tb).abs() < 0.05 ? tl('Tie!') : (ta < tb ? tl('A wins') : tl('B wins'));
    return LabLayout(
      canvas: CanvasBox(aspectRatio: 16 / 11, painter: _SpeedPainter(va, vb, headStart, clock, c)),
      toolbar: Row(children: [PlaybackBar(clock: clock)]),
      readouts: [
        Readout(tl('A: time = 100 m ÷ {0} m/s', [fmt(va, 1)]), fmt(ta, 1), unit: 's', color: c.primary),
        Readout(tl('B: time = {0} m ÷ {1} m/s', [fmt(distance + headStart, 0), fmt(vb, 1)]), fmt(tb, 1), unit: 's', color: c.danger),
        Readout(tl('Result'), winner, color: c.good),
        Readout(tl('A in km/h'), fmt(va * 3.6, 1), unit: 'km/h'),
      ],
      controls: [
        ParamSlider(symbol: 'v_A', label: tl('Speed of runner A'), value: va, min: 1, max: 12, unit: 'm/s',
            color: c.primary, onChanged: (x) => _update(() => va = x)),
        ParamSlider(symbol: 'v_B', label: tl('Speed of runner B'), value: vb, min: 1, max: 12, unit: 'm/s',
            color: c.danger, onChanged: (x) => _update(() => vb = x)),
        ParamSlider(symbol: 'd', label: tl('Extra distance B must run (starts behind)'), value: headStart, min: 0, max: 60, unit: 'm',
            decimals: 0, color: c.secondary, onChanged: (x) => _update(() => headStart = x)),
      ],
    );
  }
}

class _SpeedPainter extends CustomPainter {
  _SpeedPainter(this.va, this.vb, this.headStart, this.clock, this.c) : super(repaint: clock);
  final double va, vb, headStart;
  final SimClock clock;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    const goal = _SpeedLabState.distance;
    final ta = goal / va, tb = (goal + headStart) / vb;
    final tEnd = math.max(ta, tb);
    final t = math.min(clock.time % (tEnd + 1.5), tEnd);
    final posA = math.min(va * t, goal), posB = math.min(vb * t - headStart, goal);

    // Track: −headStart … 100 m.
    final l = 40.0, r = size.width - 30;
    double px(double m) => l + (m + headStart) / (goal + headStart) * (r - l);
    final laneA = size.height * 0.12, laneB = size.height * 0.26;
    for (final y in [laneA, laneB]) {
      canvas.drawLine(Offset(l, y + 14), Offset(r, y + 14), strokePaint(c.gridStrong, 1.5));
    }
    canvas.drawLine(Offset(px(0), laneA - 14), Offset(px(0), laneB + 14), strokePaint(c.textDim, 1.5));
    canvas.drawLine(Offset(px(goal), laneA - 14), Offset(px(goal), laneB + 14), strokePaint(c.good, 3));
    drawText(canvas, tl('FINISH'), Offset(px(goal), laneA - 16), color: c.good, size: 10, weight: FontWeight.w800, anchor: Alignment.bottomCenter);
    drawText(canvas, tl('start A'), Offset(px(0), laneA - 16), color: c.textDim, size: 10, anchor: Alignment.bottomCenter);
    canvas.drawCircle(Offset(px(posA), laneA), 10, fillPaint(c.primary));
    canvas.drawCircle(Offset(px(posB), laneB), 10, fillPaint(c.danger));
    drawText(canvas, 'A', Offset(px(posA), laneA), color: c.background, size: 11, weight: FontWeight.w800, anchor: Alignment.center);
    drawText(canvas, 'B', Offset(px(posB), laneB), color: c.background, size: 11, weight: FontWeight.w800, anchor: Alignment.center);
    drawText(canvas, 't = ${fmt(t, 1)} s', Offset(10, size.height * 0.33), color: c.text, size: 13, weight: FontWeight.w800);

    // Distance–time graph: steeper line = faster.
    final g = Graph(Rect.fromLTWH(44, size.height * 0.44, size.width - 58, size.height * 0.48),
        xMin: 0, xMax: tEnd, yMin: -headStart, yMax: goal);
    g.drawFrame(canvas, c, xLabel: tl('time (s)'), yLabel: tl('position (m)'));
    g.plot(canvas, [const Offset(0, 0), Offset(ta, goal)], strokePaint(c.primary, 2.6));
    g.plot(canvas, [Offset(0, -headStart), Offset(tb, goal)], strokePaint(c.danger, 2.6));
    canvas.drawCircle(g.map(t, posA), 5, fillPaint(c.primary));
    canvas.drawCircle(g.map(t, posB), 5, fillPaint(c.danger));
    drawText(canvas, tl('slope of each line = speed'), Offset(g.rect.left + 6, g.rect.top + 18), color: c.textDim, size: 11);
    // Where B catches A (if it does).
    if (vb > va) {
      final tc = headStart / (vb - va);
      if (tc > 0 && tc < math.min(ta, tb)) {
        final p = g.map(tc, va * tc);
        canvas.drawCircle(p, 6, strokePaint(c.accent, 2));
        drawText(canvas, tl('B overtakes at {0} s', [fmt(tc, 1)]), p + const Offset(8, 6), color: c.accent, size: 11, weight: FontWeight.w700,
            background: c.background);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ───────────────────────── Energy conservation ─────────────────────────

class EnergyLab extends StatefulWidget {
  const EnergyLab({super.key});

  @override
  State<EnergyLab> createState() => _EnergyLabState();
}

/// A cart on a valley-shaped track y(x) = A/2·(1 + cos(2πx/L)). The cart starts a little way in
/// (on the slope, so it rolls), and A is chosen so that its starting height is exactly h.
class EnergyRun {
  EnergyRun(this.h, this.mu) : amp = h / ((1 + math.cos(2 * math.pi * start / length)) / 2) {
    const g = 9.81, dt = 0.001;
    var x = start, v = 0.0;
    for (var i = 0; i <= duration / dt; i++) {
      if (i % 20 == 0) samples.add(Offset(x, v));
      final slope = this.slope(x);
      final ang = math.atan(slope);
      final gs = g * math.sin(ang), fr = mu * g * math.cos(ang);
      double a;
      if (v.abs() < 1e-3) {
        if (gs.abs() <= fr) {
          v = 0;
          continue; // friction holds it still
        }
        a = -gs + gs.sign * fr;
      } else {
        a = -gs - v.sign * fr;
      }
      v += a * dt;
      x = (x + v * math.cos(ang) * dt).clamp(0.0, length);
    }
  }

  static const length = 20.0, duration = 20.0, start = 0.3;
  final double h, mu, amp;
  final samples = <Offset>[]; // (x, v)

  double y(double x) => amp / 2 * (1 + math.cos(2 * math.pi * x / length));
  double slope(double x) => -amp / 2 * math.sin(2 * math.pi * x / length) * 2 * math.pi / length;
}

/// Energy in J below 1000 J, otherwise in kJ: (value, unit).
(String, String) energyText(double joules) =>
    joules.abs() < 1000 ? (fmt(joules, 0), 'J') : (fmt(joules / 1000, 2), 'kJ');

class _EnergyLabState extends State<EnergyLab> with SingleTickerProviderStateMixin {
  double h = 6, mass = 20, mu = 0.03;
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
    final run = EnergyRun(h, mu);
    final h0 = run.y(EnergyRun.start);
    final (eValue, eUnit) = energyText(mass * 9.81 * h0);
    return LabLayout(
      // Rolling noise follows the cart's speed: loudest at the bottom of the valley (most kinetic
      // energy), silent at the turning points (all potential).
      sounds: [
        SoundSpec(SoundKind.whoosh, (_) {
          if (!clock.running) return SoundFrame.silent;
          final i = ((clock.time % EnergyRun.duration) / EnergyRun.duration * (run.samples.length - 1)).round();
          final v = run.samples[i.clamp(0, run.samples.length - 1)].dy.abs();
          return SoundFrame(200 + 160 * v, (v / 14).clamp(0.0, 1.0));
        }),
      ],
      canvas: CanvasBox(painter: _EnergyPainter(run, mass, clock, c)),
      toolbar: Row(children: [PlaybackBar(clock: clock)]),
      readouts: [
        Readout(tl('Total energy E = mgh'), eValue, unit: eUnit, color: c.accent),
        Readout(tl('Top speed if no friction √(2gh)'), fmt(math.sqrt(2 * 9.81 * h0), 1), unit: 'm/s', color: c.primary),
        Readout(tl('Effect of mass on speed'), tl('none'), color: c.good),
      ],
      controls: [
        ParamSlider(symbol: 'h', label: tl('Starting height'), value: h, min: 1, max: 10, unit: 'm',
            color: c.secondary, onChanged: (x) => _update(() => h = x)),
        ParamSlider(symbol: 'm', label: tl('Mass of the cart'), value: mass, min: 1, max: 100, unit: 'kg', decimals: 0,
            onChanged: (x) => _update(() => mass = x)),
        ParamSlider(symbol: 'μ', label: tl('Friction (turns energy into heat)'), value: mu, min: 0, max: 0.2, decimals: 3,
            color: c.danger, onChanged: (x) => _update(() => mu = x)),
      ],
    );
  }
}

class _EnergyPainter extends CustomPainter {
  _EnergyPainter(this.run, this.mass, this.clock, this.c) : super(repaint: clock);
  final EnergyRun run;
  final double mass;
  final SimClock clock;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    const g = 9.81;
    final idx = ((clock.time % EnergyRun.duration) / EnergyRun.duration * (run.samples.length - 1)).round();
    final s = run.samples[idx.clamp(0, run.samples.length - 1)];
    final x = s.dx, v = s.dy;
    final e0 = mass * g * run.y(EnergyRun.start);
    final pe = mass * g * run.y(x), ke = 0.5 * mass * v * v;
    final heat = math.max(0.0, e0 - pe - ke);

    final trackSize = Size(size.width * 0.72, size.height);
    final vp = WorldView.fit(trackSize, const Rect.fromLTRB(-0.5, -1.2, 20.5, 11), padding: 14);
    final path = Path();
    for (var i = 0; i <= 200; i++) {
      final p = vp.toPx(EnergyRun.length * i / 200, run.y(EnergyRun.length * i / 200));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    final fill = Path.from(path)
      ..lineTo(vp.toPx(EnergyRun.length, -1.2).dx, vp.toPx(0, -1.2).dy)
      ..lineTo(vp.toPx(0, -1.2).dx, vp.toPx(0, -1.2).dy)
      ..close();
    canvas.drawPath(fill, fillPaint(c.grid));
    canvas.drawPath(path, strokePaint(c.axis, 3));
    final startY = vp.toPx(0, run.y(EnergyRun.start)).dy;
    drawDashedLine(canvas, Offset(vp.toPx(0, 0).dx, startY), Offset(vp.toPx(EnergyRun.length, 0).dx, startY), strokePaint(c.accent, 1.2));
    drawText(canvas, tl('start height: without friction it gets back up to here'), Offset(vp.toPx(10, 0).dx, startY - 4),
        color: c.accent, size: 10, anchor: Alignment.bottomCenter, background: c.background);

    final ang = math.atan(run.slope(x));
    final normal = Offset(-math.sin(ang), -math.cos(ang)); // screen-space, pointing up from the track
    final ball = vp.toPx(x, run.y(x)) + normal * 11;
    canvas.drawCircle(ball, 11, fillPaint(c.primary));
    final vdir = Offset(math.cos(ang), -math.sin(ang)) * v * 6;
    drawArrow(canvas, ball, ball + vdir, c.text, width: 2);
    drawText(canvas, 'v = ${fmt(v.abs(), 1)} m/s', const Offset(10, 8), color: c.text, size: 13, weight: FontWeight.w800);

    // Energy bars.
    // Room above the bars for the "100%" label and, above that, the title.
    final barTop = 52.0, barBot = size.height - 40;
    final bx = size.width * 0.76, bw = (size.width * 0.22) / 3 - 6;
    final items = [('KE', ke, c.primary), ('PE', pe, c.secondary), (tl('Heat'), heat, c.danger)];
    for (var i = 0; i < 3; i++) {
      final (name, value, color) = items[i];
      final left = bx + i * (bw + 6);
      final hgt = (barBot - barTop) * (value / e0).clamp(0.0, 1.0);
      canvas.drawRect(Rect.fromLTRB(left, barTop, left + bw, barBot), fillPaint(c.grid));
      canvas.drawRect(Rect.fromLTRB(left, barBot - hgt, left + bw, barBot), fillPaint(color));
      drawText(canvas, name, Offset(left + bw / 2, barBot + 4), color: color, size: 11, weight: FontWeight.w800, anchor: Alignment.topCenter);
      drawText(canvas, '${fmt(value / e0 * 100, 0)}%', Offset(left + bw / 2, barBot - hgt - 2), color: c.text, size: 10,
          anchor: Alignment.bottomCenter);
    }
    drawText(canvas, tl('KE + PE + Heat = constant'), Offset(bx + (bw * 3 + 12) / 2, barTop - 18), color: c.accent, size: 10,
        weight: FontWeight.w800, anchor: Alignment.bottomCenter);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
