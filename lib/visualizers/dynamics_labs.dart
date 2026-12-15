import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/sound.dart';
import '../widgets/controls.dart';
import 'common.dart';
import '../l10n/tr.dart';

// ───────────────────────────── Gears ─────────────────────────────

class GearsLab extends StatefulWidget {
  const GearsLab({super.key});

  @override
  State<GearsLab> createState() => _GearsLabState();
}

class _GearsLabState extends State<GearsLab> with SingleTickerProviderStateMixin {
  static const efficiency = 0.95;
  double n1 = 12, n2 = 36, rpm = 30, torque = 1;
  late final SimClock clock = SimClock(this);

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final ratio = n2.round() / n1.round();
    final pIn = torque * rpm * 2 * math.pi / 60;
    return LabLayout(
      // Two shafts: the motor side and the output side. The pitch ratio you hear is the gear ratio.
      sounds: [
        SoundSpec(SoundKind.motor, (_) => clock.running ? SoundFrame(6 * rpm, 0.7) : SoundFrame.silent),
        SoundSpec(SoundKind.motor, (_) => clock.running ? SoundFrame(6 * rpm / ratio, 0.7) : SoundFrame.silent),
      ],
      canvas: CanvasBox(painter: _GearsPainter(n1.round(), n2.round(), rpm, torque, clock, c)),
      toolbar: Row(children: [PlaybackBar(clock: clock)]),
      readouts: [
        Readout(tl('Gear ratio N₂ : N₁'), '${fmt(ratio, 2)} : 1', color: c.primary),
        Readout(tl('Output speed'), fmt(rpm / ratio, 1), unit: 'rpm', color: c.secondary),
        Readout(tl('Output torque'), fmt(torque * ratio * efficiency, 2), unit: 'N·m', color: c.accent),
        Readout(tl('Power in → out'), '${fmt(pIn, 1)} → ${fmt(pIn * efficiency, 1)}', unit: 'W'),
      ],
      controls: [
        ParamSlider(symbol: 'N₁', label: tl('Teeth on the driver gear (motor)'), value: n1, min: 8, max: 40, decimals: 0,
            onChanged: (x) => setState(() => n1 = x.roundToDouble())),
        ParamSlider(symbol: 'N₂', label: tl('Teeth on the driven gear (output)'), value: n2, min: 8, max: 60, decimals: 0,
            color: c.secondary, onChanged: (x) => setState(() => n2 = x.roundToDouble())),
        ParamSlider(symbol: 'ω₁', label: tl('Motor speed'), value: rpm, min: 5, max: 60, unit: 'rpm', decimals: 0,
            color: c.good, onChanged: (x) => setState(() => rpm = x)),
        ParamSlider(symbol: 'τ₁', label: tl('Motor torque'), value: torque, min: 0.1, max: 5, unit: 'N·m', decimals: 2,
            color: c.accent, onChanged: (x) => setState(() => torque = x)),
      ],
    );
  }
}

Path gearPath(Offset center, int teeth, double module, double phase) {
  final r = teeth * module / 2;
  final rTip = r + module, rRoot = r - 1.25 * module;
  final pitch = 2 * math.pi / teeth;
  final path = Path();
  Offset at(double rad, double ang) => center + Offset(math.cos(ang), math.sin(ang)) * rad;
  for (var k = 0; k < teeth; k++) {
    final th = phase + k * pitch;
    final pts = [
      at(rRoot, th - 0.5 * pitch),
      at(rRoot, th - 0.28 * pitch),
      at(rTip, th - 0.13 * pitch),
      at(rTip, th + 0.13 * pitch),
      at(rRoot, th + 0.28 * pitch),
    ];
    for (var i = 0; i < pts.length; i++) {
      (k == 0 && i == 0) ? path.moveTo(pts[i].dx, pts[i].dy) : path.lineTo(pts[i].dx, pts[i].dy);
    }
  }
  return path..close();
}

class _GearsPainter extends CustomPainter {
  _GearsPainter(this.n1, this.n2, this.rpm, this.torque, this.clock, this.c) : super(repaint: clock);
  final int n1, n2;
  final double rpm, torque;
  final SimClock clock;
  final VizColors c;

