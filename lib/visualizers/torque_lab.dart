import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../widgets/controls.dart';
import 'common.dart';
import '../l10n/tr.dart';

/// τ = r·F·sin φ: a lever arm (think: a robot joint) with a force at its tip.
class TorqueLab extends StatefulWidget {
  const TorqueLab({super.key});

  @override
  State<TorqueLab> createState() => _TorqueLabState();
}

class _TorqueLabState extends State<TorqueLab> {
  double r = 0.5, force = 40, phi = 90; // r starts at half the slider, so "double r" fits

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final s = math.sin(deg2rad(phi));
    final tau = r * force * s;
    return LabLayout(
      canvas: CanvasBox(painter: _TorquePainter(r, force, phi, c)),
      readouts: [
        Readout(tl('Torque τ'), fmt(tau, 1), unit: 'N·m', color: c.accent),
        Readout(tl('Useful part F⊥ = F sin φ'), fmt(force * s, 1), unit: 'N', color: c.good),
        Readout(tl('Wasted part F∥ = F cos φ'), fmt(force * math.cos(deg2rad(phi)), 1), unit: 'N', color: c.textDim),
        Readout(tl('Mass this could hold at the tip'), fmt(tau / (r * 9.81), 1), unit: 'kg'),
      ],
      controls: [
        ParamSlider(
          symbol: 'r',
          label: tl('Lever arm length (pivot → force)'),
          value: r,
          min: 0.1,
          max: 1,
          unit: 'm',
          decimals: 2,
          onChanged: (v) => setState(() => r = v),
        ),
        ParamSlider(
          symbol: 'F',
          label: tl('Force'),
          value: force,
          min: 0,
          max: 100,
          unit: 'N',
          decimals: 0,
          color: c.danger,
          onChanged: (v) => setState(() => force = v),
        ),
        ParamSlider(
          symbol: 'φ',
          label: tl('Angle between arm and force'),
          value: phi,
          min: 0,
          max: 180,
          unit: '°',
          decimals: 0,
          color: c.secondary,
          onChanged: (v) => setState(() => phi = v),
        ),
      ],
    );
  }
}

class _TorquePainter extends CustomPainter {
  _TorquePainter(this.r, this.force, this.phi, this.c);
  final double r, force, phi;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final pivot = Offset(size.width * 0.2, size.height * 0.6);
    final pxPerM = size.width * 0.55;
    final tip = pivot + Offset(r * pxPerM, 0);
    final ph = deg2rad(phi);
    final tau = r * force * math.sin(ph);

    // Torque arc: sweep grows with |τ| (max 100 N·m → 300°).
    final sweep = deg2rad(300) * (tau / 100).clamp(0.0, 1.0);
    if (sweep > 0.02) {
      const radius = 44.0;
      final rect = Rect.fromCircle(center: pivot, radius: radius);
      canvas.drawArc(rect, 0, -sweep, false, strokePaint(c.accent, 4));
      final endAngle = -sweep;
      final end = pivot + Offset(math.cos(endAngle), math.sin(endAngle)) * radius;
      final tangent = Offset(math.sin(endAngle), -math.cos(endAngle));
      drawArrow(canvas, end - tangent * 2, end + tangent * 10, c.accent, width: 4, head: 12);
      drawText(canvas, 'τ = ${fmt(tau, 1)} N·m', pivot + const Offset(-8, -56),
          color: c.accent, size: 14, weight: FontWeight.w800, anchor: Alignment.bottomRight);
    }

    // Arm and pivot (a motor shaft).
    canvas.drawLine(pivot, tip, strokePaint(c.primary, 12));
    canvas.drawCircle(pivot, 16, fillPaint(c.gridStrong));
    canvas.drawCircle(pivot, 7, fillPaint(c.text));
    canvas.drawCircle(tip, 6, fillPaint(c.text));
    drawText(canvas, 'r = ${fmt(r, 2)} m', Offset((pivot.dx + tip.dx) / 2, pivot.dy + 14),
        color: c.primary, size: 12, weight: FontWeight.w700, anchor: Alignment.topCenter);
    drawText(canvas, tl('pivot / motor'), pivot + const Offset(0, 22), color: c.textDim, size: 10, anchor: Alignment.topCenter);

    // Force and its components.
    final k = size.height * 0.4 / 100; // px per N
    final dir = Offset(math.cos(ph), -math.sin(ph));
    final fEnd = tip + dir * (force * k);
    final perp = Offset(0, -force * math.sin(ph) * k);
    final para = Offset(force * math.cos(ph) * k, 0);
    drawDashedLine(canvas, tip, tip + perp, strokePaint(c.good, 2));
    drawDashedLine(canvas, tip, tip + para, strokePaint(c.textDim, 2));
    drawDashedLine(canvas, tip + perp, fEnd, strokePaint(c.textDim.withValues(alpha: 0.5), 1));
    drawDashedLine(canvas, tip + para, fEnd, strokePaint(c.textDim.withValues(alpha: 0.5), 1));
    drawArrow(canvas, tip, fEnd, c.danger, width: 3.5, head: 12);
    // A force lying nearly along the arm points through the φ label's spot, so its label drops below the arrow.
    final flat = dir.dy.abs() < 0.35;
    drawText(canvas, 'F = ${fmt(force, 0)} N', fEnd + Offset(dir.dx >= 0 ? 6 : -6, flat ? 8 : -4),
        color: c.danger, size: 12, weight: FontWeight.w700, background: c.background,
        anchor: flat
            ? (dir.dx >= 0 ? Alignment.topLeft : Alignment.topRight)
            : (dir.dx >= 0 ? Alignment.bottomLeft : Alignment.bottomRight));
    if (force * math.sin(ph) * k > 14) {
      drawText(canvas, 'F⊥', tip + perp / 2 + const Offset(-6, 0), color: c.good, size: 12, weight: FontWeight.w800,
          anchor: Alignment.centerRight);
    }

    // Angle φ between arm direction and force.
    canvas.drawArc(Rect.fromCircle(center: tip, radius: 24), 0, -ph, false, strokePaint(c.secondary, 2));
    drawText(canvas, 'φ = ${fmt(phi, 0)}°', tip + Offset(28 * math.cos(ph / 2), -28 * math.sin(ph / 2) - 4),
        color: c.secondary, size: 11, weight: FontWeight.w700, anchor: Alignment.bottomLeft);

    drawText(canvas, tl('Only the perpendicular part of F turns the arm.'), const Offset(12, 10), color: c.text, size: 13, weight: FontWeight.w700);
  }

  @override
  bool shouldRepaint(covariant _TorquePainter old) => old.r != r || old.force != force || old.phi != phi || old.c != c;
}
