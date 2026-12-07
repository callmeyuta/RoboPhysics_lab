import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../widgets/controls.dart';
import 'common.dart';

final _gravities = <double, String>{9.81: 'Earth', 3.71: 'Mars', 1.62: 'Moon', 24.79: 'Jupiter'};

/// One launch: everything about the parabola follows from these four numbers.
class _Shot {
  const _Shot(this.v0, this.angleDeg, this.h0, this.g);
  final double v0, angleDeg, h0, g;

  double get vx => v0 * math.cos(deg2rad(angleDeg));
  double get vy => v0 * math.sin(deg2rad(angleDeg));
  double get flightTime => (vy + math.sqrt(vy * vy + 2 * g * h0)) / g;
  double get range => vx * flightTime;
  double get maxHeight => h0 + vy * vy / (2 * g);
  Offset at(double t) => Offset(vx * t, h0 + vy * t - 0.5 * g * t * t);

  Path path(WorldView vp) {
    final p = Path();
    const n = 120;
    for (var i = 0; i <= n; i++) {
      final pt = vp.p(at(flightTime * i / n));
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    return p;
  }
}

class ProjectileLab extends StatefulWidget {
  const ProjectileLab({super.key});

  @override
  State<ProjectileLab> createState() => _ProjectileLabState();
}

class _ProjectileLabState extends State<ProjectileLab> with SingleTickerProviderStateMixin {
  double v0 = 20, angle = 45, h0 = 0, g = 9.81;
  final pinned = <_Shot>[];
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
    final shot = _Shot(v0, angle, h0, g);
    return LabLayout(
      canvas: CanvasBox(painter: _ProjectilePainter(shot, List.of(pinned), clock, c)),
      toolbar: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          PlaybackBar(clock: clock),
          FilledButton.tonalIcon(
            onPressed: pinned.length >= 4 ? null : () => setState(() => pinned.add(shot)),
            icon: const Icon(Icons.push_pin_outlined, size: 18),
            label: const Text('Pin this curve'),
          ),
          if (pinned.isNotEmpty)
            TextButton.icon(
              onPressed: () => setState(pinned.clear),
              icon: const Icon(Icons.clear, size: 18),
              label: const Text('Clear pins'),
            ),
        ],
      ),
      readouts: [
        Readout('Range R', fmt(shot.range, 1), unit: 'm', color: c.primary),
        Readout('Max height H', fmt(shot.maxHeight, 1), unit: 'm', color: c.secondary),
        Readout('Flight time', fmt(shot.flightTime, 2), unit: 's'),
        Readout('vx (constant)', fmt(shot.vx, 1), unit: 'm/s', color: c.accent),
        Readout('vy at launch', fmt(shot.vy, 1), unit: 'm/s', color: c.good),
      ],
      controls: [
        ParamSlider(
          symbol: 'v₀',
          label: 'Launch speed',
          value: v0,
          min: 2,
          max: 50,
          unit: 'm/s',
          onChanged: (v) => _update(() => v0 = v),
        ),
        ParamSlider(
          symbol: 'θ',
          label: 'Launch angle',
          value: angle,
          min: 1,
          max: 89,
          unit: '°',
          decimals: 0,
          color: c.accent,
          onChanged: (v) => _update(() => angle = v),
        ),
        ParamSlider(
          symbol: 'h₀',
          label: 'Launch height',
          value: h0,
          min: 0,
          max: 30,
          unit: 'm',
          color: c.secondary,
          onChanged: (v) => _update(() => h0 = v),
        ),
        ChoiceRow<double>(
          label: 'Gravity g',
          value: g,
          options: {for (final e in _gravities.entries) e.key: '${e.value} ${e.key}'},
          onChanged: (v) => _update(() => g = v),
        ),
      ],
    );
  }
}

class _ProjectilePainter extends CustomPainter {
  _ProjectilePainter(this.shot, this.pinned, this.clock, this.c) : super(repaint: clock);
  final _Shot shot;
  final List<_Shot> pinned;
  final SimClock clock;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final all = [shot, ...pinned];
    final maxX = math.max(1.0, all.map((s) => s.range).reduce(math.max));
    final maxY = math.max(1.0, all.map((s) => s.maxHeight).reduce(math.max));
    final world = Rect.fromLTRB(-maxX * 0.05, -maxY * 0.08, maxX * 1.06, maxY * 1.18);
    final vp = WorldView.fit(size, world, padding: 16);

