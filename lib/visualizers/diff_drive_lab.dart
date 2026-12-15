import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/sound.dart';
import '../widgets/controls.dart';
import 'common.dart';
import '../l10n/tr.dart';

/// v = (v_R + v_L)/2, ω = (v_R − v_L)/b: a two-wheeled robot seen from above.
class DiffDriveLab extends StatefulWidget {
  const DiffDriveLab({super.key});

  @override
  State<DiffDriveLab> createState() => _DiffDriveLabState();
}

class _DiffDriveLabState extends State<DiffDriveLab> with SingleTickerProviderStateMixin {
  double vl = 0.3, vr = 0.5, b = 0.3;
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
    final v = (vr + vl) / 2;
    final w = (vr - vl) / b;
    final straight = w.abs() < 1e-3;
    final spin = v.abs() < 1e-3 && !straight;
    final pivot = !straight && !spin && (vl.abs() < 1e-3 || vr.abs() < 1e-3);
    final motion = straight
        ? (v.abs() < 1e-3 ? tl('Standing still') : (v > 0 ? tl('Straight ahead') : tl('Straight backwards')))
        : spin
            ? tl('Spinning in place')
            : pivot
                ? (w > 0 ? tl('Pivoting left on one wheel (R = b/2)') : tl('Pivoting right on one wheel (R = b/2)'))
                : (w > 0 ? tl('Arc, turning left') : tl('Arc, turning right'));
    return LabLayout(
      // Two wheel motors: the faster wheel sounds higher, so turning is something you can hear.
      sounds: [
        SoundSpec(SoundKind.motor, (_) => clock.running ? motorHum(vl, 1, low: 70, high: 330) : SoundFrame.silent),
        SoundSpec(SoundKind.motor, (_) => clock.running ? motorHum(vr, 1, low: 74, high: 345) : SoundFrame.silent),
      ],
      canvas: CanvasBox(aspectRatio: 4 / 3, painter: _DiffDrivePainter(vl, vr, b, clock, c)),
      toolbar: Row(children: [PlaybackBar(clock: clock)]),
      readouts: [
        Readout(tl('Forward speed v'), fmt(v, 2), unit: 'm/s', color: c.primary),
        Readout(tl('Turn rate ω'), fmt(w, 2), unit: 'rad/s', color: c.accent),
        Readout(tl('Turn rate in °/s'), fmt(rad2deg(w), 0), unit: '°/s'),
        Readout(tl('Turn radius R = v/ω'), straight ? '∞' : fmt(v / w, 2), unit: straight ? '' : 'm'),
        Readout(tl('Motion'), motion, color: c.good),
      ],
      controls: [
        ParamSlider(symbol: 'v_L', label: tl('Left wheel speed'), value: vl, min: -1, max: 1, unit: 'm/s', decimals: 2,
            color: c.secondary, onChanged: (x) => _update(() => vl = x)),
        ParamSlider(symbol: 'v_R', label: tl('Right wheel speed'), value: vr, min: -1, max: 1, unit: 'm/s', decimals: 2,
            color: c.danger, onChanged: (x) => _update(() => vr = x)),
        ParamSlider(symbol: 'b', label: tl('Wheel base (distance between wheels)'), value: b, min: 0.1, max: 0.6, unit: 'm',
            decimals: 2, onChanged: (x) => _update(() => b = x)),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final preset in [
            (tl('Straight'), 0.5, 0.5),
            (tl('Gentle left'), 0.35, 0.5),
            (tl('Sharp right'), 0.6, 0.1),
            (tl('Spin in place'), -0.4, 0.4),
            (tl('Pivot on left wheel'), 0.0, 0.4),
          ])
            ActionChip(label: Text(preset.$1), onPressed: () => _update(() {
                  vl = preset.$2;
                  vr = preset.$3;
                })),
        ]),
      ],
    );
  }
}

class _DiffDrivePainter extends CustomPainter {
  _DiffDrivePainter(this.vl, this.vr, this.b, this.clock, this.c) : super(repaint: clock);
  final double vl, vr, b;
  final SimClock clock;
  final VizColors c;

  static const duration = 8.0;
  static const h0 = math.pi / 2; // start facing "up"

  double get v => (vr + vl) / 2;
  double get w => (vr - vl) / b;

