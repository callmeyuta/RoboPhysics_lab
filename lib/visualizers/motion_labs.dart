import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/sound.dart';
import '../widgets/controls.dart';
import 'arm_labs.dart';
import 'common.dart';
import '../l10n/tr.dart';

// ─────────────────────────── Shared: motion profiles ───────────────────────────

enum MotionProfile { linear, smooth }

/// Fraction of the move completed at normalised time τ = t/T (0 → 1).
/// Linear: constant speed (jerky start and stop). Smooth (cubic): s = 3τ² − 2τ³, zero speed at both ends.
double profilePosition(MotionProfile p, double tau) {
  final t = tau.clamp(0.0, 1.0);
  return p == MotionProfile.linear ? t : 3 * t * t - 2 * t * t * t;
}

// ─────────────────────────── Arm: point A → point B ───────────────────────────

enum ArmPath { joint, straight }

const armMoveL1 = 2.0, armMoveL2 = 1.5;
const _armMoveWorld = Rect.fromLTRB(-3.8, -3.8, 3.8, 3.8);

/// A planned move of a 2-link arm from tip position [a] to [b] in [duration] seconds.
class ArmMove {
  ArmMove({
    required this.a,
    required this.b,
    required this.path,
    required this.profile,
    required this.duration,
    this.elbowUp = true,
  }) {
    qa = solveIk(a, armMoveL1, armMoveL2, elbowUp: elbowUp);
    qb = solveIk(b, armMoveL1, armMoveL2, elbowUp: elbowUp);
    const n = 160;
    var len = 0.0, peak = 0.0, peakJoint = 0.0;
    Offset? last;
    (double, double)? lastQ;
    for (var i = 0; i <= n; i++) {
      final t = duration * i / n;
      final q = anglesAt(t);
      if (q == null) {
        leavesReach = true;
        continue;
      }
      final p = tipOf(q);
      samples.add((t, q.$1, q.$2, p));
      if (last != null) {
        final d = (p - last).distance;
        len += d;
        peak = math.max(peak, d / (duration / n));
      }
      if (lastQ != null) {
        final w = math.max((q.$1 - lastQ.$1).abs(), (q.$2 - lastQ.$2).abs()) / (duration / n);
        peakJoint = math.max(peakJoint, w);
      }
      last = p;
      lastQ = q;
    }
    pathLength = len;
    peakTipSpeed = peak;
    peakJointSpeed = peakJoint;
  }

  final Offset a, b;
  final ArmPath path;
  final MotionProfile profile;
  final double duration;
  final bool elbowUp;

  late final (double, double)? qa, qb;
  bool leavesReach = false;
  final samples = <(double t, double q1, double q2, Offset tip)>[];
  late final double pathLength, peakTipSpeed, peakJointSpeed;

  bool get valid => qa != null && qb != null;

  static Offset tipOf((double, double) q) => Offset(
        armMoveL1 * math.cos(q.$1) + armMoveL2 * math.cos(q.$1 + q.$2),
        armMoveL1 * math.sin(q.$1) + armMoveL2 * math.sin(q.$1 + q.$2),
      );

  /// Joint angles (radians) at time [t] of the move, or null where the arm can't follow the path.
  (double, double)? anglesAt(double t) {
    if (!valid) return null;
    final s = profilePosition(profile, t / duration);
    if (path == ArmPath.joint) {
      // Joint space: every joint turns from its start angle to its end angle at the same time.
      return (qa!.$1 + s * (qb!.$1 - qa!.$1), qa!.$2 + s * (qb!.$2 - qa!.$2));
    }
    // Cartesian: the tip slides along the straight line; inverse kinematics finds the joints each instant.
    return solveIk(Offset.lerp(a, b, s)!, armMoveL1, armMoveL2, elbowUp: elbowUp);
  }
}

class ArmTrajectoryLab extends StatefulWidget {
  const ArmTrajectoryLab({super.key});

  @override
  State<ArmTrajectoryLab> createState() => _ArmTrajectoryLabState();
}

class _ArmTrajectoryLabState extends State<ArmTrajectoryLab> with SingleTickerProviderStateMixin {
  Offset a = const Offset(2.8, 0.6), b = const Offset(-1.2, 2.6);
  ArmPath path = ArmPath.joint;
  MotionProfile profile = MotionProfile.smooth;
  double duration = 2.5;
  bool tapSetsB = true;
  late final SimClock clock = SimClock(this);
  final _r1 = RateMeter(), _r2 = RateMeter();

