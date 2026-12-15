import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/sound.dart';
import '../widgets/controls.dart';
import 'common.dart';
import 'view3d.dart';
import '../l10n/tr.dart';

Map<double, String> get _gravities => {9.81: tl('Earth'), 3.71: tl('Mars'), 1.62: tl('Moon'), 24.79: tl('Jupiter')};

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

  /// How much faster than real time the ball is animated. Set by the same throw on Earth (so a long, fast
  /// throw still loops in about 4 s) and NOT by this gravity: on the Moon the ball really does float about
  /// 6× longer than on Earth, and on Jupiter it falls back much sooner.
  double get playback => math.max(1.0, _Shot(v0, angleDeg, h0, 9.81).flightTime / 4);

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
  bool view3d = false;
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
      // Air rushing past the ball: louder and higher-pitched the faster it flies. It is fastest at
      // launch and landing and slowest at the top of the arc, where only vx is left.
      sounds: [
        SoundSpec(SoundKind.whoosh, (_) {
          if (!clock.running) return SoundFrame.silent;
          final playback = shot.playback;
          final cycle = shot.flightTime + 0.8 * playback;
          final t = (clock.time * playback) % cycle;
          if (t >= shot.flightTime) return SoundFrame.silent;
          final v = math.sqrt(shot.vx * shot.vx + math.pow(shot.vy - g * t, 2));
          return SoundFrame(250 + 55 * v, (v / 45).clamp(0.08, 1.0));
        }),
      ],
      canvas: view3d
          ? Orbit3DBox(
              semanticLabel: tl('The flight in 3D. From the side the path is a parabola; from above it is a straight line, because nothing pushes the ball sideways.'),
              painter: (view) => _Projectile3DPainter(shot, clock, view, c),
            )
          : CanvasBox(painter: _ProjectilePainter(shot, List.of(pinned), clock, c)),
      toolbar: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          PlaybackBar(clock: clock),
          FilterChip(
            avatar: const Icon(Icons.threed_rotation, size: 18),
            label: Text(tl('3D view')),
            selected: view3d,
            onSelected: (x) => setState(() => view3d = x),
          ),
          FilledButton.tonalIcon(
            onPressed: pinned.length >= 4 ? null : () => setState(() => pinned.add(shot)),
            icon: const Icon(Icons.push_pin_outlined, size: 18),
            label: Text(tl('Pin this curve')),
          ),
          if (pinned.isNotEmpty)
            TextButton.icon(
              onPressed: () => setState(pinned.clear),
              icon: const Icon(Icons.clear, size: 18),
              label: Text(tl('Clear pins')),
            ),
        ],
      ),
      readouts: [
        Readout(tl('Range R'), fmt(shot.range, 1), unit: 'm', color: c.primary),
        Readout(tl('Max height H'), fmt(shot.maxHeight, 1), unit: 'm', color: c.secondary),
        Readout(tl('Flight time'), fmt(shot.flightTime, 2), unit: 's'),
        Readout(tl('vx (constant)'), fmt(shot.vx, 1), unit: 'm/s', color: c.accent),
        Readout(tl('vy at launch'), fmt(shot.vy, 1), unit: 'm/s', color: c.good),
      ],
      controls: [
        ParamSlider(
          symbol: 'v₀',
          label: tl('Launch speed'),
          value: v0,
          min: 2,
          max: 50,
          unit: 'm/s',
          onChanged: (v) => _update(() => v0 = v),
        ),
        ParamSlider(
          symbol: 'θ',
          label: tl('Launch angle'),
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
          label: tl('Launch height'),
          value: h0,
          min: 0,
          max: 30,
          unit: 'm',
          color: c.secondary,
          onChanged: (v) => _update(() => h0 = v),
        ),
        ChoiceRow<double>(
          label: tl('Gravity g'),
          value: g,
          options: {for (final e in _gravities.entries) e.key: '${e.value} ${e.key == 24.79 ? '24.8' : e.key}'},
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
      // Label each pinned curve above its own top point, clear of the launch angle and the landing marks.
      final top = vp.p(p.at(math.max(0.0, p.vy / p.g)));
      drawText(canvas, '${fmt(p.v0, 0)} m/s @ ${fmt(p.angleDeg, 0)}°', top + const Offset(0, -6),
          color: c.textDim, size: 10, anchor: Alignment.bottomCenter, background: c.background);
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

    // Animated ball, sped up only for long, fast throws (see _Shot.playback), so gravity changes how long it flies.
    final speed = shot.playback;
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

    drawText(canvas, tl('t = {0} s   vx = {1}   vy = {2} m/s', [fmt(t, 2), fmt(shot.vx, 1), fmt(vyNow, 1)]), const Offset(10, 8),
        color: c.text, size: 12, weight: FontWeight.w700, background: c.background);
    if (speed > 1.01) {
      drawText(canvas, tl('playback ×{0}', [fmt(speed, 1)]), Offset(size.width - 10, 8),
          color: c.textDim, size: 11, anchor: Alignment.topRight, background: c.background);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// The same throw in 3D, aimed 30° to the left of the x-axis. From the side: a parabola.
/// From above: a straight line (gravity only pulls down, so the sideways motion never changes).
class _Projectile3DPainter extends CustomPainter {
  _Projectile3DPainter(this.shot, this.clock, this.view, this.c) : super(repaint: clock);
  final _Shot shot;
  final SimClock clock;
  final View3D view;
  final VizColors c;

  static const heading = 30.0;

  @override
  void paint(Canvas canvas, Size size) {
    final range = math.max(1.0, shot.range);
    final hx = math.cos(deg2rad(heading)), hy = math.sin(deg2rad(heading));
    Vec3 w(Offset p) => Vec3(p.dx * hx, p.dx * hy, p.dy); // (distance, height) → 3D
    final ext = range * 1.05;
    final radius = math.max(ext / 2, shot.maxHeight / 2) * 1.15;
    final pr = Projector(view, size,
        center: Vec3(ext * hx / 2, ext * hy / 2, shot.maxHeight / 2), radius: radius, zoom: 1.35);

    // Ground grid.
    final step = niceStep(ext, targetTicks: 6);
    final gx = (ext * hx / step).ceil() + 1, gy = (ext * hy / step).ceil() + 1;
    for (var i = -1; i <= gx; i++) {
      canvas.drawLine(pr.p(Vec3(i * step, -step, 0)), pr.p(Vec3(i * step, gy * step, 0)), strokePaint(c.grid, 1));
    }
    for (var j = -1; j <= gy; j++) {
      canvas.drawLine(pr.p(Vec3(-step, j * step, 0)), pr.p(Vec3(gx * step, j * step, 0)), strokePaint(c.grid, 1));
    }
    drawArrow(canvas, pr.p(const Vec3(0, 0, 0)), pr.p(Vec3(step * 1.5, 0, 0)), c.axis, width: 1.2, head: 6);
    drawArrow(canvas, pr.p(const Vec3(0, 0, 0)), pr.p(Vec3(0, step * 1.5, 0)), c.axis, width: 1.2, head: 6);
    drawArrow(canvas, pr.p(const Vec3(0, 0, 0)), pr.p(Vec3(0, 0, step * 1.5)), c.axis, width: 1.2, head: 6);

    const n = 120;
    final path = [for (var i = 0; i <= n; i++) w(shot.at(shot.flightTime * i / n))];
    final shadow = [for (final v in path) Vec3(v.x, v.y, 0)];
    canvas.drawPath(pr.polyline(shadow), strokePaint(c.textDim.withValues(alpha: 0.6), 1.5));
    canvas.drawPath(pr.polyline(path), strokePaint(c.primary, 2.6));

    // The ball, on the same timing as the 2D view.
    final playback = shot.playback;
    final cycle = shot.flightTime + 0.8 * playback;
    final t = math.min((clock.time * playback) % cycle, shot.flightTime);
    final ball = w(shot.at(t));
    final ground = Vec3(ball.x, ball.y, 0);
    drawDashedLine(canvas, pr.p(ball), pr.p(ground), strokePaint(c.textDim, 1));
    canvas.drawCircle(pr.p(ground), 4, fillPaint(c.textDim.withValues(alpha: 0.6)));
    canvas.drawCircle(pr.p(ball), 8, fillPaint(c.secondary));

    drawText(canvas, tl('grey: the ball\'s shadow on the ground (always a straight line)'), Offset(10, size.height - 8),
        color: c.textDim, size: 10, anchor: Alignment.bottomLeft, background: c.background);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
