import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/sound.dart';
import '../widgets/controls.dart';
import 'common.dart';
import '../l10n/tr.dart';

const _armWorld = Rect.fromLTRB(-4.3, -4.3, 4.3, 4.3);

/// Shared drawing for a planar two-link arm.
void drawTwoLinkArm(Canvas canvas, WorldView vp, VizColors c, double l1, double l2, double t1, double t2,
    {double alpha = 1, bool labels = true}) {
  final base = vp.toPx(0, 0);
  final elbowW = Offset(l1 * math.cos(t1), l1 * math.sin(t1));
  final tipW = elbowW + Offset(l2 * math.cos(t1 + t2), l2 * math.sin(t1 + t2));
  final elbow = vp.p(elbowW), tip = vp.p(tipW);
  canvas.drawLine(base, elbow, strokePaint(c.primary.withValues(alpha: alpha), 12));
  canvas.drawLine(elbow, tip, strokePaint(c.secondary.withValues(alpha: alpha), 9));
  canvas.drawCircle(base, 10, fillPaint(c.text.withValues(alpha: alpha)));
  canvas.drawCircle(elbow, 7, fillPaint(c.text.withValues(alpha: alpha)));
  canvas.drawCircle(tip, 6, fillPaint(c.accent.withValues(alpha: alpha)));
  if (!labels) return;

  // θ1 measured from the x-axis at the base.
  canvas.drawArc(Rect.fromCircle(center: base, radius: 30), 0, -t1, false, strokePaint(c.primary, 2));
  drawText(canvas, 'θ₁', base + Offset(40 * math.cos(t1 / 2), -40 * math.sin(t1 / 2)),
      color: c.primary, size: 13, weight: FontWeight.w800, anchor: Alignment.center);
  // θ2 measured from link 1's direction (dashed extension).
  final ext = vp.p(elbowW + Offset(math.cos(t1), math.sin(t1)) * 0.7);
  drawDashedLine(canvas, elbow, ext, strokePaint(c.textDim, 1.2));
  canvas.drawArc(Rect.fromCircle(center: elbow, radius: 26), -t1, -t2, false, strokePaint(c.secondary, 2));
  final mid = t1 + t2 / 2;
  drawText(canvas, 'θ₂', elbow + Offset(38 * math.cos(mid), -38 * math.sin(mid)),
      color: c.secondary, size: 13, weight: FontWeight.w800, anchor: Alignment.center);
}

void _drawWorkspace(Canvas canvas, WorldView vp, VizColors c, double l1, double l2) {
  final base = vp.toPx(0, 0);
  final ring = Path()
    ..fillType = PathFillType.evenOdd
    ..addOval(Rect.fromCircle(center: base, radius: (l1 + l2) * vp.scale))
    ..addOval(Rect.fromCircle(center: base, radius: (l1 - l2).abs() * vp.scale));
  canvas.drawPath(ring, fillPaint(c.good.withValues(alpha: 0.08)));
  canvas.drawCircle(base, (l1 + l2) * vp.scale, strokePaint(c.good.withValues(alpha: 0.4), 1));
  if ((l1 - l2).abs() > 0.01) {
    canvas.drawCircle(base, (l1 - l2).abs() * vp.scale, strokePaint(c.good.withValues(alpha: 0.4), 1));
  }
}

// ─────────────────────────── Forward kinematics ───────────────────────────

class ForwardKinematicsLab extends StatefulWidget {
  const ForwardKinematicsLab({super.key});

  @override
  State<ForwardKinematicsLab> createState() => _ForwardKinematicsLabState();
}

class _ForwardKinematicsLabState extends State<ForwardKinematicsLab> {
  double l1 = 2, l2 = 1.5, t1 = 40, t2 = 50;
  final trail = <Offset>[];
  final _shoulderRate = RateMeter(), _elbowRate = RateMeter();

  Offset get tip {
    final a = deg2rad(t1), b = deg2rad(t2);
    return Offset(l1 * math.cos(a) + l2 * math.cos(a + b), l1 * math.sin(a) + l2 * math.sin(a + b));
  }

