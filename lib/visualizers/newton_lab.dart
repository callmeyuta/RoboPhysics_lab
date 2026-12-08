import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/sound.dart';
import '../widgets/controls.dart';
import 'common.dart';
import '../l10n/tr.dart';

/// F = ma with friction: free-body diagram of a block being pushed.
class NewtonLab extends StatefulWidget {
  const NewtonLab({super.key});

  @override
  State<NewtonLab> createState() => _NewtonLabState();
}

class _NewtonLabState extends State<NewtonLab> with SingleTickerProviderStateMixin {
  static const g = 9.81;
  double force = 60, mass = 10, mu = 0.3;
  late final SimClock clock = SimClock(this);

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final fMax = mu * mass * g;
    final moving = force > fMax;
    final friction = moving ? fMax : force;
    final net = force - friction;
    final acc = net / mass;
    return LabLayout(
      // Sliding friction scrapes: silent while static friction holds, a rising scrape as it speeds up.
      sounds: [
        SoundSpec(SoundKind.whoosh, (_) {
          if (!clock.running || !moving) return SoundFrame.silent;
          final v = acc * (clock.time % 4.0);
          return SoundFrame(120 + 40 * v, (0.3 + v / 20).clamp(0.0, 1.0));
        }),
      ],
      canvas: CanvasBox(painter: _NewtonPainter(force, mass, mu, clock, c)),
      toolbar: Row(children: [PlaybackBar(clock: clock)]),
      readouts: [
        Readout(tl('Max friction μmg'), fmt(fMax, 1), unit: 'N', color: c.danger),
        Readout(tl('Net force'), fmt(net, 1), unit: 'N'),
        Readout(tl('Acceleration a'), fmt(acc, 2), unit: 'm/s²', color: c.accent),
        Readout(tl('Speed after 4 s'), fmt(acc * 4, 1), unit: 'm/s', color: c.primary),
      ],
      controls: [
        ParamSlider(
          symbol: 'F',
          label: tl('Applied force'),
          value: force,
          min: 0,
          max: 200,
          unit: 'N',
          decimals: 0,
          color: c.accent,
          onChanged: (v) => setState(() => force = v),
        ),
        ParamSlider(
          symbol: 'm',
          label: tl('Mass of the block'),
          value: mass,
          min: 1,
          max: 50,
          unit: 'kg',
          onChanged: (v) => setState(() => mass = v),
        ),
        ParamSlider(
          symbol: 'μ',
          label: tl('Friction coefficient'),
          value: mu,
          min: 0,
          max: 1,
          decimals: 2,
          color: c.danger,
          onChanged: (v) => setState(() => mu = v),
        ),
      ],
    );
  }
}

class _NewtonPainter extends CustomPainter {
  _NewtonPainter(this.force, this.mass, this.mu, this.clock, this.c) : super(repaint: clock);
  final double force, mass, mu;
  final SimClock clock;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    const g = _NewtonLabState.g;
    final weight = mass * g;
    final fMax = mu * weight;
    final moving = force > fMax;
    final friction = moving ? fMax : force;
    final acc = (force - friction) / mass;
    final t = clock.time % 4.0;
    final dist = 0.5 * acc * t * t;

    final floorY = size.height * 0.74;
    canvas.drawRect(Rect.fromLTRB(0, floorY, size.width, size.height), fillPaint(c.grid));
    canvas.drawLine(Offset(0, floorY), Offset(size.width, floorY), strokePaint(c.axis, 2));

    // The camera follows the block, so the floor marks scroll instead.
    const pxPerM = 50.0, spacing = 36.0;
    final shift = (dist * pxPerM) % spacing;
    for (var x = -shift; x < size.width + spacing; x += spacing) {
      canvas.drawLine(Offset(x, floorY + 2), Offset(x - 10, floorY + 14), strokePaint(c.gridStrong, 1.5));
    }

    final side = 46 + math.sqrt(mass) * 8;
    final cx = size.width * 0.42;
    final block = Rect.fromLTWH(cx - side / 2, floorY - side, side, side);
    canvas.drawRRect(RRect.fromRectAndRadius(block, const Radius.circular(6)), fillPaint(c.primary.withValues(alpha: 0.25)));
    canvas.drawRRect(RRect.fromRectAndRadius(block, const Radius.circular(6)), strokePaint(c.primary, 2));
    drawText(canvas, '${fmt(mass, 1)} kg', block.center, color: c.text, size: 13, weight: FontWeight.w700, anchor: Alignment.center);

    // Common scale so arrow lengths are comparable.
    final maxLen = size.height * 0.3;
    final k = maxLen / math.max(math.max(force, weight), 1);

    final center = block.center;
    // Weight (down) and normal force (up).
    drawArrow(canvas, center + const Offset(-8, 0), center + Offset(-8, weight * k), c.secondary);
    drawText(canvas, tl('W = mg = {0} N', [fmt(weight, 0)]), center + Offset(-14, weight * k - 6),
        color: c.secondary, size: 11, anchor: Alignment.centerRight, background: c.background);
    drawArrow(canvas, center + const Offset(8, 0), center + Offset(8, -weight * k), c.good);
    drawText(canvas, 'N = ${fmt(weight, 0)} N', center + Offset(14, -weight * k + 4),
        color: c.good, size: 11, anchor: Alignment.centerLeft, background: c.background);

    // Applied force (right).
    final fStart = Offset(block.right, center.dy);
    drawArrow(canvas, fStart, fStart + Offset(force * k, 0), c.accent, width: 3.5);
    drawText(canvas, 'F = ${fmt(force, 0)} N', fStart + Offset(force * k / 2 + 6, -10),
        color: c.accent, size: 12, weight: FontWeight.w700, anchor: Alignment.bottomCenter);

    // Friction (left, along the floor).
    final frStart = Offset(block.left + 4, floorY - 4);
    drawArrow(canvas, frStart, frStart - Offset(friction * k, 0), c.danger, width: 3.5);
    drawText(canvas, 'f = ${fmt(friction, 0)} N', frStart - Offset(friction * k / 2, -16),
        color: c.danger, size: 12, weight: FontWeight.w700, anchor: Alignment.topCenter);

    final status = moving
        ? tl('Sliding: F > μmg, so a = (F − f) / m = {0} m/s²', [fmt(acc, 2)])
        : tl('Not moving: friction matches F (F ≤ μmg = {0} N)', [fmt(fMax, 0)]);
    drawText(canvas, status, const Offset(12, 10), color: moving ? c.text : c.danger, size: 13, weight: FontWeight.w700);
    drawText(canvas, tl('t = {0} s    v = {1} m/s    distance = {2} m', [fmt(t, 1), fmt(acc * t, 2), fmt(dist, 2)]),
        const Offset(12, 30), color: c.textDim, size: 12);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