    drawWorldGrid(canvas, size, vp, c);

    // Ground and launch platform.
    final ground = vp.toPx(0, 0).dy;
    canvas.drawRect(Rect.fromLTRB(0, ground, size.width, size.height), fillPaint(c.grid.withValues(alpha: 0.7)));
    canvas.drawLine(Offset(0, ground), Offset(size.width, ground), strokePaint(c.axis, 2));
    if (shot.h0 > 0) {
      final top = vp.toPx(0, shot.h0);
      canvas.drawRect(Rect.fromLTRB(top.dx - 26, top.dy, top.dx, ground), fillPaint(c.gridStrong));
    }

    // Pinned curves for comparison.
    for (final p in pinned) {
      drawDashedPath(canvas, p.path(vp), strokePaint(c.textDim, 1.6));
      final land = vp.toPx(p.range, 0);
      drawText(canvas, '${fmt(p.v0, 0)} m/s @ ${fmt(p.angleDeg, 0)}°', land + const Offset(0, -6),
          color: c.textDim, size: 10, anchor: Alignment.bottomCenter);
    }

    // Current trajectory.
    canvas.drawPath(shot.path(vp), strokePaint(c.primary, 3));

    // Max height marker.
    final tApex = shot.vy / shot.g;
    final apex = vp.p(shot.at(tApex));
    drawDashedLine(canvas, Offset(apex.dx, ground), apex, strokePaint(c.secondary, 1.4));
    drawText(canvas, 'H = ${fmt(shot.maxHeight, 1)} m', apex + const Offset(6, -4),
        color: c.secondary, size: 12, weight: FontWeight.w700, anchor: Alignment.bottomLeft);

    // Range marker.
    final launchGround = vp.toPx(0, 0);
    final landing = vp.toPx(shot.range, 0);
    drawArrow(canvas, Offset(launchGround.dx, ground + 14), Offset(landing.dx, ground + 14), c.primary, width: 1.5, head: 7);
    drawText(canvas, 'R = ${fmt(shot.range, 1)} m', Offset((launchGround.dx + landing.dx) / 2, ground + 18),
        color: c.primary, size: 12, weight: FontWeight.w700, anchor: Alignment.topCenter);

    // Launch angle arc.
    final launch = vp.toPx(0, shot.h0);
    final rad = deg2rad(shot.angleDeg);
    canvas.drawArc(Rect.fromCircle(center: launch, radius: 34), -rad, rad, false, strokePaint(c.accent, 2));
    drawText(canvas, 'θ = ${fmt(shot.angleDeg, 0)}°', launch + Offset(40, -14 * math.sin(rad / 2) - 4),
        color: c.accent, size: 11, weight: FontWeight.w700, anchor: Alignment.centerLeft);

    // Animated ball. Long flights are sped up so one loop lasts ≤ 4 s.
    final speed = math.max(1.0, shot.flightTime / 4);
    final cycle = shot.flightTime + 0.8 * speed;
    final t = math.min((clock.time * speed) % cycle, shot.flightTime);
    final ball = vp.p(shot.at(t));
    const k = 2.2; // pixels per m/s for velocity arrows
    final vyNow = shot.vy - shot.g * t;
    drawArrow(canvas, ball, ball + Offset(shot.vx * k, 0), c.accent, width: 2);
    drawArrow(canvas, ball, ball + Offset(0, -vyNow * k), c.good, width: 2);
    drawArrow(canvas, ball, ball + Offset(shot.vx * k, -vyNow * k), c.text.withValues(alpha: 0.5), width: 1.4);
    canvas.drawCircle(ball, 7, fillPaint(c.danger));
    canvas.drawCircle(ball, 7, strokePaint(c.background, 1.5));

    drawText(canvas, 't = ${fmt(t, 2)} s   vx = ${fmt(shot.vx, 1)}   vy = ${fmt(vyNow, 1)} m/s', const Offset(10, 8),
        color: c.text, size: 12, weight: FontWeight.w700, background: c.background);
    if (speed > 1.01) {
      drawText(canvas, 'playback ×${fmt(speed, 1)}', Offset(size.width - 10, 8),
          color: c.textDim, size: 11, anchor: Alignment.topRight, background: c.background);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