  void _set(VoidCallback f, {bool keepTrail = true}) => setState(() {
        f();
        if (!keepTrail) trail.clear();
        trail.add(tip);
        if (trail.length > 300) trail.removeAt(0);
      });

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final p = tip;
    return LabLayout(
      // Each joint's motor hums while it turns; the shoulder motor is bigger, so it sounds lower.
      sounds: [
        SoundSpec(SoundKind.motor, (dt) => motorHum(_shoulderRate.update(t1, dt), 240, low: 60, high: 260)),
        SoundSpec(SoundKind.motor, (dt) => motorHum(_elbowRate.update(t2, dt), 240, low: 90, high: 380)),
      ],
      canvas: CanvasBox(aspectRatio: 4 / 3, painter: _FkPainter(l1, l2, t1, t2, List.of(trail), c)),
      toolbar: Row(children: [
        TextButton.icon(onPressed: () => setState(trail.clear), icon: const Icon(Icons.cleaning_services_outlined, size: 18), label: Text(tl('Clear trail'))),
      ]),
      readouts: [
        Readout(tl('End effector x'), fmt(p.dx, 2), unit: 'm', color: c.accent),
        Readout(tl('End effector y'), fmt(p.dy, 2), unit: 'm', color: c.accent),
        Readout(tl('Gripper angle θ₁+θ₂'), fmt(t1 + t2, 0), unit: '°'),
        Readout(tl('Distance from base'), fmt(p.distance, 2), unit: 'm'),
      ],
      controls: [
        ParamSlider(symbol: 'θ₁', label: tl('Shoulder joint angle'), value: t1, min: -180, max: 180, unit: '°', decimals: 0,
            color: c.primary, onChanged: (v) => _set(() => t1 = v)),
        ParamSlider(symbol: 'θ₂', label: tl('Elbow joint angle (relative to link 1)'), value: t2, min: -180, max: 180, unit: '°',
            decimals: 0, color: c.secondary, onChanged: (v) => _set(() => t2 = v)),
        ParamSlider(symbol: 'L₁', label: tl('Link 1 length'), value: l1, min: 0.5, max: 2, unit: 'm', decimals: 2,
            onChanged: (v) => _set(() => l1 = v, keepTrail: false)),
        ParamSlider(symbol: 'L₂', label: tl('Link 2 length'), value: l2, min: 0.5, max: 2, unit: 'm', decimals: 2,
            onChanged: (v) => _set(() => l2 = v, keepTrail: false)),
      ],
    );
  }
}

class _FkPainter extends CustomPainter {
  _FkPainter(this.l1, this.l2, this.t1, this.t2, this.trail, this.c);
  final double l1, l2, t1, t2;
  final List<Offset> trail;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final vp = WorldView.fit(size, _armWorld, padding: 10);
    drawWorldGrid(canvas, size, vp, c);
    _drawWorkspace(canvas, vp, c, l1, l2);
    for (var i = 0; i < trail.length; i++) {
      canvas.drawCircle(vp.p(trail[i]), 2, fillPaint(c.accent.withValues(alpha: 0.15 + 0.6 * i / trail.length)));
    }
    drawTwoLinkArm(canvas, vp, c, l1, l2, deg2rad(t1), deg2rad(t2));
    final a = deg2rad(t1), b = deg2rad(t2);
    final tip = Offset(l1 * math.cos(a) + l2 * math.cos(a + b), l1 * math.sin(a) + l2 * math.sin(a + b));
    drawText(canvas, '(${fmt(tip.dx, 2)}, ${fmt(tip.dy, 2)})', vp.p(tip) + const Offset(10, -8),
        color: c.accent, size: 12, weight: FontWeight.w800, background: c.background);
    drawText(canvas, tl('green ring = workspace (every point the tip can reach)'), const Offset(10, 8),
        color: c.good, size: 11, background: c.background);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ─────────────────────────── Inverse kinematics ───────────────────────────

/// Joint angles (radians) that put the tip at [target], or null if out of reach.
(double, double)? solveIk(Offset target, double l1, double l2, {required bool elbowUp}) {
  final d = (target.dx * target.dx + target.dy * target.dy - l1 * l1 - l2 * l2) / (2 * l1 * l2);
  if (d.abs() > 1) return null;
  var t2 = math.acos(d);
  if (elbowUp) t2 = -t2;
  final t1 = math.atan2(target.dy, target.dx) - math.atan2(l2 * math.sin(t2), l1 + l2 * math.cos(t2));
  return (t1, t2);
}

class InverseKinematicsLab extends StatefulWidget {
  const InverseKinematicsLab({super.key});