  void _gear(Canvas canvas, Offset center, int n, double m, double phase, Color color) {
    final p = gearPath(center, n, m, phase);
    canvas.drawPath(p, fillPaint(color.withValues(alpha: 0.22)));
    canvas.drawPath(p, strokePaint(color, 2));
    canvas.drawCircle(center, n * m / 2 * 0.25, strokePaint(color, 2));
    final marker = center + Offset(math.cos(phase), math.sin(phase)) * (n * m / 2 * 0.8);
    canvas.drawLine(center, marker, strokePaint(color, 3));
    canvas.drawCircle(marker, 5, fillPaint(c.accent));
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Leave room for the caption at the top and one row of labels underneath the gears.
    final m = math.min(size.width * 0.84 / (n1 + n2 + 4), (size.height - 96) / (math.max(n1, n2) + 2));
    final r1 = n1 * m / 2, r2 = n2 * m / 2;
    final rMax = math.max(n1, n2) * m / 2 + m; // outer (tooth tip) radius of the bigger gear
    final totalW = 2 * r1 + 2 * r2;
    final c1 = Offset((size.width - totalW) / 2 + r1, 32 + rMax);
    final c2 = c1 + Offset(r1 + r2, 0);
    final a1 = clock.time * rpm / 60 * 2 * math.pi;
    final a2 = math.pi + math.pi / n2 - a1 * n1 / n2;
    _gear(canvas, c1, n1, m, a1, c.primary);
    _gear(canvas, c2, n2, m, a2, c.secondary);
    // Both labels on one row below the gears: the driver's reads leftwards from where the gears meet,
    // the driven one's rightwards, so neither lies on top of the other gear's teeth.
    final labelY = c1.dy + rMax + 8;
    drawText(canvas, tl('Driver: {0} teeth · {1} rpm', [n1, fmt(rpm, 0)]), Offset(c1.dx + r1 - 6, labelY), color: c.primary,
        size: 12, weight: FontWeight.w800, anchor: Alignment.topRight);
    drawText(canvas, tl('Driven: {0} teeth · {1} rpm', [n2, fmt(rpm * n1 / n2, 1)]), Offset(c2.dx - r2 + 6, labelY),
        color: c.secondary, size: 12, weight: FontWeight.w800, anchor: Alignment.topLeft);
    drawText(canvas, n2 > n1 ? tl('Big output gear: slower but stronger (more torque)')
        : (n2 < n1 ? tl('Small output gear: faster but weaker') : tl('Equal gears: same speed, opposite direction')),
        const Offset(10, 8), color: c.text, size: 13, weight: FontWeight.w800);
    drawText(canvas, tl('Gears that mesh turn in opposite directions'), Offset(size.width - 10, size.height - 8), color: c.textDim,
        size: 11, anchor: Alignment.bottomRight);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ───────────────────────── Wheels on a slope ─────────────────────────

class TractionLab extends StatefulWidget {
  const TractionLab({super.key});

  @override
  State<TractionLab> createState() => _TractionLabState();
}

class TractionState {
  TractionState(this.m, this.rCm, this.tau, this.mu, this.slopeDeg) {
    final th = deg2rad(slopeDeg);
    normal = m * 9.81 * math.cos(th);
    gravity = m * 9.81 * math.sin(th);
    drive = tau / (rCm / 100);
    traction = mu * normal;
    slipping = drive > traction;
    accel = (math.min(drive, traction) - gravity) / m;
  }
  final double m, rCm, tau, mu, slopeDeg;
  late final double normal, gravity, drive, traction, accel;
  late final bool slipping;
}

class _TractionLabState extends State<TractionLab> with SingleTickerProviderStateMixin {
  double m = 10, rCm = 5, tau = 3, mu = 0.7, slope = 15;
  late final SimClock clock = SimClock(this);

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final s = TractionState(m, rCm, tau, mu, slope);
    final status = s.slipping ? (s.accel < 0 ? tl('Wheels spin, slides back') : tl('Wheels spin (slipping)')) : (s.accel < 0 ? tl('Rolls back') : tl('Climbs'));
    return LabLayout(
      // Wheel motors hum with wheel speed; when the tyres lose grip you also hear them squeal.
      sounds: [
        SoundSpec(SoundKind.motor, (_) {
          if (!clock.running) return SoundFrame.silent;
          final wheelSpeed = s.slipping ? 2.5 : (s.accel * (clock.time % 3.0)).abs();
          return motorHum(math.max(wheelSpeed, s.tau > 0 ? 0.2 : 0), 3, low: 60, high: 320);
        }),
        SoundSpec(SoundKind.whoosh, (_) => clock.running && s.slipping ? const SoundFrame(2600, 0.5) : SoundFrame.silent),
      ],
      canvas: CanvasBox(painter: _TractionPainter(s, clock, c)),
      toolbar: Row(children: [PlaybackBar(clock: clock)]),
      readouts: [
        Readout(tl('Wheel force τ / r'), fmt(s.drive, 1), unit: 'N', color: c.accent),
        Readout(tl('Grip limit μN'), fmt(s.traction, 1), unit: 'N', color: c.good),
        Readout(tl('Gravity down slope'), fmt(s.gravity, 1), unit: 'N', color: c.secondary),
        Readout(tl('Acceleration'), fmt(s.accel, 2), unit: 'm/s²', color: s.accel >= 0 ? c.primary : c.danger),
        Readout(tl('Result'), status, color: s.slipping || s.accel < 0 ? c.danger : c.good),
        Readout(tl('Steepest slope grip allows'), fmt(rad2deg(math.atan(mu)), 0), unit: '°'),
      ],
      controls: [
        ParamSlider(symbol: 'θ', label: tl('Slope angle'), value: slope, min: 0, max: 40, unit: '°', decimals: 0,
            color: c.secondary, onChanged: (x) => setState(() => slope = x)),
        ParamSlider(symbol: 'τ', label: tl('Total motor torque at the wheels'), value: tau, min: 0, max: 10, unit: 'N·m', decimals: 2,
            color: c.accent, onChanged: (x) => setState(() => tau = x)),
        ParamSlider(symbol: 'r', label: tl('Wheel radius'), value: rCm, min: 2, max: 15, unit: 'cm',
            onChanged: (x) => setState(() => rCm = x)),
        ParamSlider(symbol: 'm', label: tl('Robot mass'), value: m, min: 1, max: 50, unit: 'kg',
            onChanged: (x) => setState(() => m = x)),
        ParamSlider(symbol: 'μ', label: tl('Tyre grip (friction coefficient)'), value: mu, min: 0.1, max: 1.2, decimals: 2,
            color: c.good, onChanged: (x) => setState(() => mu = x)),
      ],
    );
  }
}

class _TractionPainter extends CustomPainter {
  _TractionPainter(this.s, this.clock, this.c) : super(repaint: clock);
  final TractionState s;
  final SimClock clock;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final th = deg2rad(s.slopeDeg);
    final t = clock.time % 3.0;
    final dist = 0.5 * s.accel * t * t;
    final center = Offset(size.width * 0.45, size.height * 0.62);
    final k = size.height * 0.28 / math.max(math.max(s.drive, s.traction), math.max(s.m * 9.81, 1));

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-th);
    // Ground (scrolls as the robot moves: the camera follows the robot).
    canvas.drawRect(Rect.fromLTRB(-size.width, 0, size.width, size.height), fillPaint(c.grid));
    canvas.drawLine(Offset(-size.width, 0), Offset(size.width, 0), strokePaint(c.axis, 2));
    const spacing = 34.0;
    final shift = (dist * 60) % spacing;
    for (var x = -size.width - shift; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 2), Offset(x - 9, 12), strokePaint(c.gridStrong, 1.4));
    }
    // Robot body and wheels.
    final wr = 6 + s.rCm * 1.4;
    const bodyW = 110.0, bodyH = 44.0;
    final body = Rect.fromLTWH(-bodyW / 2, -wr - bodyH + 6, bodyW, bodyH);
    canvas.drawRRect(RRect.fromRectAndRadius(body, const Radius.circular(8)), fillPaint(c.primary.withValues(alpha: 0.3)));
    canvas.drawRRect(RRect.fromRectAndRadius(body, const Radius.circular(8)), strokePaint(c.primary, 2));
    drawText(canvas, '${fmt(s.m, 0)} kg', body.center, color: c.text, size: 12, weight: FontWeight.w800, anchor: Alignment.center);
    final spin = s.slipping ? clock.time * 14 : dist / (s.rCm / 100);
    for (final wx in [-bodyW / 2 + wr, bodyW / 2 - wr]) {
      final wc = Offset(wx, -wr);
      canvas.drawCircle(wc, wr, fillPaint(c.text));
      canvas.drawLine(wc, wc + Offset.fromDirection(spin, wr * 0.8), strokePaint(c.background, 2));
    }
    // Forces along the slope (local x = up-slope).
    final bodyMid = Offset(0, -wr - bodyH / 2 + 6);
    drawArrow(canvas, Offset(bodyW / 2, bodyMid.dy - 8), Offset(bodyW / 2 + s.drive * k, bodyMid.dy - 8), c.accent, width: 3.5);
    drawArrow(canvas, Offset(-bodyW / 2, bodyMid.dy + 8), Offset(-bodyW / 2 - s.gravity * k, bodyMid.dy + 8), c.secondary, width: 3.5);
    final limitX = bodyW / 2 + s.traction * k;
    canvas.drawLine(Offset(limitX, bodyMid.dy - 22), Offset(limitX, bodyMid.dy + 4), strokePaint(c.good, 2.5));
    drawArrow(canvas, Offset(0, body.top), Offset(0, body.top - s.normal * k * 0.6), c.good, width: 2);
    canvas.restore();

    // Legend.
    final legend = [
      (tl('→ wheel force τ/r'), c.accent),
      (tl('|  grip limit μN'), c.good),
      (tl('← gravity along the slope'), c.secondary),
      (tl('↑ normal force N'), c.good),
    ];
    for (var i = 0; i < legend.length; i++) {
      drawText(canvas, legend[i].$1, Offset(size.width - 10, 10 + i * 16.0), color: legend[i].$2, size: 11,
          weight: FontWeight.w700, anchor: Alignment.topRight, background: c.background);
    }
    final msg = s.slipping
        ? tl('SLIPPING: the motor pushes harder than the tyres can grip')
        : (s.accel < 0 ? tl('ROLLING BACK: not enough wheel force for this slope') : tl('CLIMBING: a = {0} m/s²', [fmt(s.accel, 2)]));
    drawText(canvas, msg, const Offset(10, 8), color: s.slipping || s.accel < 0 ? c.danger : c.good, size: 13, weight: FontWeight.w800);
    drawText(canvas, 'θ = ${fmt(s.slopeDeg, 0)}°', Offset(size.width - 12, size.height - 10), color: c.secondary, size: 12,
        weight: FontWeight.w800, anchor: Alignment.bottomRight);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ───────────────────── DC motor torque–speed curve ─────────────────────

