import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'common.dart';

// Circuit-drawing toolkit. Two-terminal parts are drawn between points a and b:
// wire runs from a to the part, the part sits in the middle, wire continues to b.

const wireWidth = 2.5;

void drawWire(Canvas canvas, List<Offset> pts, Color color) {
  final path = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (final p in pts.skip(1)) {
    path.lineTo(p.dx, p.dy);
  }
  canvas.drawPath(path, strokePaint(color, wireWidth));
}

/// Dots moving along [pts] to show (conventional) current. [speed] is in
/// pixels per second; a negative speed moves the dots backwards.
void drawCurrentDots(Canvas canvas, List<Offset> pts, double speed, double time, Color color,
    {double spacing = 22, double radius = 3.2}) {
  if (speed.abs() < 0.3 || pts.length < 2) return;
  final segs = <double>[];
  var total = 0.0;
  for (var i = 0; i < pts.length - 1; i++) {
    final l = (pts[i + 1] - pts[i]).distance;
    segs.add(l);
    total += l;
  }
  if (total <= 0) return;
  final paint = fillPaint(color);
  for (var d = (time * speed) % spacing; d < total; d += spacing) {
    var rem = d;
    var i = 0;
    while (i < segs.length - 1 && rem > segs[i]) {
      rem -= segs[i];
      i++;
    }
    final f = segs[i] == 0 ? 0.0 : (rem / segs[i]).clamp(0.0, 1.0);
    canvas.drawCircle(Offset.lerp(pts[i], pts[i + 1], f)!, radius, paint);
  }
}

/// Maps a current (A) to a dot speed so that tiny currents still visibly crawl.
double dotSpeed(double amps, double maxAmps) =>
    amps.sign * 190 * math.sqrt((amps.abs() / maxAmps).clamp(0.0, 1.0));

void _between(Canvas canvas, Offset a, Offset b, Color wire, double body, void Function(Canvas c, double half) draw) {
  final d = b - a;
  final len = d.distance;
  if (len < 1) return;
  final dir = d / len;
  final mid = (a + b) / 2;
  final half = math.min(body / 2, len / 2);
  canvas.drawLine(a, mid - dir * half, strokePaint(wire, wireWidth));
  canvas.drawLine(mid + dir * half, b, strokePaint(wire, wireWidth));
  canvas.save();
  canvas.translate(mid.dx, mid.dy);
  canvas.rotate(math.atan2(d.dy, d.dx));
  draw(canvas, half);
  canvas.restore();
}

/// Zig-zag resistor. [glow] (0–1) shows heating from power dissipation.
void drawResistor(Canvas canvas, Offset a, Offset b, Color wire, Color body, {double glow = 0}) {
  _between(canvas, a, b, wire, 48, (c, h) {
    if (glow > 0.01) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(-h - 6, -14, h + 6, 14), const Radius.circular(10)),
          fillPaint(const Color(0xFFFF7043).withValues(alpha: 0.55 * glow.clamp(0.0, 1.0))));
    }
    final p = Path()..moveTo(-h, 0);
    const n = 6;
    for (var i = 0; i < n; i++) {
      p.lineTo(-h + (i + 0.5) * 2 * h / n, i.isEven ? -8 : 8);
    }
    p.lineTo(h, 0);
    c.drawPath(p, strokePaint(body, wireWidth));
  });
}

/// Battery / DC source. The long thin plate (+) faces b.
void drawBattery(Canvas canvas, Offset a, Offset b, Color wire, Color body) {
  _between(canvas, a, b, wire, 14, (c, h) {
    c.drawLine(Offset(-h, -9), Offset(-h, 9), strokePaint(body, 5));
    c.drawLine(Offset(h, -18), Offset(h, 18), strokePaint(body, 2.5));
  });
}