  static const hold = 0.6;

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  void _update(VoidCallback f) => setState(() {
        f();
        clock.reset();
      });

  /// Where in the A → B → A cycle we are: (time into the forward move, going forward?).
  (double, bool) _phase() {
    final cycle = 2 * (duration + hold);
    final t = clock.time % cycle;
    if (t < hold) return (0, true);
    if (t < hold + duration) return (t - hold, true);
    if (t < 2 * hold + duration) return (duration, false);
    return (duration - (t - 2 * hold - duration), false);
  }

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final move = ArmMove(a: a, b: b, path: path, profile: profile, duration: duration);
    (double, double)? current() => move.anglesAt(_phase().$1);

    return LabLayout(
      // Each joint motor hums with its own speed. With the smooth profile you hear it ramp up and
      // down; with constant speed it starts and stops abruptly.
      sounds: [
        SoundSpec(SoundKind.motor, (dt) {
          final q = current();
          return clock.running && q != null ? motorHum(_r1.update(rad2deg(q.$1), dt), 150, low: 60, high: 260) : SoundFrame.silent;
        }),
        SoundSpec(SoundKind.motor, (dt) {
          final q = current();
          return clock.running && q != null ? motorHum(_r2.update(rad2deg(q.$2), dt), 150, low: 90, high: 380) : SoundFrame.silent;
        }),
      ],
      canvas: Semantics(
        image: true,
        label: tl('A two-link robot arm moving its gripper from point A to point B and back. The right-hand graphs show the joint angles and the gripper speed during the move.'),
        child: ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: ColoredBox(
                color: c.background,
                child: LayoutBuilder(builder: (context, box) {
                  final size = Size(box.maxWidth, box.maxHeight);
                  final armSize = Size(size.width * 0.55, size.height);
                  void tap(Offset px) {
                    if (px.dx > armSize.width) return;
                    final w = WorldView.fit(armSize, _armMoveWorld, padding: 8).toWorld(px);
                    _update(() => tapSetsB ? b = w : a = w);
                  }

                  return GestureDetector(
                    onTapDown: (e) => tap(e.localPosition),
                    child: CustomPaint(painter: _ArmMovePainter(move, clock, _phase, c), child: const SizedBox.expand()),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
      toolbar: Row(children: [PlaybackBar(clock: clock)]),
      readouts: [
        if (!move.valid)
          Readout(tl('Problem'), tl('A or B is out of reach'), color: c.danger)
        else if (move.leavesReach)
          Readout(tl('Problem'), tl('straight line leaves the reach'), color: c.danger)
        else ...[
          Readout(tl('Gripper path length'), fmt(move.pathLength, 2), unit: 'm', color: c.accent),
          Readout(tl('Straight-line distance'), fmt((b - a).distance, 2), unit: 'm'),
          Readout(tl('Peak gripper speed'), fmt(move.peakTipSpeed, 2), unit: 'm/s', color: c.primary),
          Readout(tl('Peak joint speed'), fmt(rad2deg(move.peakJointSpeed), 0), unit: '°/s', color: c.secondary),
        ],
      ],
      controls: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Icon(Icons.touch_app_outlined, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(child: Text(tl('Tap the arm view to place a point, or use the sliders.'))),
          ]),
        ),
        ChoiceRow<bool>(
          label: tl('A tap places'),
          value: tapSetsB,
          options: {false: tl('Start A'), true: tl('Goal B')},
          onChanged: (v) => setState(() => tapSetsB = v),
        ),
        ChoiceRow<ArmPath>(
          label: tl('How the arm moves'),
          value: path,
          options: {ArmPath.joint: tl('Joint space'), ArmPath.straight: tl('Straight line')},
          onChanged: (v) => _update(() => path = v),
        ),
        ChoiceRow<MotionProfile>(
          label: tl('Speed profile'),
          value: profile,
          options: {MotionProfile.linear: tl('Constant speed'), MotionProfile.smooth: tl('Smooth start & stop')},
          onChanged: (v) => _update(() => profile = v),
        ),
        ParamSlider(symbol: 'T', label: tl('Move duration'), value: duration, min: 0.5, max: 5, unit: 's', decimals: 1,
            onChanged: (v) => _update(() => duration = v)),
        ParamSlider(symbol: 'x_B', label: tl('Goal B, x'), value: b.dx, min: -3.5, max: 3.5, unit: 'm', decimals: 2,
            color: c.good, onChanged: (v) => _update(() => b = Offset(v, b.dy))),
        ParamSlider(symbol: 'y_B', label: tl('Goal B, y'), value: b.dy, min: -3.5, max: 3.5, unit: 'm', decimals: 2,
            color: c.good, onChanged: (v) => _update(() => b = Offset(b.dx, v))),
        ParamSlider(symbol: 'x_A', label: tl('Start A, x'), value: a.dx, min: -3.5, max: 3.5, unit: 'm', decimals: 2,
            color: c.accent, onChanged: (v) => _update(() => a = Offset(v, a.dy))),
        ParamSlider(symbol: 'y_A', label: tl('Start A, y'), value: a.dy, min: -3.5, max: 3.5, unit: 'm', decimals: 2,
            color: c.accent, onChanged: (v) => _update(() => a = Offset(a.dx, v))),
      ],
    );
  }
}

class _ArmMovePainter extends CustomPainter {
  _ArmMovePainter(this.move, this.clock, this.phase, this.c) : super(repaint: clock);
  final ArmMove move;
  final SimClock clock;
  final (double, bool) Function() phase;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final armSize = Size(size.width * 0.55, size.height);
    final vp = WorldView.fit(armSize, _armMoveWorld, padding: 8);
    drawWorldGrid(canvas, armSize, vp, c);