class MotorCurveLab extends StatefulWidget {
  const MotorCurveLab({super.key});

  @override
  State<MotorCurveLab> createState() => _MotorCurveLabState();
}

class MotorPoint {
  MotorPoint(this.stall, this.freeRpm, this.ratio, this.load, {this.efficiency = 0.9}) {
    outStall = stall * ratio * efficiency;
    outFree = freeRpm / ratio;
    stalled = load >= outStall;
    speed = stalled ? 0 : outFree * (1 - load / outStall);
    power = load * speed * 2 * math.pi / 60;
    maxPower = outStall / 2 * outFree / 2 * 2 * math.pi / 60;
  }
  final double stall, freeRpm, ratio, load, efficiency;
  late final double outStall, outFree, speed, power, maxPower;
  late final bool stalled;
}

class _MotorCurveLabState extends State<MotorCurveLab> {
  double stall = 0.3, freeRpm = 5000, ratio = 30, load = 2;

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final p = MotorPoint(stall, freeRpm, ratio, load);
    final pct = load / p.outStall * 100;
    return LabLayout(
      // The motor at its operating point: higher speed = higher pitch. A stalled motor doesn't turn
      // but still draws its maximum current, so it buzzes low and loud (and gets hot!).
      sounds: [
        SoundSpec(SoundKind.motor, (_) => p.stalled
            ? const SoundFrame(48, 0.9)
            : motorHum(p.speed * ratio, freeRpm, low: 70, high: 520)),
      ],
      canvas: CanvasBox(painter: _MotorPainter(p, c)),
      readouts: [
        Readout(tl('Output stall torque'), fmt(p.outStall, 2), unit: 'N·m', color: c.accent),
        Readout(tl('Output free speed'), fmt(p.outFree, 0), unit: 'rpm', color: c.primary),
        Readout(tl('Speed under this load'), p.stalled ? tl('STALLED') : fmt(p.speed, 0), unit: p.stalled ? '' : 'rpm',
            color: p.stalled ? c.danger : c.primary),
        Readout(tl('Output power'), fmt(p.power, 1), unit: 'W', color: c.secondary),
        Readout(tl('Load as % of stall'), fmt(pct, 0), unit: '%', color: pct > 30 ? c.danger : c.good),
      ],
      controls: [
        ParamSlider(symbol: 'τ_s', label: tl('Motor stall torque (datasheet)'), value: stall, min: 0.05, max: 2, unit: 'N·m', decimals: 2,
            color: c.accent, onChanged: (x) => setState(() => stall = x)),
        ParamSlider(symbol: 'ω_f', label: tl('Motor free speed (datasheet)'), value: freeRpm, min: 500, max: 12000, unit: 'rpm', decimals: 0,
            onChanged: (x) => setState(() => freeRpm = x)),
        ParamSlider(symbol: 'G', label: tl('Gearbox ratio'), value: ratio, min: 1, max: 100, unit: ': 1', decimals: 0,
            color: c.secondary, onChanged: (x) => setState(() => ratio = x)),
        ParamSlider(symbol: 'τ_L', label: tl('Load torque at the output'), value: load, min: 0, max: 30, unit: 'N·m', decimals: 1,
            color: c.danger, onChanged: (x) => setState(() => load = x)),
      ],
    );
  }
}

