import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:robo_physics_lab/widgets/tex.dart';
import 'package:robo_physics_lab/data/topics.dart';
import 'package:robo_physics_lab/main.dart';
import 'package:robo_physics_lab/screens/topic_screen.dart';
import 'package:robo_physics_lab/visualizers/arm_dynamics_lab.dart';
import 'package:robo_physics_lab/visualizers/arm_labs.dart';
import 'package:robo_physics_lab/visualizers/basics_labs.dart';
import 'package:robo_physics_lab/visualizers/circuit_advanced_labs.dart';
import 'package:robo_physics_lab/visualizers/circuit_basics_labs.dart';
import 'package:robo_physics_lab/widgets/controls.dart';
import 'package:robo_physics_lab/visualizers/dynamics_labs.dart';
import 'package:robo_physics_lab/visualizers/gravity_labs.dart';
import 'package:robo_physics_lab/visualizers/common.dart';
import 'package:robo_physics_lab/visualizers/motion_labs.dart';
import 'package:robo_physics_lab/visualizers/pendulum_lab.dart';
import 'package:robo_physics_lab/visualizers/view3d.dart';

void main() {
  testWidgets('home screen lists every topic and search filters', (tester) async {
    tester.view.physicalSize = const Size(1400, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const RoboPhysicsLabApp());
    expect(find.text('RoboPhysics Lab'), findsOneWidget);
    expect(find.text('Projectile motion (the parabola)'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'wavelength');
    await tester.pump();
    expect(find.text('Waves: wavelength, frequency & speed'), findsOneWidget);
    expect(find.text('PID control'), findsNothing);
  });

  for (final size in const [Size(1400, 1000), Size(390, 844)]) {
    for (final topic in topics) {
      testWidgets('${topic.id} renders at ${size.width.toInt()}px', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(MaterialApp(home: TopicScreen(topic: topic)));
        // Let animated labs run a few frames.
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 120));
        }
        expect(tester.takeException(), isNull);
        expect(find.text(topic.title), findsOneWidget);

        // Drag the first slider to exercise recomputation.
        final slider = find.byType(Slider);
        if (slider.evaluate().isNotEmpty) {
          await tester.ensureVisible(slider.first);
          await tester.pump();
          await tester.drag(slider.first, const Offset(-120, 0));
          await tester.pump(const Duration(milliseconds: 50));
          expect(tester.takeException(), isNull);
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('wide screens: drawing on the left; formulas and sliders on the right; values can be typed', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ohm = topics.firstWhere((t) => t.id == 'ohm');
    await tester.pumpWidget(MaterialApp(home: TopicScreen(topic: ohm)));
    await tester.pump();

    final slider = find.byType(Slider).first;
    final canvas = find.byType(CanvasBox);
    expect(tester.getTopRight(canvas).dx, lessThan(800)); // drawing in the left column
    expect(tester.getTopLeft(canvas).dy, lessThan(120)); // starting at the top
    expect(tester.getTopLeft(slider).dx, greaterThan(tester.getTopRight(canvas).dx)); // sliders on the right
    expect(tester.getTopLeft(find.text('KEY FORMULAS')).dx, greaterThan(tester.getTopRight(canvas).dx));
    expect(tester.getBottomLeft(slider).dy, lessThan(900)); // visible without scrolling

    final field = find.descendant(of: find.byType(ParamSlider).first, matching: find.byType(TextField));
    await tester.enterText(field, '9,5'); // a decimal comma works too
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(tester.widget<Slider>(slider).value, 9.5);

    await tester.enterText(field, '50'); // beyond the slider: kept at its maximum
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(tester.widget<Slider>(slider).value, 12);
    expect(find.descendant(of: field, matching: find.text('12.0')), findsOneWidget);
  });

  testWidgets('switches flip when tapped in the drawing', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final t = topics.firstWhere((t) => t.id == 'switch-logic');
    await tester.pumpWidget(MaterialApp(home: TopicScreen(topic: t)));
    await tester.pump();

    bool chip(int i) => tester.widget<FilterChip>(find.byType(FilterChip).at(i)).selected;
    expect((chip(0), chip(1)), (true, false));
    final canvas = find.byType(CanvasBox);
    final zones = switchZones(tester.getSize(canvas), false);
    await tester.tapAt(tester.getTopLeft(canvas) + zones.$2.center);
    await tester.pump();
    expect((chip(0), chip(1)), (true, true));
    await tester.tapAt(tester.getTopLeft(canvas) + zones.$1.center);
    await tester.pump();
    expect((chip(0), chip(1)), (false, true));
  });

  testWidgets('labs are described to screen readers', (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final handle = tester.ensureSemantics();

    final ohm = topics.firstWhere((t) => t.id == 'ohm');
    await tester.pumpWidget(MaterialApp(home: TopicScreen(topic: ohm)));
    await tester.pump();
    // The drawing has a description, and sliders say what they control.
    expect(find.bySemanticsLabel(RegExp("Interactive drawing for Ohm's law")), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Battery voltage')), findsWidgets);

    // Inverse kinematics can be used without dragging: target sliders exist.
    final ik = topics.firstWhere((t) => t.id == 'inverse-kinematics');
    await tester.pumpWidget(MaterialApp(home: TopicScreen(topic: ik)));
    await tester.pump();
    expect(find.bySemanticsLabel(RegExp('Target x position')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('Two-link robot arm')), findsOneWidget);
    handle.dispose();
  });

  testWidgets('3D views can be switched on and rotated to preset views', (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final (id, chip) in const [('projectile', '3D view'), ('waves', '3D water surface'), ('gravity-well', null)]) {
      final t = topics.firstWhere((t) => t.id == id);
      await tester.pumpWidget(MaterialApp(home: TopicScreen(topic: t)));
      await tester.pump();
      if (chip != null) {
        await tester.ensureVisible(find.text(chip));
        await tester.pump();
        await tester.tap(find.text(chip));
        await tester.pump();
      }
      for (final v in ['Top', 'Side', '3D']) {
        await tester.ensureVisible(find.text(v));
        await tester.pump();
        await tester.tap(find.text(v));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600)); // the turn animates over ~0.45 s
        final box = tester.widget<Semantics>(find
            .descendant(of: find.byType(Orbit3DBox), matching: find.byWidgetPredicate((w) => w is Semantics && w.properties.image == true))
            .first);
        expect(box.properties.label, contains('Current view: $v.'), reason: '$id → $v');
      }
      await tester.drag(find.descendant(of: find.byType(Orbit3DBox), matching: find.byType(GestureDetector)).first,
          const Offset(60, 20));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull, reason: id);
      await tester.pumpWidget(const SizedBox());
    }
  });

  test('every formula and variable symbol is valid LaTeX', () {
    for (final t in topics) {
      for (final f in t.formulas) {
        expect(Math.tex(f).parseError, isNull, reason: '${t.id}: $f');
      }
      for (final v in t.variables) {
        final tex = symbolToTex(v.symbol);
        expect(Math.tex(tex).parseError, isNull, reason: '${t.id}: ${v.symbol} → $tex');
      }
    }
    expect(symbolToTex('τ_stall'), r'\tau_{\text{stall}}');
    expect(symbolToTex('θ₁*'), r'\theta_{1}^{*}');
    expect(symbolToTex('Kp, Kd'), 'K_{p}, K_{d}');
    expect(symbolToTex('q, q̇, q̈'), r'q, \dot{q}, \ddot{q}');
  });

  test('arm A→B moves start at A, end at B, and the straight-line mode stays on the line', () {
    const a = Offset(2.8, 0.6), b = Offset(0.5, 2.9);
    for (final path in ArmPath.values) {
      final m = ArmMove(a: a, b: b, path: path, profile: MotionProfile.smooth, duration: 2);
      expect((ArmMove.tipOf(m.anglesAt(0)!) - a).distance, lessThan(1e-9));
      expect((ArmMove.tipOf(m.anglesAt(2)!) - b).distance, lessThan(1e-9));
    }
    final line = ArmMove(a: a, b: b, path: ArmPath.straight, profile: MotionProfile.linear, duration: 2);
    expect(line.pathLength, closeTo((b - a).distance, 1e-6));
    // Joint-space moves curve, so the gripper travels further than the straight line.
    final joint = ArmMove(a: a, b: b, path: ArmPath.joint, profile: MotionProfile.linear, duration: 2);
    expect(joint.pathLength, greaterThan((b - a).distance));
    // Smooth profile: zero speed at both ends, peak speed 1.5× the average in the middle.
    expect(profilePosition(MotionProfile.smooth, 0.001), lessThan(1e-5));
    final mid = (profilePosition(MotionProfile.smooth, 0.501) - profilePosition(MotionProfile.smooth, 0.499)) / 0.002;
    expect(mid, closeTo(1.5, 1e-3));
  });

  test('go-to-goal reaches the goal with both strategies; turn-first spins on the spot', () {
    for (final s in DriveStrategy.values) {
      final run = simulateDrive(start: const Offset(0.6, 0.6), headingDeg: 180, goal: const Offset(3.2, 2.3), strategy: s);
      expect(run.reached, isTrue, reason: s.name);
      expect((run.samples.last.pos - const Offset(3.2, 2.3)).distance, lessThan(0.03));
    }
    final turnFirst = simulateDrive(
        start: const Offset(0.6, 0.6), headingDeg: 180, goal: const Offset(3.2, 2.3), strategy: DriveStrategy.turnThenDrive);
    final first = turnFirst.samples[1];
    expect(first.vl, closeTo(-first.vr, 1e-9)); // wheels in opposite directions = turning in place
  });

  test('exact pendulum: known period ratios, and the simulation repeats after one period', () {
    final t0 = smallAnglePeriod(1, 9.81);
    expect(exactPeriod(1, 9.81, 5) / t0, closeTo(1.0005, 1e-4));
    expect(exactPeriod(1, 9.81, 90) / t0, closeTo(1.18034, 1e-4));
    final p = PendulumExact(1, 9.81, 120);
    expect(p.theta.last, closeTo(p.theta.first, 1e-4)); // back at the release angle
    expect(p.omega.reduce(math.max), closeTo(math.sqrt(2 * 9.81 * (1 - math.cos(deg2rad(120)))), 1e-3)); // energy
  });

  test('orbits: circle at v_circ, escape at v_esc, precession only with Einstein', () {
    final circle = OrbitRun(gm: 1.5, r0: 2.5, v0: math.sqrt(1.5 / 2.5));
    expect(circle.kind, 'circle');
    for (final s in circle.samples) {
      expect(s.$2.distance, closeTo(2.5, 0.01));
    }
    expect(circle.period, closeTo(2 * math.pi * math.sqrt(2.5 * 2.5 * 2.5 / 1.5), 1e-9));

    final esc = OrbitRun(gm: 1.5, r0: 2.5, v0: math.sqrt(2 * 1.5 / 2.5) * 1.01);
    expect(esc.escaped, isTrue);

    final newton = OrbitRun(gm: 1.5, r0: 2.5, v0: 0.6);
    expect(newton.kind, 'ellipse');
    expect(newton.precessionDeg!.abs(), lessThan(0.5));
    final einstein = OrbitRun(gm: 1.5, r0: 2.5, v0: 0.65, einstein: true);
    expect(einstein.precessionDeg!.abs(), greaterThan(5));
    // Energy is conserved by the Newtonian integrator.
    for (final s in newton.samples) {
      expect(s.$3 * s.$3 / 2 - 1.5 / s.$2.distance, closeTo(newton.energy, 1e-3));
    }
  });

  test('every topic lists its assumptions', () {
    for (final t in topics) {
      expect(t.assumptions, isNotEmpty, reason: t.id);
    }
  });

  test('gravity compensation removes steady-state sag of the 2-link arm', () {
    ArmRun run(bool gc) => simulateArm(kp: 40, kd: 6, payload: 1, gravityComp: gc, t1Deg: 30, t2Deg: 60);
    final without = run(false), with_ = run(true);
    expect((30 - without.q1.last.dy).abs(), greaterThan(5));
    expect((30 - with_.q1.last.dy).abs(), lessThan(0.5));
    expect((60 - with_.q2.last.dy).abs(), lessThan(0.5));
  });

  test('frictionless energy run returns to its start height', () {
    final run = EnergyRun(6, 0);
    final maxLaterX = run.samples.skip(run.samples.length ~/ 2).map((s) => s.dx);
    // Starts at x = 0.3 (top of the left hill); later it must reach the far hill and come back near x = 0.3.
    expect(maxLaterX.reduce(math.min), lessThan(0.6));
    final e0 = 9.81 * run.y(0.3);
    for (final s in run.samples) {
      expect(9.81 * run.y(s.dx) + 0.5 * s.dy * s.dy, closeTo(e0, e0 * 0.02));
    }
  });

  test('electronics and motor models give the textbook regions', () {
    expect(NpnState(0.5, 1000, 100, 50).region, 'cutoff');
    expect(NpnState(5, 100000, 100, 50).region, 'active');
    expect(NpnState(5, 1000, 100, 50).region, 'saturation');
    expect(NpnState(5, 1000, 100, 50).ic, closeTo(11.8 / 50, 1e-9));

    final m = MotorPoint(0.3, 5000, 30, 0, efficiency: 1);
    expect(m.speed, closeTo(5000 / 30, 1e-9));
    expect(MotorPoint(0.3, 5000, 30, 9.5, efficiency: 1).stalled, isTrue);

    final flat = TractionState(10, 5, 3, 0.7, 0);
    expect(flat.drive, closeTo(60, 1e-9));
    expect(flat.slipping, isFalse);
    expect(TractionState(10, 5, 3, 0.1, 0).slipping, isTrue);
  });

  test('inverse kinematics round-trips through forward kinematics', () {
    const l1 = 2.0, l2 = 1.5;
    for (final target in const [Offset(2.2, 1.4), Offset(-1, 2), Offset(0.8, -2.5)]) {
      for (final up in [true, false]) {
        final sol = solveIk(target, l1, l2, elbowUp: up)!;
        final x = l1 * math.cos(sol.$1) + l2 * math.cos(sol.$1 + sol.$2);
        final y = l1 * math.sin(sol.$1) + l2 * math.sin(sol.$1 + sol.$2);
        expect(x, closeTo(target.dx, 1e-9));
        expect(y, closeTo(target.dy, 1e-9));
      }
    }
    expect(solveIk(const Offset(5, 0), l1, l2, elbowUp: true), isNull);
  });
}