    // Reachable ring.
    final base = vp.toPx(0, 0);
    canvas.drawCircle(base, (armMoveL1 + armMoveL2) * vp.scale, strokePaint(c.good.withValues(alpha: 0.35), 1));
    canvas.drawCircle(base, (armMoveL1 - armMoveL2) * vp.scale, strokePaint(c.good.withValues(alpha: 0.35), 1));

    // Straight line A–B for reference, and the path the gripper really takes.
    drawDashedLine(canvas, vp.p(move.a), vp.p(move.b), strokePaint(c.textDim, 1.2));
    if (move.samples.length > 1) {
      final p = Path()..moveTo(vp.p(move.samples.first.$4).dx, vp.p(move.samples.first.$4).dy);
      for (final s in move.samples.skip(1)) {
        final q = vp.p(s.$4);
        p.lineTo(q.dx, q.dy);
      }
      canvas.drawPath(p, strokePaint(c.accent, 2.4));
      // Tick marks at equal time steps: bunched up = slow, spread out = fast.
      for (var i = 0; i < move.samples.length; i += 10) {
        canvas.drawCircle(vp.p(move.samples[i].$4), 2.6, fillPaint(c.accent));
      }
    }

    // Ghost arms at A and B.
    if (move.qa != null) drawTwoLinkArm(canvas, vp, c, armMoveL1, armMoveL2, move.qa!.$1, move.qa!.$2, alpha: 0.18, labels: false);
    if (move.qb != null) drawTwoLinkArm(canvas, vp, c, armMoveL1, armMoveL2, move.qb!.$1, move.qb!.$2, alpha: 0.18, labels: false);

    final (t, forward) = phase();
    final q = move.anglesAt(t);
    if (q != null) drawTwoLinkArm(canvas, vp, c, armMoveL1, armMoveL2, q.$1, q.$2, labels: false);

    for (final (pt, label, col) in [(move.a, 'A', c.accent), (move.b, 'B', c.good)]) {
      final px = vp.p(pt);
      canvas.drawCircle(px, 9, strokePaint(col, 2.5));
      drawText(canvas, label, px + const Offset(12, -12), color: col, size: 14, weight: FontWeight.w900, anchor: Alignment.center);
    }
    if (!move.valid || move.leavesReach) {
      drawText(canvas, !move.valid ? tl('A or B is out of reach') : tl('The straight line leaves the reachable area!'),
          Offset(armSize.width / 2, 14), color: c.danger, size: 12, weight: FontWeight.w800, anchor: Alignment.topCenter);
    }
    drawText(canvas, forward ? tl('moving A → B') : tl('moving B → A'), Offset(10, size.height - 10),
        color: c.textDim, size: 11, anchor: Alignment.bottomLeft);