class _MotorPainter extends CustomPainter {
  _MotorPainter(this.p, this.c);
  final MotorPoint p;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final xMax = math.max(p.outStall, p.load) * 1.15;
    final g = Graph(Rect.fromLTWH(54, 30, size.width - 70, size.height - 60), xMin: 0, xMax: xMax, yMin: 0, yMax: p.outFree * 1.15);
    g.drawFrame(canvas, c, xLabel: tl('output torque (N·m)'), yLabel: tl('speed (rpm)'));
    // Recommended continuous zone (< ~30% of stall).
    canvas.drawRect(Rect.fromLTRB(g.rect.left, g.rect.top, g.map(p.outStall * 0.3, 0).dx, g.rect.bottom),
        fillPaint(c.good.withValues(alpha: 0.08)));
    drawText(canvas, tl('safe for continuous use'), Offset(g.rect.left + 6, g.rect.bottom - 6), color: c.good, size: 10,
        anchor: Alignment.bottomLeft);
    g.plot(canvas, [Offset(0, p.outFree), Offset(p.outStall, 0)], strokePaint(c.primary, 2.8));
    // Power curve, scaled so its peak sits at 80% of the plot height.
    final scale = p.outFree * 0.8 / math.max(p.maxPower, 1e-9);
    g.plot(canvas, [
      for (var k = 0; k <= 100; k++)
        Offset(p.outStall * k / 100, (p.outStall * k / 100) * p.outFree * (1 - k / 100) * 2 * math.pi / 60 * scale),
    ], strokePaint(c.secondary, 2), dashed: true);
    final peak = g.map(p.outStall / 2, p.maxPower * scale);
    canvas.drawCircle(peak, 4, fillPaint(c.secondary));
    drawText(canvas, tl('max power {0} W (at ½ stall)', [fmt(p.maxPower, 1)]), peak + const Offset(6, -4), color: c.secondary, size: 11,
        weight: FontWeight.w700, anchor: Alignment.bottomLeft, background: c.background);
    // Load line and operating point.
    final lx = g.map(p.load, 0).dx;
    canvas.drawLine(Offset(lx, g.rect.top), Offset(lx, g.rect.bottom), strokePaint(c.danger, 1.6));
    drawText(canvas, tl('load'), Offset(lx + 4, g.rect.top + 4), color: c.danger, size: 11, weight: FontWeight.w700);
    final op = g.map(math.min(p.load, p.outStall), p.speed);
    canvas.drawCircle(op, 7, fillPaint(p.stalled ? c.danger : c.accent));
    drawText(canvas, p.stalled ? tl('STALL: motor cannot turn this load') : tl('runs at {0} rpm', [fmt(p.speed, 0)]),
        op + const Offset(10, -6), color: p.stalled ? c.danger : c.accent, size: 12, weight: FontWeight.w800,
        anchor: Alignment.bottomLeft, background: c.background);
    drawText(canvas, tl('— speed vs torque    - - power'), Offset(g.rect.right - 4, g.rect.top + 4), color: c.textDim, size: 11,
        anchor: Alignment.topRight);
  }

  @override
  bool shouldRepaint(covariant _MotorPainter old) => true;
}

