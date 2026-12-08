import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/sound.dart';
import '../widgets/controls.dart';
import 'arm_labs.dart';
import 'common.dart';
import '../l10n/tr.dart';

/// Result of simulating a 2-link arm (vertical plane, gravity) under PD control.
class ArmRun {
  ArmRun(this.q1, this.q2, this.peakTorque);
  final List<Offset> q1, q2; // (time, angle in degrees)
  final double peakTorque;
}

const armL1 = 0.5, armL2 = 0.5, armM1 = 1.0, armFriction = 0.3;
const armDuration = 5.0;

/// Point masses at the end of each link:
///   M(q)·q̈ + C(q, q̇) + G(q) + b·q̇ = τ
///   τ = Kp·(q_target − q) − Kd·q̇  (+ G(q) when gravity compensation is on)
ArmRun simulateArm({
  required double kp,
  required double kd,
  required double payload,
  required bool gravityComp,
  required double t1Deg,
  required double t2Deg,
}) {
  const g = 9.81, dt = 0.001, l1 = armL1, l2 = armL2, m1 = armM1;
  final m2 = payload;
  final qt1 = deg2rad(t1Deg), qt2 = deg2rad(t2Deg);
  var q1 = -math.pi / 2, q2 = 0.0, w1 = 0.0, w2 = 0.0; // start hanging straight down
  final out1 = <Offset>[], out2 = <Offset>[];
  var peak = 0.0;
  for (var i = 0; i <= armDuration / dt; i++) {
    final c2 = math.cos(q2), s2 = math.sin(q2);
    final m11 = (m1 + m2) * l1 * l1 + m2 * l2 * l2 + 2 * m2 * l1 * l2 * c2;
    final m12 = m2 * l2 * l2 + m2 * l1 * l2 * c2;
    final m22 = m2 * l2 * l2;
    final h = m2 * l1 * l2 * s2;
    final cv1 = -h * (2 * w1 * w2 + w2 * w2);
    final cv2 = h * w1 * w1;
    final g1 = (m1 + m2) * g * l1 * math.cos(q1) + m2 * g * l2 * math.cos(q1 + q2);
    final g2 = m2 * g * l2 * math.cos(q1 + q2);

    var tau1 = kp * (qt1 - q1) - kd * w1;
    var tau2 = kp * (qt2 - q2) - kd * w2;
    if (gravityComp) {
      tau1 += g1;
      tau2 += g2;
    }
    peak = math.max(peak, math.max(tau1.abs(), tau2.abs()));

    final r1 = tau1 - cv1 - g1 - armFriction * w1;
    final r2 = tau2 - cv2 - g2 - armFriction * w2;
    final det = m11 * m22 - m12 * m12;
    final a1 = (m22 * r1 - m12 * r2) / det;
    final a2 = (-m12 * r1 + m11 * r2) / det;
    w1 += a1 * dt;
    w2 += a2 * dt;
    q1 += w1 * dt;
    q2 += w2 * dt;
    if (i % 20 == 0) {
      out1.add(Offset(i * dt, rad2deg(q1)));
      out2.add(Offset(i * dt, rad2deg(q2)));
    }
  }
  return ArmRun(out1, out2, peak);
}

class ArmDynamicsLab extends StatefulWidget {
  const ArmDynamicsLab({super.key});

  @override
  State<ArmDynamicsLab> createState() => _ArmDynamicsLabState();
}

class _ArmDynamicsLabState extends State<ArmDynamicsLab> with SingleTickerProviderStateMixin {
  double kp = 40, kd = 6, payload = 1, t1 = 30, t2 = 60;
  bool gravityComp = false;
  late final SimClock clock = SimClock(this);
  final _r1 = RateMeter(), _r2 = RateMeter();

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
    final run = simulateArm(kp: kp, kd: kd, payload: payload, gravityComp: gravityComp, t1Deg: t1, t2Deg: t2);
    final e1 = t1 - run.q1.last.dy, e2 = t2 - run.q2.last.dy;
    double angleAt(List<Offset> q) {
      final t = math.min(clock.time % (armDuration + 1), armDuration);
      return q[(t / armDuration * (q.length - 1)).round().clamp(0, q.length - 1)].dy;
    }

