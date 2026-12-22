import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'question.dart';

/// A simple circuit diagram for "build a circuit" questions. Each part shows the value the
/// student picked (or "?" before they pick), so they can see what they are building.
class CircuitView extends StatelessWidget {
  const CircuitView({super.key, required this.answer, required this.values, this.height = 170});
  final BuildAnswer answer;
  final List<double?> values;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    String label(int i) {
      final p = answer.parts[i];
      final v = values[i];
      return '${p.label} = ${v == null ? '?' : partValue(v, p.unit)}';
    }

    return Semantics(
      image: true,
      label: [for (var i = 0; i < answer.parts.length; i++) label(i)].join(', '),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _CircuitPainter(
            layout: answer.layout,
            supply: '${num2(answer.supply)} V',
            labels: [for (var i = 0; i < answer.parts.length; i++) label(i)],
            wire: scheme.onSurface.withValues(alpha: 0.75),
            part: scheme.primary,
            text: scheme.onSurface,
            dim: scheme.onSurfaceVariant,
            background: scheme.surface,
          ),
        ),
      ),
    );
  }
}

class _CircuitPainter extends CustomPainter {
  _CircuitPainter({
    required this.layout,
    required this.supply,
    required this.labels,
    required this.wire,
    required this.part,
    required this.text,
    required this.dim,
    required this.background,
  });
  final CircuitLayout layout;
  final String supply;
  final List<String> labels;
  final Color wire, part, text, dim, background;

  late final Paint _wire = Paint()
    ..color = wire
    ..strokeWidth = 2
    ..style = PaintingStyle.stroke;
  late final Paint _part = Paint()
    ..color = part
    ..strokeWidth = 2.5
    ..style = PaintingStyle.stroke;

  void _line(Canvas c, Offset a, Offset b) => c.drawLine(a, b, _wire);