// ───────────────────────── Joint torque sizing ─────────────────────────

class JointTorqueLab extends StatefulWidget {
  const JointTorqueLab({super.key});

  @override
  State<JointTorqueLab> createState() => _JointTorqueLabState();
}

class JointTorque {
  JointTorque(this.l, this.mLink, this.mLoad, this.alpha);
  final double l, mLink, mLoad, alpha;
  double get inertia => mLink * l * l / 3 + mLoad * l * l;
  double gravity(double thDeg) => (mLink * l / 2 + mLoad * l) * 9.81 * math.cos(deg2rad(thDeg));
  double total(double thDeg) => inertia * alpha + gravity(thDeg);
}

class _JointTorqueLabState extends State<JointTorqueLab> {
  double theta = 20, l = 0.4, mLink = 0.5, mLoad = 0.8, alpha = 4;

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final j = JointTorque(l, mLink, mLoad, alpha);
    final worst = j.total(0);
    return LabLayout(
      canvas: CanvasBox(painter: _JointPainter(j, theta, c)),
      readouts: [
        Readout(tl('Gravity torque now'), fmt(j.gravity(theta), 2), unit: 'N·m', color: c.secondary),
        Readout(tl('Acceleration torque I·α'), fmt(j.inertia * alpha, 2), unit: 'N·m', color: c.primary),
        Readout(tl('Total now'), fmt(j.total(theta), 2), unit: 'N·m', color: c.accent),
        Readout(tl('Worst case (arm horizontal)'), fmt(worst, 2), unit: 'N·m', color: c.danger),
        Readout(tl('Servo to buy (×2 safety)'), fmt(worst * 2 / 0.0981, 0), unit: 'kg·cm', color: c.good),
      ],
      controls: [
        ParamSlider(symbol: 'θ', label: tl('Arm angle (0° = horizontal)'), value: theta, min: -90, max: 90, unit: '°', decimals: 0,
            color: c.accent, onChanged: (x) => setState(() => theta = x)),
        ParamSlider(symbol: 'L', label: tl('Arm length'), value: l, min: 0.1, max: 1, unit: 'm', decimals: 2,
            onChanged: (x) => setState(() => l = x)),
        ParamSlider(symbol: 'm_arm', label: tl('Arm mass'), value: mLink, min: 0.05, max: 3, unit: 'kg', decimals: 2,
            onChanged: (x) => setState(() => mLink = x)),
        ParamSlider(symbol: 'm_load', label: tl('Payload at the tip'), value: mLoad, min: 0, max: 5, unit: 'kg', decimals: 2,
            color: c.secondary, onChanged: (x) => setState(() => mLoad = x)),
        ParamSlider(symbol: 'α', label: tl('Desired angular acceleration'), value: alpha, min: 0, max: 20, unit: 'rad/s²', decimals: 1,
            color: c.primary, onChanged: (x) => setState(() => alpha = x)),
      ],
    );
  }
}