    // ---- Graphs: joint angles and gripper speed during the A → B move ----
    if (move.samples.length < 2) return;
    final gx = armSize.width + 46, gw = size.width - gx - 10;
    final half = (size.height - 40) / 2;
    final qs = [for (final s in move.samples) ...[rad2deg(s.$2), rad2deg(s.$3)]];
    final angles = Graph(Rect.fromLTWH(gx, 18, gw, half - 22), xMin: 0, xMax: move.duration,
        yMin: qs.reduce(math.min) - 10, yMax: qs.reduce(math.max) + 10);
    angles.drawFrame(canvas, c, yLabel: tl('joint angle (°)'));
    angles.plot(canvas, [for (final s in move.samples) Offset(s.$1, rad2deg(s.$2))], strokePaint(c.primary, 2.2));
    angles.plot(canvas, [for (final s in move.samples) Offset(s.$1, rad2deg(s.$3))], strokePaint(c.secondary, 2.2));
    drawText(canvas, 'θ₁', angles.rect.topRight + const Offset(-44, 6), color: c.primary, size: 12, weight: FontWeight.w800);
    drawText(canvas, 'θ₂', angles.rect.topRight + const Offset(-22, 6), color: c.secondary, size: 12, weight: FontWeight.w800);

    final speeds = <Offset>[];
    for (var i = 1; i < move.samples.length; i++) {
      final d = (move.samples[i].$4 - move.samples[i - 1].$4).distance;
      speeds.add(Offset(move.samples[i].$1, d / (move.samples[i].$1 - move.samples[i - 1].$1)));
    }
    final vMax = math.max(0.1, speeds.map((e) => e.dy).reduce(math.max)) * 1.15;
    final sp = Graph(Rect.fromLTWH(gx, 18 + half + 14, gw, half - 22), xMin: 0, xMax: move.duration, yMin: 0, yMax: vMax);
    sp.drawFrame(canvas, c, xLabel: 't (s)', yLabel: tl('gripper speed (m/s)'));
    sp.plot(canvas, speeds, strokePaint(c.accent, 2.2));