/// Capacitor with [charge] (−1…1) shown as + and − marks on the plates.
void drawCapacitor(Canvas canvas, Offset a, Offset b, Color wire, Color body, {double charge = 0, Color? plus, Color? minus}) {
  _between(canvas, a, b, wire, 14, (c, h) {
    c.drawLine(Offset(-h, -20), Offset(-h, 20), strokePaint(body, 3));
    c.drawLine(Offset(h, -20), Offset(h, 20), strokePaint(body, 3));
    final n = (charge.abs() * 5).round();
    for (var i = 0; i < n; i++) {
      final y = -16 + i * 8.0;
      final posSide = charge > 0 ? -h - 6 : h + 6;
      final negSide = charge > 0 ? h + 6 : -h - 6;
      final pc = plus ?? Colors.red, mc = minus ?? Colors.blue;
      c.drawLine(Offset(posSide - 3, y), Offset(posSide + 3, y), strokePaint(pc, 1.6));
      c.drawLine(Offset(posSide, y - 3), Offset(posSide, y + 3), strokePaint(pc, 1.6));
      c.drawLine(Offset(negSide - 3, y), Offset(negSide + 3, y), strokePaint(mc, 1.6));
    }
  });
}

/// Simple switch; when open the lever is lifted.
void drawSwitch(Canvas canvas, Offset a, Offset b, Color wire, Color body, {required bool closed}) {
  _between(canvas, a, b, wire, 40, (c, h) {
    c.drawCircle(Offset(-h, 0), 3.5, fillPaint(body));
    c.drawCircle(Offset(h, 0), 3.5, fillPaint(body));
    final end = closed ? Offset(h, 0) : Offset(-h, 0) + Offset.fromDirection(-0.55, 2 * h);
    c.drawLine(Offset(-h, 0), end, strokePaint(body, 3));
  });
}

/// Light bulb with a glow proportional to [brightness] (0–1).
void drawLamp(Canvas canvas, Offset a, Offset b, Color wire, Color body, {required double brightness}) {
  _between(canvas, a, b, wire, 30, (c, h) {
    final br = brightness.clamp(0.0, 1.0);
    if (br > 0.01) {
      c.drawCircle(Offset.zero, 15 + 22 * br,
          Paint()..shader = RadialGradient(colors: [const Color(0xFFFFE082).withValues(alpha: 0.9 * br), const Color(0x00FFE082)])
              .createShader(Rect.fromCircle(center: Offset.zero, radius: 15 + 22 * br)));
    }
    c.drawCircle(Offset.zero, 14, fillPaint(Color.lerp(const Color(0x22FFFFFF), const Color(0xFFFFF59D), br)!));
    c.drawCircle(Offset.zero, 14, strokePaint(body, 2));
    final d = 14 / math.sqrt2;
    c.drawLine(Offset(-d, -d), Offset(d, d), strokePaint(body, 1.6));
    c.drawLine(Offset(-d, d), Offset(d, -d), strokePaint(body, 1.6));
  });
}

/// LED pointing from a (anode) to b (cathode).
void drawLed(Canvas canvas, Offset a, Offset b, Color wire, Color body, {required double brightness, Color light = const Color(0xFFFF5252)}) {
  _between(canvas, a, b, wire, 26, (c, h) {
    final br = brightness.clamp(0.0, 1.0);
    if (br > 0.01) {
      c.drawCircle(Offset.zero, 12 + 22 * br,
          Paint()..shader = RadialGradient(colors: [light.withValues(alpha: 0.85 * br), light.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: Offset.zero, radius: 12 + 22 * br)));
    }
    final tri = Path()
      ..moveTo(-h, -11)
      ..lineTo(-h, 11)
      ..lineTo(h, 0)
      ..close();
    c.drawPath(tri, fillPaint(Color.lerp(body.withValues(alpha: 0.25), light, br)!));
    c.drawPath(tri, strokePaint(body, 2));
    c.drawLine(Offset(h, -11), Offset(h, 11), strokePaint(body, 2.5));
    // Light arrows.
    for (final dx in [-4.0, 4.0]) {
      drawArrow(c, Offset(dx, -14), Offset(dx + 8, -24), body.withValues(alpha: 0.7), width: 1.4, head: 5);
    }
  });
}