class _JointPainter extends CustomPainter {
  _JointPainter(this.j, this.theta, this.c);
  final JointTorque j;
  final double theta;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final pivot = Offset(size.width * 0.1, size.height * 0.52);
    // Fixed scale up to 0.5 m (so length changes are visible), then zoom out to fit.
    final pxPerM = math.min(size.width * 0.4, size.height * 0.42) / math.max(j.l, 0.5);
    final th = deg2rad(theta);
    final dir = Offset(math.cos(th), -math.sin(th));
    final tip = pivot + dir * (j.l * pxPerM);
    final com = pivot + dir * (j.l * pxPerM / 2);

    // Lever arm for gravity: horizontal distance.
    drawDashedLine(canvas, pivot, Offset(tip.dx, pivot.dy), strokePaint(c.textDim, 1.2));
    drawDashedLine(canvas, tip, Offset(tip.dx, pivot.dy), strokePaint(c.textDim, 1.2));
    drawText(canvas, tl('lever arm = L·cos θ'), Offset((pivot.dx + tip.dx) / 2, pivot.dy + 6), color: c.textDim, size: 10,
        anchor: Alignment.topCenter);
    canvas.drawLine(pivot, tip, strokePaint(c.primary, 12));
    canvas.drawCircle(pivot, 14, fillPaint(c.gridStrong));
    canvas.drawCircle(pivot, 6, fillPaint(c.text));
    final boxS = 10 + 10 * math.sqrt(j.mLoad);
    if (j.mLoad > 0) {
      canvas.drawRect(Rect.fromCenter(center: tip, width: boxS, height: boxS), fillPaint(c.secondary));
    }
    final k = size.height * 0.05;
    drawArrow(canvas, com, com + Offset(0, j.mLink * 9.81 * k / 3 + 12), c.textDim, width: 2);
    if (j.mLoad > 0) drawArrow(canvas, tip + Offset(0, boxS / 2), tip + Offset(0, boxS / 2 + j.mLoad * 9.81 * k / 3 + 12), c.secondary, width: 2.5);
    drawText(canvas, tl('joint motor'), pivot + const Offset(0, -20), color: c.textDim, size: 10, anchor: Alignment.bottomCenter);
    drawText(canvas, tl('Torque needed: {0} N·m', [fmt(j.total(theta), 2)]), const Offset(10, 8), color: c.accent, size: 13,
        weight: FontWeight.w800);

