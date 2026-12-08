import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../widgets/controls.dart';
import 'common.dart';
import '../l10n/tr.dart';

/// p_A = R(θ)·p_B + t: a point fixed in a moving frame B, seen from world frame A.
class TransformLab extends StatefulWidget {
  const TransformLab({super.key});

  @override
  State<TransformLab> createState() => _TransformLabState();
}

class _TransformLabState extends State<TransformLab> {
  static const pB = Offset(1.5, 1.0);
  double theta = 30, tx = 1.5, ty = 0.5;

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final th = deg2rad(theta);
    final cs = math.cos(th), sn = math.sin(th);
    final pA = Offset(cs * pB.dx - sn * pB.dy + tx, sn * pB.dx + cs * pB.dy + ty);
    final mono = TextStyle(
      fontFamily: 'monospace',
      fontFamilyFallback: const ['Consolas', 'Menlo', 'Courier New'],
      fontSize: 14,
      height: 1.5,
      color: Theme.of(context).colorScheme.onSurface,
    );
    String n(double v) => fmt(v, 2).padLeft(6);
    return LabLayout(
      canvas: CanvasBox(painter: _TransformPainter(theta, tx, ty, pB, pA, c)),
      readouts: [
        Readout(tl('P in frame B (fixed)'), '(${fmt(pB.dx, 1)}, ${fmt(pB.dy, 1)})', unit: 'm', color: c.secondary),
        Readout(tl('P in world frame A'), '(${fmt(pA.dx, 2)}, ${fmt(pA.dy, 2)})', unit: 'm', color: c.accent),
      ],
      controls: [
        Container(
          margin: const EdgeInsets.only(top: 8, bottom: 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text(
              '        ⎡${n(cs)} ${n(-sn)} ${n(tx)} ⎤\n'
              'T_AB =  ⎢${n(sn)} ${n(cs)} ${n(ty)} ⎥\n'
              '        ⎣${n(0)} ${n(0)} ${n(1)} ⎦',
              style: mono,
            ),
          ),
        ),
        ParamSlider(
          symbol: 'θ',
          label: tl('Rotation of frame B'),
          value: theta,
          min: -180,
          max: 180,
          unit: '°',
          decimals: 0,
          color: c.accent,
          onChanged: (v) => setState(() => theta = v),
        ),
        ParamSlider(
          symbol: 'tₓ',
          label: tl('Translation x'),
          value: tx,
          min: -3,
          max: 3,
          unit: 'm',
          decimals: 2,
          onChanged: (v) => setState(() => tx = v),
        ),
        ParamSlider(
          symbol: 'tᵧ',
          label: tl('Translation y'),
          value: ty,
          min: -3,
          max: 3,
          unit: 'm',
          decimals: 2,
          onChanged: (v) => setState(() => ty = v),
        ),
      ],
    );
  }
}

class _TransformPainter extends CustomPainter {
  _TransformPainter(this.theta, this.tx, this.ty, this.pB, this.pA, this.c);
  final double theta, tx, ty;
  final Offset pB, pA;
  final VizColors c;

  void _frame(Canvas canvas, WorldView vp, Offset origin, double th, String name, double alpha) {
    final o = vp.p(origin);
    final ex = vp.p(origin + Offset(math.cos(th), math.sin(th)));
    final ey = vp.p(origin + Offset(-math.sin(th), math.cos(th)));
    drawArrow(canvas, o, ex, c.danger.withValues(alpha: alpha), width: 3);
    drawArrow(canvas, o, ey, c.good.withValues(alpha: alpha), width: 3);
    drawText(canvas, 'x$name', ex + const Offset(4, -2), color: c.danger, size: 12, weight: FontWeight.w800);
    drawText(canvas, 'y$name', ey + const Offset(4, -2), color: c.good, size: 12, weight: FontWeight.w800);
    canvas.drawCircle(o, 4, fillPaint(c.text));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final vp = WorldView.fit(size, const Rect.fromLTRB(-5, -5, 6, 6), padding: 12);
    drawWorldGrid(canvas, size, vp, c);
    final th = deg2rad(theta);
    final t = Offset(tx, ty);

    // Translation vector t.
    drawArrow(canvas, vp.toPx(0, 0), vp.p(t), c.primary, width: 2);
    drawText(canvas, 't', vp.p(t / 2) + const Offset(6, 0), color: c.primary, size: 13, weight: FontWeight.w800);

    _frame(canvas, vp, Offset.zero, 0, 'ᴬ', 0.9);
    _frame(canvas, vp, t, th, 'ᴮ', 1);

    // Local coordinates of P along B's axes.
    final ex = Offset(math.cos(th), math.sin(th));
    final ey = Offset(-math.sin(th), math.cos(th));
    final alongX = t + ex * pB.dx;
    drawDashedLine(canvas, vp.p(t), vp.p(alongX), strokePaint(c.secondary, 1.6));
    drawDashedLine(canvas, vp.p(alongX), vp.p(alongX + ey * pB.dy), strokePaint(c.secondary, 1.6));

    // World coordinates of P (projections onto A's axes).
    drawDashedLine(canvas, vp.p(pA), vp.toPx(pA.dx, 0), strokePaint(c.accent.withValues(alpha: 0.6), 1));
    drawDashedLine(canvas, vp.p(pA), vp.toPx(0, pA.dy), strokePaint(c.accent.withValues(alpha: 0.6), 1));

    final p = vp.p(pA);
    canvas.drawCircle(p, 7, fillPaint(c.accent));
    drawText(canvas, 'P  A:(${fmt(pA.dx, 2)}, ${fmt(pA.dy, 2)})  B:(${fmt(pB.dx, 1)}, ${fmt(pB.dy, 1)})', p + const Offset(10, -10),
        color: c.text, size: 11, weight: FontWeight.w700, background: c.background);
    drawText(canvas, 'θ = ${fmt(theta, 0)}°', vp.p(t) + const Offset(-8, 8), color: c.accent, size: 12,
        weight: FontWeight.w700, anchor: Alignment.topRight);
  }

  @override
  bool shouldRepaint(covariant _TransformPainter old) =>
      old.theta != theta || old.tx != tx || old.ty != ty || old.c != c;
}