    return LabLayout(
      // Joint motors hum with the simulated joint speed: loud while swinging up, quiet once settled.
      // Low Kd (little damping) makes the hum wobble as the arm oscillates.
      sounds: [
        SoundSpec(SoundKind.motor, (dt) => clock.running
            ? motorHum(_r1.update(angleAt(run.q1), dt), 300, low: 60, high: 260)
            : SoundFrame.silent),
        SoundSpec(SoundKind.motor, (dt) => clock.running
            ? motorHum(_r2.update(angleAt(run.q2), dt), 300, low: 90, high: 380)
            : SoundFrame.silent),
      ],
      canvas: CanvasBox(aspectRatio: 16 / 10, painter: _ArmDynPainter(run, t1, t2, clock, c)),
      toolbar: Row(children: [PlaybackBar(clock: clock)]),
      readouts: [
        Readout(tl('Shoulder error at 5 s'), fmt(e1, 1), unit: '°', color: e1.abs() > 2 ? c.danger : c.good),
        Readout(tl('Elbow error at 5 s'), fmt(e2, 1), unit: '°', color: e2.abs() > 2 ? c.danger : c.good),
        Readout(tl('Peak motor torque'), fmt(run.peakTorque, 1), unit: 'N·m', color: c.accent),
      ],
      controls: [
        ToggleRow(
          label: tl('Gravity compensation'),
          subtitle: tl('Add the torque G(q) the controller needs just to hold the arm up.'),
          value: gravityComp,
          onChanged: (x) => _update(() => gravityComp = x),
        ),
        ParamSlider(symbol: 'Kp', label: tl('Stiffness gain (pulls towards the target)'), value: kp, min: 0, max: 150, decimals: 0,
            color: c.primary, onChanged: (x) => _update(() => kp = x)),
        ParamSlider(symbol: 'Kd', label: tl('Damping gain (resists speed)'), value: kd, min: 0, max: 30, decimals: 1,
            color: c.secondary, onChanged: (x) => _update(() => kd = x)),
        ParamSlider(symbol: 'm₂', label: tl('Payload at the gripper'), value: payload, min: 0.1, max: 3, unit: 'kg', decimals: 2,
            color: c.danger, onChanged: (x) => _update(() => payload = x)),
        ParamSlider(symbol: 'θ₁*', label: tl('Target shoulder angle'), value: t1, min: -60, max: 150, unit: '°', decimals: 0,
            color: c.accent, onChanged: (x) => _update(() => t1 = x)),
        ParamSlider(symbol: 'θ₂*', label: tl('Target elbow angle'), value: t2, min: -150, max: 150, unit: '°', decimals: 0,
            color: c.accent, onChanged: (x) => _update(() => t2 = x)),
      ],
    );
  }
}

class _ArmDynPainter extends CustomPainter {
  _ArmDynPainter(this.run, this.t1, this.t2, this.clock, this.c) : super(repaint: clock);
  final ArmRun run;
  final double t1, t2;
  final SimClock clock;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final t = math.min(clock.time % (armDuration + 1), armDuration);
    final idx = (t / armDuration * (run.q1.length - 1)).round().clamp(0, run.q1.length - 1);
    final q1 = run.q1[idx].dy, q2 = run.q2[idx].dy;

    // Arm view (left half).
    final armSize = Size(size.width * 0.48, size.height);
    final vp = WorldView.fit(armSize, const Rect.fromLTRB(-1.1, -1.1, 1.1, 1.1), padding: 12);
    canvas.save();
    canvas.clipRect(Offset.zero & armSize);
    drawWorldGrid(canvas, armSize, vp, c);
    drawTwoLinkArm(canvas, vp, c, armL1, armL2, deg2rad(t1), deg2rad(t2), alpha: 0.18, labels: false);
    drawTwoLinkArm(canvas, vp, c, armL1, armL2, deg2rad(q1), deg2rad(q2), labels: false);
    final gpos = vp.toPx(0.85, 0.9);
    drawArrow(canvas, gpos, gpos + const Offset(0, 30), c.secondary, width: 2.5);
    drawText(canvas, 'g', gpos + const Offset(6, 8), color: c.secondary, size: 13, weight: FontWeight.w800);
    drawText(canvas, tl('faded = target pose'), const Offset(10, 8), color: c.textDim, size: 11, background: c.background);
    canvas.restore();

    // Joint angle graphs (right half).
    final values = [...run.q1.map((p) => p.dy), ...run.q2.map((p) => p.dy), t1, t2];
    final yMin = values.reduce(math.min) - 10, yMax = values.reduce(math.max) + 10;
    final g = Graph(Rect.fromLTWH(size.width * 0.56, 34, size.width * 0.41, size.height - 70),
        xMin: 0, xMax: armDuration, yMin: yMin, yMax: yMax);
    g.drawFrame(canvas, c, xLabel: 't (s)', yLabel: tl('angle (°)'));
    g.plot(canvas, [Offset(0, t1), Offset(armDuration, t1)], strokePaint(c.primary.withValues(alpha: 0.6), 1.2), dashed: true);
    g.plot(canvas, [Offset(0, t2), Offset(armDuration, t2)], strokePaint(c.secondary.withValues(alpha: 0.6), 1.2), dashed: true);
    g.plot(canvas, run.q1, strokePaint(c.primary, 2.4));
    g.plot(canvas, run.q2, strokePaint(c.secondary, 2.4));
    final x = g.map(t, 0).dx;
    drawDashedLine(canvas, Offset(x, g.rect.top), Offset(x, g.rect.bottom), strokePaint(c.textDim, 1));
    drawText(canvas, tl('— shoulder θ₁'), Offset(g.rect.right - 4, g.rect.top + 4), color: c.primary, size: 11, weight: FontWeight.w700,
        anchor: Alignment.topRight);
    drawText(canvas, tl('— elbow θ₂'), Offset(g.rect.right - 4, g.rect.top + 20), color: c.secondary, size: 11, weight: FontWeight.w700,
        anchor: Alignment.topRight);
    drawText(canvas, tl('dashed = target'), Offset(g.rect.right - 4, g.rect.top + 36), color: c.textDim, size: 10,
        anchor: Alignment.topRight);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