    // Torque vs angle.
    final maxT = math.max(j.total(0), 0.1) * 1.15;
    final g = Graph(Rect.fromLTWH(size.width * 0.58, 34, size.width * 0.39, size.height - 70), xMin: -90, xMax: 90, yMin: 0, yMax: maxT);
    g.drawFrame(canvas, c, xLabel: 'θ (°)', yLabel: tl('torque (N·m)'));
    g.plot(canvas, [for (var a = -90.0; a <= 90; a += 2) Offset(a, j.gravity(a))], strokePaint(c.secondary, 2), dashed: true);
    g.plot(canvas, [for (var a = -90.0; a <= 90; a += 2) Offset(a, j.total(a))], strokePaint(c.accent, 2.6));
    canvas.drawCircle(g.map(theta, j.total(theta)), 6, fillPaint(c.accent));
    // Legend at the bottom-centre, below the curves' peak and clear of the axis title.
    drawText(canvas, tl('— total'), Offset(g.rect.center.dx, g.rect.bottom - 30), color: c.accent, size: 10,
        anchor: Alignment.bottomCenter);
    drawText(canvas, tl('- - gravity only'), Offset(g.rect.center.dx, g.rect.bottom - 16), color: c.secondary, size: 10,
        anchor: Alignment.bottomCenter);
  }

  @override
  bool shouldRepaint(covariant _JointPainter old) => true;
}