  /// Exact pose after time t, starting at the origin facing +y.
  (Offset, double) pose(double t) {
    if (w.abs() < 1e-6) return (Offset(v * math.cos(h0) * t, v * math.sin(h0) * t), h0);
    final r = v / w;
    final h = h0 + w * t;
    return (Offset(r * (math.sin(h) - math.sin(h0)), -r * (math.cos(h) - math.cos(h0))), h);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Bounds of the whole path.
    final pts = [for (var i = 0; i <= 200; i++) pose(duration * i / 200).$1];
    var minX = pts.map((p) => p.dx).reduce(math.min), maxX = pts.map((p) => p.dx).reduce(math.max);
    var minY = pts.map((p) => p.dy).reduce(math.min), maxY = pts.map((p) => p.dy).reduce(math.max);
    final cx = (minX + maxX) / 2, cy = (minY + maxY) / 2;
    final half = math.max(1.2, math.max(maxX - minX, maxY - minY) / 2 + 0.5);
    final vp = WorldView.fit(size, Rect.fromLTRB(cx - half, cy - half, cx + half, cy + half), padding: 10);
    drawWorldGrid(canvas, size, vp, c);

    final path = Path();
    for (var i = 0; i < pts.length; i++) {
      final p = vp.p(pts[i]);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    drawDashedPath(canvas, path, strokePaint(c.primary.withValues(alpha: 0.6), 2));
    canvas.drawCircle(vp.toPx(0, 0), 4, fillPaint(c.textDim));
    drawText(canvas, tl('start'), vp.toPx(0, 0) + const Offset(6, 4), color: c.textDim, size: 10);

    final t = clock.time % duration;
    final (pos, heading) = pose(t);
    final px = vp.p(pos);

    // Instantaneous centre of curvature (ICC).
    if (w.abs() > 1e-6) {
      final r = v / w;
      final icc = pos + Offset(-r * math.sin(heading), r * math.cos(heading));
      if (r.abs() < half * 3) {
        drawDashedLine(canvas, px, vp.p(icc), strokePaint(c.accent.withValues(alpha: 0.7), 1.2));
        canvas.drawCircle(vp.p(icc), 5, fillPaint(c.accent));
        // Put the label on the far side of the turn centre, away from the robot, so the body never covers it
        // (when pivoting on one wheel the turn centre sits right under the robot).
        final away = vp.p(icc) - px;
        final dir = away.distance < 1 ? const Offset(1, 0) : away / away.distance;
        final gap = math.max(0.0, math.max(28.0, b * vp.scale) * 0.9 - away.distance) + 10;
        drawText(canvas, tl('ICC (turn centre)'), vp.p(icc) + dir * gap, color: c.accent, size: 11, weight: FontWeight.w700,
            background: c.background,
            anchor: Alignment(dir.dx.abs() > dir.dy.abs() ? -dir.dx.sign : 0, dir.dx.abs() > dir.dy.abs() ? 0 : -dir.dy.sign));
      }
    }

    // Robot body, drawn in its own frame (forward = +x, pixel y = robot's right side).
    final bodyPx = math.max(28.0, b * vp.scale);
    canvas.save();
    canvas.translate(px.dx, px.dy);
    canvas.rotate(-heading);
    final body = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: bodyPx * 1.1, height: bodyPx * 0.8), const Radius.circular(6));
    canvas.drawRRect(body, fillPaint(c.gridStrong));
    canvas.drawRRect(body, strokePaint(c.text, 1.5));
    final wheelW = bodyPx * 0.5, wheelH = bodyPx * 0.16;
    final left = Offset(0, -bodyPx / 2), right = Offset(0, bodyPx / 2);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: left, width: wheelW, height: wheelH), const Radius.circular(3)),
        fillPaint(c.secondary));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: right, width: wheelW, height: wheelH), const Radius.circular(3)),
        fillPaint(c.danger));
    drawArrow(canvas, Offset.zero, Offset(bodyPx * 0.75, 0), c.text, width: 2, head: 8);
    const k = 70.0; // px per m/s for wheel speed arrows
    drawArrow(canvas, left - Offset(0, wheelH), left + Offset(vl * k, -wheelH), c.secondary, width: 2.5, head: 8);
    drawArrow(canvas, right + Offset(0, wheelH), right + Offset(vr * k, wheelH), c.danger, width: 2.5, head: 8);
    canvas.restore();

    // Heading is measured from the +x axis, like the code (which starts at heading = π/2 = 90°, facing +y).
    final headingDeg = (rad2deg(heading) % 360 + 360) % 360;
    drawText(canvas, tl('t = {0} s   heading = {1}°', [fmt(t, 1), fmt(headingDeg, 0)]), const Offset(10, 8),
        color: c.text, size: 12, weight: FontWeight.w700, background: c.background);
    drawText(canvas, tl('■ left wheel'), Offset(size.width - 10, 8), color: c.secondary, size: 11, anchor: Alignment.topRight);
    drawText(canvas, tl('■ right wheel'), Offset(size.width - 10, 24), color: c.danger, size: 11, anchor: Alignment.topRight);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