    // Time marker on both graphs.
    for (final g in [angles, sp]) {
      final x = g.map(t, 0).dx;
      canvas.drawLine(Offset(x, g.rect.top), Offset(x, g.rect.bottom), strokePaint(c.text.withValues(alpha: 0.5), 1));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ─────────────────────────── Mobile robot: go to goal ───────────────────────────

enum DriveStrategy { turnThenDrive, smooth }

const driveArena = Rect.fromLTRB(0, 0, 4, 3);
const driveWheelBase = 0.3, driveVMax = 0.5, driveWMax = 2.5;

/// One instant of a drive: pose and wheel speeds.
class DriveSample {
  const DriveSample(this.t, this.x, this.y, this.heading, this.vl, this.vr);
  final double t, x, y, heading, vl, vr;
  Offset get pos => Offset(x, y);
}

class DriveRun {
  DriveRun(this.samples, this.reached);
  final List<DriveSample> samples;
  final bool reached;
  double get time => samples.last.t;
  double get pathLength {
    var d = 0.0;
    for (var i = 1; i < samples.length; i++) {
      d += (samples[i].pos - samples[i - 1].pos).distance;
    }
    return d;
  }
}

double _wrap(double a) => math.atan2(math.sin(a), math.cos(a));

/// Simulates a differential-drive robot driving from [start] (heading in degrees) to [goal].
DriveRun simulateDrive({
  required Offset start,
  required double headingDeg,
  required Offset goal,
  required DriveStrategy strategy,
  double kRho = 1.2,
  double kAlpha = 4,
}) {
  const dt = 0.01, tMax = 30.0;
  var x = start.dx, y = start.dy, th = deg2rad(headingDeg);
  final out = <DriveSample>[];
  var reached = false;
  for (var i = 0; i <= tMax / dt; i++) {
    final dx = goal.dx - x, dy = goal.dy - y;
    final rho = math.sqrt(dx * dx + dy * dy); // distance to goal
    final alpha = _wrap(math.atan2(dy, dx) - th); // how far the goal is off our nose
    double v, w;
    if (rho < 0.02) {
      v = 0;
      w = 0;
      reached = true;
    } else if (strategy == DriveStrategy.turnThenDrive && alpha.abs() > deg2rad(3)) {
      v = 0; // turn on the spot first
      w = (kAlpha * alpha).clamp(-driveWMax, driveWMax);
    } else {
      // Drive towards the goal, slowing down as we arrive; steer while driving.
      v = math.min(driveVMax, kRho * rho) * math.max(0, math.cos(alpha));
      w = (kAlpha * alpha).clamp(-driveWMax, driveWMax);
    }
    // Wheel speeds (what the motors actually do), then limit them like real motors.
    var vr = v + w * driveWheelBase / 2, vl = v - w * driveWheelBase / 2;
    final scale = math.max(1.0, math.max(vr.abs(), vl.abs()) / driveVMax);
    vr /= scale;
    vl /= scale;
    if (i % 4 == 0) out.add(DriveSample(i * dt, x, y, th, vl, vr));
    if (reached) break;
    final vv = (vr + vl) / 2, ww = (vr - vl) / driveWheelBase;
    x += vv * math.cos(th) * dt;
    y += vv * math.sin(th) * dt;
    th += ww * dt;
  }
  return DriveRun(out, reached);
}

class GoToGoalLab extends StatefulWidget {
  const GoToGoalLab({super.key});

  @override
  State<GoToGoalLab> createState() => _GoToGoalLabState();
}

class _GoToGoalLabState extends State<GoToGoalLab> with SingleTickerProviderStateMixin {
  Offset start = const Offset(0.6, 0.6), goal = const Offset(3.2, 2.3);
  double heading = 100;
  DriveStrategy strategy = DriveStrategy.smooth;
  double kAlpha = 4;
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

  DriveSample _now(DriveRun run) {
    final t = clock.time % (run.time + 1.2);
    final i = (t / 0.04).floor().clamp(0, run.samples.length - 1);
    return run.samples[i];
  }

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final run = simulateDrive(start: start, headingDeg: heading, goal: goal, strategy: strategy, kAlpha: kAlpha);
    final maxWheel = run.samples.map((s) => math.max(s.vl.abs(), s.vr.abs())).reduce(math.max);
    return LabLayout(
      // Left and right wheel motors: hear them run at different speeds while turning, and stop at the goal.
      sounds: [
        SoundSpec(SoundKind.motor, (_) => clock.running ? motorHum(_now(run).vl, driveVMax, low: 70, high: 330) : SoundFrame.silent),
        SoundSpec(SoundKind.motor, (_) => clock.running ? motorHum(_now(run).vr, driveVMax, low: 74, high: 345) : SoundFrame.silent),
      ],
      canvas: Semantics(
        image: true,
        label: tl('Top view of a two-wheeled robot driving from start A to goal B. The graph shows the left and right wheel speeds during the drive.'),
        child: ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: ColoredBox(
                color: c.background,
                child: LayoutBuilder(builder: (context, box) {
                  final size = Size(box.maxWidth, box.maxHeight);
                  final arenaSize = Size(size.width, size.height * 0.66);
                  return GestureDetector(
                    onTapDown: (e) {
                      if (e.localPosition.dy > arenaSize.height) return;
                      final w = WorldView.fit(arenaSize, driveArena, padding: 10).toWorld(e.localPosition);
                      _update(() => goal = Offset(w.dx.clamp(0.1, 3.9), w.dy.clamp(0.1, 2.9)));
                    },
                    child: CustomPaint(painter: _DrivePainter(run, start, goal, clock, _now, c), child: const SizedBox.expand()),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
      toolbar: Row(children: [PlaybackBar(clock: clock)]),
      readouts: [
        Readout(tl('Time to goal'), run.reached ? fmt(run.time, 1) : tl('not reached'), unit: run.reached ? 's' : '',
            color: run.reached ? c.good : c.danger),
        Readout(tl('Distance driven'), fmt(run.pathLength, 2), unit: 'm', color: c.accent),
        Readout(tl('Straight-line distance'), fmt((goal - start).distance, 2), unit: 'm'),
        Readout(tl('Fastest wheel'), fmt(maxWheel, 2), unit: 'm/s', color: c.primary),
      ],
      controls: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Icon(Icons.touch_app_outlined, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(child: Text(tl('Tap the arena to move the goal B, or use the sliders.'))),
          ]),
        ),
        ChoiceRow<DriveStrategy>(
          label: tl('Strategy'),
          value: strategy,
          options: {DriveStrategy.turnThenDrive: tl('Turn, then drive'), DriveStrategy.smooth: tl('Steer while driving')},
          onChanged: (v) => _update(() => strategy = v),
        ),
        ParamSlider(symbol: 'θ_A', label: tl('Starting heading'), value: heading, min: -180, max: 180, unit: '°', decimals: 0,
            color: c.accent, onChanged: (v) => _update(() => heading = v)),
        ParamSlider(symbol: 'k_α', label: tl('Steering gain (how hard it turns towards the goal)'), value: kAlpha, min: 0.5, max: 8,
            decimals: 1, onChanged: (v) => _update(() => kAlpha = v)),
        ParamSlider(symbol: 'x_B', label: tl('Goal B, x'), value: goal.dx, min: 0.1, max: 3.9, unit: 'm', decimals: 2,
            color: c.good, onChanged: (v) => _update(() => goal = Offset(v, goal.dy))),
        ParamSlider(symbol: 'y_B', label: tl('Goal B, y'), value: goal.dy, min: 0.1, max: 2.9, unit: 'm', decimals: 2,
            color: c.good, onChanged: (v) => _update(() => goal = Offset(goal.dx, v))),
      ],
    );
  }
}

class _DrivePainter extends CustomPainter {
  _DrivePainter(this.run, this.start, this.goal, this.clock, this.now, this.c) : super(repaint: clock);
  final DriveRun run;
  final Offset start, goal;
  final SimClock clock;
  final DriveSample Function(DriveRun) now;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final arenaSize = Size(size.width, size.height * 0.66);
    final vp = WorldView.fit(arenaSize, driveArena, padding: 10);
    drawWorldGrid(canvas, arenaSize, vp, c);
    canvas.drawRect(Rect.fromPoints(vp.toPx(0, 0), vp.toPx(4, 3)), strokePaint(c.axis, 1.5));

    final cur = now(run);
    // Planned path (faint) and the part already driven (bold).
    Path pathTo(double tEnd) {
      final p = Path();
      for (final (i, s) in run.samples.indexed) {
        if (s.t > tEnd) break;
        final q = vp.p(s.pos);
        i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
      }
      return p;
    }

    drawDashedPath(canvas, pathTo(double.infinity), strokePaint(c.accent.withValues(alpha: 0.5), 1.5));
    canvas.drawPath(pathTo(cur.t), strokePaint(c.accent, 2.6));

    // Start A and goal B.
    final a = vp.p(start), b = vp.p(goal);
    canvas.drawCircle(a, 8, strokePaint(c.textDim, 2));
    drawText(canvas, 'A', a + const Offset(0, 12), color: c.textDim, size: 13, weight: FontWeight.w900, anchor: Alignment.topCenter);
    canvas.drawLine(b, b + const Offset(0, -26), strokePaint(c.good, 2));
    canvas.drawPath(Path()..moveTo(b.dx, b.dy - 26)..lineTo(b.dx + 16, b.dy - 20)..lineTo(b.dx, b.dy - 14)..close(), fillPaint(c.good));
    drawText(canvas, 'B', b + const Offset(0, 6), color: c.good, size: 13, weight: FontWeight.w900, anchor: Alignment.topCenter);

    // The robot (seen from above): body, two wheels, nose arrow.
    final center = vp.p(cur.pos);
    final r = 0.17 * vp.scale;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-cur.heading);
    canvas.drawCircle(Offset.zero, r, fillPaint(c.primary.withValues(alpha: 0.35)));
    canvas.drawCircle(Offset.zero, r, strokePaint(c.primary, 2));
    for (final side in [-1.0, 1.0]) {
      // Canvas y points down, so local −y (side −1) is the robot's left wheel.
      final wheelV = side < 0 ? cur.vl : cur.vr;
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, side * r), width: r * 0.9, height: r * 0.28), const Radius.circular(3)),
          fillPaint(wheelV.abs() > 0.01 ? c.text : c.textDim));
    }
    drawArrow(canvas, Offset.zero, Offset(r * 1.4, 0), c.accent, width: 2.5);
    canvas.restore();

    // ---- Wheel speed graph ----
    final g = Graph(Rect.fromLTWH(54, arenaSize.height + 14, size.width - 70, size.height - arenaSize.height - 34),
        xMin: 0, xMax: math.max(run.time, 0.5), yMin: -driveVMax * 1.1, yMax: driveVMax * 1.1);
    g.drawFrame(canvas, c, xLabel: 't (s)', yLabel: tl('wheel speed (m/s)'));
    g.plot(canvas, [for (final s in run.samples) Offset(s.t, s.vl)], strokePaint(c.secondary, 2));
    g.plot(canvas, [for (final s in run.samples) Offset(s.t, s.vr)], strokePaint(c.danger, 2));
    drawText(canvas, 'v_L', g.rect.topRight + const Offset(-56, 2), color: c.secondary, size: 11, weight: FontWeight.w800);
    drawText(canvas, 'v_R', g.rect.topRight + const Offset(-26, 2), color: c.danger, size: 11, weight: FontWeight.w800);
    final x = g.map(cur.t, 0).dx;
    canvas.drawLine(Offset(x, g.rect.top), Offset(x, g.rect.bottom), strokePaint(c.text.withValues(alpha: 0.5), 1));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