  void _text(Canvas c, String s, Offset at, {Color? color, Alignment anchor = Alignment.center, double size = 12, bool bold = true}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(color: color ?? text, fontSize: size, fontWeight: bold ? FontWeight.w700 : null)),
      textDirection: TextDirection.ltr,
    )..layout();
    final o = at - Offset((anchor.x + 1) / 2 * tp.width, (anchor.y + 1) / 2 * tp.height);
    tp.paint(c, o);
  }

  /// A resistor (zig-zag-free box, as in IEC drawings) from [a] to [b], with a white gap behind it.
  void _resistor(Canvas c, Offset a, Offset b, String label, {bool labelLeft = false}) {
    final mid = (a + b) / 2;
    final horizontal = (b.dx - a.dx).abs() > (b.dy - a.dy).abs();
    final len = 44.0, w = 14.0;
    final box = horizontal ? Rect.fromCenter(center: mid, width: len, height: w) : Rect.fromCenter(center: mid, width: w, height: len);
    _line(c, a, b);
    c.drawRect(box, Paint()..color = background);
    c.drawRect(box, _part);
    if (horizontal) {
      _text(c, label, mid - const Offset(0, 14), anchor: Alignment.bottomCenter);
    } else {
      _text(c, label, mid + Offset(labelLeft ? -14 : 14, 0), anchor: labelLeft ? Alignment.centerRight : Alignment.centerLeft);
    }
  }

  /// A capacitor between [a] and [b] (vertical).
  void _capacitor(Canvas c, Offset a, Offset b, String label) {
    final mid = (a + b) / 2;
    _line(c, a, mid - const Offset(0, 5));
    _line(c, mid + const Offset(0, 5), b);
    c.drawLine(mid + const Offset(-14, -5), mid + const Offset(14, -5), _part..strokeWidth = 3);
    c.drawLine(mid + const Offset(-14, 5), mid + const Offset(14, 5), _part);
    _part.strokeWidth = 2.5;
    _text(c, label, mid + const Offset(20, 0), anchor: Alignment.centerLeft);
  }

  /// A battery on the left side, + at the top.
  void _battery(Canvas c, Offset top, Offset bottom) {
    final mid = (top + bottom) / 2;
    _line(c, top, mid - const Offset(0, 4));
    _line(c, mid + const Offset(0, 4), bottom);
    c.drawLine(mid + const Offset(-14, -4), mid + const Offset(14, -4), _wire..strokeWidth = 2.5);
    c.drawLine(mid + const Offset(-7, 4), mid + const Offset(7, 4), _wire..strokeWidth = 4);
    _wire.strokeWidth = 2;
    _text(c, '+', mid + const Offset(-20, -12), size: 12);
    _text(c, supply, mid + const Offset(-22, 0), anchor: Alignment.centerRight, color: dim);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = math.min(size.width, 420.0);
    final dx = (size.width - w) / 2;
    final left = dx + 70, right = dx + w - 70, top = 24.0, bottom = size.height - 16;
    final tl = Offset(left, top), tr = Offset(right, top), bl = Offset(left, bottom), br = Offset(right, bottom);

    switch (layout) {
      case CircuitLayout.single:
        _battery(canvas, tl, bl);
        _resistor(canvas, tl, tr, labels[0]);
        _line(canvas, tr, br);
        _line(canvas, br, bl);
      case CircuitLayout.series:
        _battery(canvas, tl, bl);
        final third = (right - left) / 2;
        _resistor(canvas, tl, Offset(left + third, top), labels[0]);
        _resistor(canvas, Offset(left + third, top), tr, labels[1]);
        _line(canvas, tr, br);
        _line(canvas, br, bl);
      case CircuitLayout.parallel:
        _battery(canvas, tl, bl);
        final a = Offset(right - 60, top), b = Offset(right - 60, bottom);
        _line(canvas, tl, tr);
        _line(canvas, bl, br);
        _resistor(canvas, a, b, labels[0], labelLeft: true);
        _resistor(canvas, tr, br, labels[1]);
      case CircuitLayout.divider:
        _battery(canvas, tl, bl);
        final mid = Offset(right, (top + bottom) / 2);
        _line(canvas, tl, tr);
        _resistor(canvas, tr, mid, labels[0], labelLeft: true);
        _resistor(canvas, mid, br, labels[1], labelLeft: true);
        _line(canvas, br, bl);
        // V_out across R₂.
        canvas.drawCircle(mid, 3.5, Paint()..color = wire);
        _line(canvas, mid, mid + const Offset(40, 0));
        canvas.drawCircle(mid + const Offset(44, 0), 4, _wire);
        _text(canvas, 'V_out', mid + const Offset(52, 0), anchor: Alignment.centerLeft, color: part);
      case CircuitLayout.rc:
        _battery(canvas, tl, bl);
        _resistor(canvas, tl, tr, labels[0]);
        _capacitor(canvas, tr, br, labels[1]);
        _line(canvas, br, bl);
      case CircuitLayout.led:
        // Battery → R → LED (anode at the top, pointing down to the cathode bar) → back to the battery.
        _battery(canvas, tl, bl);
        _resistor(canvas, tl, tr, labels[0]);
        final mid = Offset(right, (top + bottom) / 2);
        _line(canvas, tr, mid - const Offset(0, 9));
        _line(canvas, mid + const Offset(0, 9), br);
        final tri = Path()
          ..moveTo(mid.dx - 11, mid.dy - 9)
          ..lineTo(mid.dx + 11, mid.dy - 9)
          ..lineTo(mid.dx, mid.dy + 9)
          ..close();
        canvas.drawPath(tri, Paint()..color = background);
        canvas.drawPath(tri, _part);
        canvas.drawLine(mid + const Offset(-11, 9), mid + const Offset(11, 9), _part);
        for (final dy in [-6.0, 2.0]) {
          canvas.drawLine(mid + Offset(14, dy), mid + Offset(24, dy - 8), _part);
        }
        _text(canvas, 'LED', mid + const Offset(-16, 0), anchor: Alignment.centerRight, color: dim, size: 11);
        _line(canvas, br, bl);
      case CircuitLayout.transistor:
        // Pin → R_B → base. Collector up to the motor and the supply, emitter to ground.
        final base = Offset((left + right) / 2 + 10, (top + bottom) / 2 + 8);
        final pin = Offset(left - 30, base.dy);
        canvas.drawCircle(pin, 4, _wire);
        _text(canvas, supply, pin - const Offset(0, 10), anchor: Alignment.bottomCenter, color: dim);
        _resistor(canvas, pin + const Offset(4, 0), base, labels[0]);
        final t = Offset(base.dx + 22, base.dy);
        canvas.drawCircle(t, 20, _part);
        _line(canvas, base, t + const Offset(-8, 0));
        canvas.drawLine(t + const Offset(-8, -11), t + const Offset(-8, 11), _part);
        final col = Offset(t.dx + 8, t.dy - 18), emit = Offset(t.dx + 8, t.dy + 18);
        _line(canvas, t + const Offset(-8, -5), col);
        _line(canvas, t + const Offset(-8, 5), emit);
        _line(canvas, col, Offset(col.dx, top + 18));
        final load = Rect.fromCenter(center: Offset(col.dx, top + 8), width: 34, height: 20);
        canvas.drawRect(load, _wire);
        _text(canvas, 'M', load.center, size: 11);
        _line(canvas, Offset(col.dx, top - 2), Offset(col.dx, top - 8));
        _text(canvas, '+V', Offset(col.dx - 22, top - 8), anchor: Alignment.centerRight, color: dim);
        // Flyback diode across the motor (cathode to +V). When the transistor switches off, the motor's
        // coil keeps pushing current; the diode gives it a safe path instead of a voltage spike that kills the transistor.
        final dx = col.dx + 34, dTop = top - 5, dBot = top + 18;
        _line(canvas, Offset(col.dx, dTop), Offset(dx, dTop));
        _line(canvas, Offset(col.dx, dBot), Offset(dx, dBot));
        _line(canvas, Offset(dx, dTop), Offset(dx, dBot));
        final dMid = (dTop + dBot) / 2;
        canvas.drawPath(
            Path()
              ..moveTo(dx - 6, dMid + 4)
              ..lineTo(dx + 6, dMid + 4)
              ..lineTo(dx, dMid - 4)
              ..close(),
            _part);
        canvas.drawLine(Offset(dx - 6, dMid - 4), Offset(dx + 6, dMid - 4), _part);
        _text(canvas, 'D', Offset(dx + 9, dMid), anchor: Alignment.centerLeft, color: dim, size: 10);
        _line(canvas, emit, Offset(emit.dx, bottom));
        canvas.drawLine(Offset(emit.dx - 12, bottom), Offset(emit.dx + 12, bottom), _wire);
        canvas.drawLine(Offset(emit.dx - 7, bottom + 4), Offset(emit.dx + 7, bottom + 4), _wire);
        _text(canvas, 'I_C', Offset(col.dx + 8, (col.dy + top + 24) / 2), anchor: Alignment.centerLeft, color: part, size: 11);
    }
  }

  @override
  bool shouldRepaint(_CircuitPainter old) => old.labels.join() != labels.join() || old.layout != layout || old.wire != wire;
}
