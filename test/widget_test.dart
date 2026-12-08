import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:robo_physics_lab/data/topics.dart';
import 'package:robo_physics_lab/main.dart';
import 'package:robo_physics_lab/screens/topic_screen.dart';
import 'package:robo_physics_lab/visualizers/arm_dynamics_lab.dart';
import 'package:robo_physics_lab/visualizers/arm_labs.dart';
import 'package:robo_physics_lab/visualizers/basics_labs.dart';
import 'package:robo_physics_lab/visualizers/circuit_advanced_labs.dart';
import 'package:robo_physics_lab/visualizers/dynamics_labs.dart';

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