/// DC motor (circle with M) whose rotor marker turns with [angle].
void drawMotor(Canvas canvas, Offset a, Offset b, Color wire, Color body, {required double angle}) {
  _between(canvas, a, b, wire, 36, (c, h) {
    c.drawCircle(Offset.zero, 17, fillPaint(body.withValues(alpha: 0.12)));
    c.drawCircle(Offset.zero, 17, strokePaint(body, 2));
    c.save();
    c.rotate(angle);
    c.drawLine(Offset.zero, const Offset(13, 0), strokePaint(body.withValues(alpha: 0.6), 2));
    c.restore();
  });
  final mid = (a + b) / 2;
  drawText(canvas, 'M', mid, color: body, size: 13, weight: FontWeight.w800, anchor: Alignment.center);
}

void drawGround(Canvas canvas, Offset at, Color color) {
  canvas.drawLine(at, at + const Offset(0, 8), strokePaint(color, wireWidth));
  for (var i = 0; i < 3; i++) {
    final w = 14.0 - i * 5;
    final y = at.dy + 8 + i * 5;
    canvas.drawLine(Offset(at.dx - w, y), Offset(at.dx + w, y), strokePaint(color, 2));
  }
}

/// Circular meter (A for ammeter, V for voltmeter) with a reading underneath.
void drawMeter(Canvas canvas, Offset center, String letter, String reading, VizColors c, {Color? color}) {
  final col = color ?? c.primary;
  canvas.drawCircle(center, 16, fillPaint(c.background));
  canvas.drawCircle(center, 16, strokePaint(col, 2));
  drawText(canvas, letter, center, color: col, size: 14, weight: FontWeight.w800, anchor: Alignment.center);
  drawText(canvas, reading, center + const Offset(0, 20), color: col, size: 12, weight: FontWeight.w700,
      anchor: Alignment.topCenter, background: c.background);
}

/// NPN transistor symbol. Returns the (base, collector, emitter) pin positions.
(Offset, Offset, Offset) drawNpn(Canvas canvas, Offset center, Color body) {
  canvas.drawCircle(center, 26, strokePaint(body.withValues(alpha: 0.6), 1.6));
  final barX = center.dx - 7;
  canvas.drawLine(Offset(barX, center.dy - 15), Offset(barX, center.dy + 15), strokePaint(body, 3.5));
  final base = Offset(center.dx - 26, center.dy);
  canvas.drawLine(base, Offset(barX, center.dy), strokePaint(body, wireWidth));
  final collector = Offset(center.dx + 12, center.dy - 30);
  final emitter = Offset(center.dx + 12, center.dy + 30);
  canvas.drawLine(Offset(barX, center.dy - 7), Offset(center.dx + 12, center.dy - 18), strokePaint(body, wireWidth));
  canvas.drawLine(Offset(center.dx + 12, center.dy - 18), collector, strokePaint(body, wireWidth));
  final eStart = Offset(barX, center.dy + 7), eEnd = Offset(center.dx + 12, center.dy + 18);
  drawArrow(canvas, eStart, eEnd, body, width: wireWidth, head: 9);
  canvas.drawLine(eEnd, emitter, strokePaint(body, wireWidth));
  return (base, collector, emitter);
}

/// Small terminal circle (an open connection point).
void drawTerminal(Canvas canvas, Offset at, VizColors c) {
  canvas.drawCircle(at, 4.5, fillPaint(c.background));
  canvas.drawCircle(at, 4.5, strokePaint(c.text, 2));
}

String fmtOhms(double r) => r >= 1000 ? '${fmt(r / 1000, r >= 10000 ? 1 : 2)} kΩ' : '${fmt(r, 0)} Ω';

String fmtAmps(double a) {
  if (a.abs() >= 1) return '${fmt(a, 2)} A';
  if (a.abs() >= 0.001) return '${fmt(a * 1000, a.abs() >= 0.1 ? 0 : 1)} mA';
  return '${fmt(a * 1e6, 0)} µA';
}