  @override
  State<InverseKinematicsLab> createState() => _InverseKinematicsLabState();
}

class _InverseKinematicsLabState extends State<InverseKinematicsLab> {
  double l1 = 2, l2 = 1.5;
  Offset target = const Offset(2.2, 1.4);
  bool elbowUp = true;
  final _shoulderRate = RateMeter(), _elbowRate = RateMeter();
  (double, double) _lastAngles = (0, 0);

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final sol = solveIk(target, l1, l2, elbowUp: elbowUp);
    final d = (target.distanceSquared - l1 * l1 - l2 * l2) / (2 * l1 * l2);
    if (sol != null) _lastAngles = (rad2deg(sol.$1), rad2deg(sol.$2));
    return LabLayout(
      // The joint motors hum as the arm follows the target (out of reach = the arm stays still).
      sounds: [
        SoundSpec(SoundKind.motor, (dt) => motorHum(_shoulderRate.update(_lastAngles.$1, dt), 240, low: 60, high: 260)),
        SoundSpec(SoundKind.motor, (dt) => motorHum(_elbowRate.update(_lastAngles.$2, dt), 240, low: 90, high: 380)),
      ],
      canvas: Semantics(
        image: true,
        label: tl('Two-link robot arm reaching for a target point. Use the x and y sliders to move the target; the results list the joint angles and whether the target is reachable.'),
        child: ExcludeSemantics(child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: ColoredBox(
            color: c.background,
            child: LayoutBuilder(builder: (context, box) {
              final size = Size(box.maxWidth, box.maxHeight);
              final vp = WorldView.fit(size, _armWorld, padding: 10);
              void move(Offset px) => setState(() => target = vp.toWorld(px));
              return GestureDetector(
                onTapDown: (e) => move(e.localPosition),
                onPanUpdate: (e) => move(e.localPosition),
                child: CustomPaint(painter: _IkPainter(l1, l2, target, elbowUp, c), child: const SizedBox.expand()),
              );
            }),
          ),
        ),
      )),
      ),
      readouts: [
        Readout(tl('Target'), '(${fmt(target.dx, 2)}, ${fmt(target.dy, 2)})', unit: 'm', color: c.accent),
        Readout(tl('θ₁ (shoulder)'), sol == null ? '—' : fmt(rad2deg(sol.$1), 1), unit: '°', color: c.primary),
        Readout(tl('θ₂ (elbow)'), sol == null ? '—' : fmt(rad2deg(sol.$2), 1), unit: '°', color: c.secondary),
        Readout(tl('D = cos θ₂'), fmt(d, 3), color: d.abs() > 1 ? c.danger : null),
        Readout(tl('Reachable?'), sol == null ? (d < -1 ? tl('NO: too close, D < −1') : tl('NO: too far, D > 1')) : tl('yes'),
            color: sol == null ? c.danger : c.good),
      ],
      controls: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Icon(Icons.touch_app_outlined, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(child: Text(tl('Tap or drag on the canvas, or use the x and y sliders, to move the target. The arm solves its own joint angles.'))),
          ]),
        ),
        ParamSlider(symbol: 'x', label: tl('Target x position'), value: target.dx, min: -4, max: 4, unit: 'm', decimals: 2,
            color: c.accent, onChanged: (v) => setState(() => target = Offset(v, target.dy))),
        ParamSlider(symbol: 'y', label: tl('Target y position'), value: target.dy, min: -4, max: 4, unit: 'm', decimals: 2,
            color: c.accent, onChanged: (v) => setState(() => target = Offset(target.dx, v))),
        ChoiceRow<bool>(
          label: tl('Solution branch'),
          value: elbowUp,
          options: {true: tl('Elbow up'), false: tl('Elbow down')},
          onChanged: (v) => setState(() => elbowUp = v),
        ),
        ParamSlider(symbol: 'L₁', label: tl('Link 1 length'), value: l1, min: 0.5, max: 2, unit: 'm', decimals: 2,
            onChanged: (v) => setState(() => l1 = v)),
        ParamSlider(symbol: 'L₂', label: tl('Link 2 length'), value: l2, min: 0.5, max: 2, unit: 'm', decimals: 2,
            color: c.secondary, onChanged: (v) => setState(() => l2 = v)),
      ],
    );
  }
}

class _IkPainter extends CustomPainter {
  _IkPainter(this.l1, this.l2, this.target, this.elbowUp, this.c);
  final double l1, l2;
  final Offset target;
  final bool elbowUp;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final vp = WorldView.fit(size, _armWorld, padding: 10);
    drawWorldGrid(canvas, size, vp, c);
    _drawWorkspace(canvas, vp, c, l1, l2);

    final sol = solveIk(target, l1, l2, elbowUp: elbowUp);
    final other = solveIk(target, l1, l2, elbowUp: !elbowUp);
    if (sol == null) {
      // Out of reach: show the closest pose the arm can make and the gap that is left.
      final a = math.atan2(target.dy, target.dx);
      final tooClose = target.distance < (l1 - l2).abs();
      if (tooClose) {
        // Inside the hole of the workspace: fold the elbow right back (θ₂ = ±180°), which brings the tip
        // as close to the base as it can get, |L₁ − L₂|, on the target's side.
        final t1 = l1 >= l2 ? a : a + math.pi;
        final t2 = elbowUp ? -math.pi : math.pi;
        drawTwoLinkArm(canvas, vp, c, l1, l2, t1, t2, alpha: 0.45, labels: false);
        final reach = Offset(math.cos(a), math.sin(a)) * (l1 - l2).abs();
        drawDashedLine(canvas, vp.p(reach), vp.p(target), strokePaint(c.danger, 2));
      } else {
        drawTwoLinkArm(canvas, vp, c, l1, l2, a, 0, alpha: 0.45, labels: false);
        final reach = Offset(math.cos(a), math.sin(a)) * (l1 + l2);
        drawDashedLine(canvas, vp.p(reach), vp.p(target), strokePaint(c.danger, 2));
      }
      drawText(
          canvas,
          tooClose
              ? tl('Out of reach: target is too close to the base (inside the hole of the green ring)')
              : tl('Out of reach: target is outside the green workspace'),
          const Offset(10, 8),
          color: c.danger, size: 12, weight: FontWeight.w700, background: c.background, maxWidth: size.width - 20);
    } else {
      if (other != null) drawTwoLinkArm(canvas, vp, c, l1, l2, other.$1, other.$2, alpha: 0.18, labels: false);
      drawTwoLinkArm(canvas, vp, c, l1, l2, sol.$1, sol.$2);
      drawText(canvas, tl('faded arm = the other valid solution'), const Offset(10, 8),
          color: c.textDim, size: 11, background: c.background);
    }

    final p = vp.p(target);
    final col = sol == null ? c.danger : c.accent;
    canvas.drawCircle(p, 12, strokePaint(col, 2));
    canvas.drawLine(p - const Offset(17, 0), p + const Offset(17, 0), strokePaint(col, 1.5));
    canvas.drawLine(p - const Offset(0, 17), p + const Offset(0, 17), strokePaint(col, 1.5));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
