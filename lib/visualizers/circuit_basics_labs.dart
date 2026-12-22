import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../widgets/controls.dart';
import 'circuit.dart';
import 'common.dart';
import '../l10n/tr.dart';

// ───────────────────────────── Ohm's law ─────────────────────────────

class OhmLab extends StatefulWidget {
  const OhmLab({super.key});

  @override
  State<OhmLab> createState() => _OhmLabState();
}

class _OhmLabState extends State<OhmLab> with SingleTickerProviderStateMixin {
  double v = 6, r = 100;
  late final SimClock clock = SimClock(this);

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final i = v / r;
    return LabLayout(
      canvas: CanvasBox(painter: _OhmPainter(v, r, clock, c)),
      readouts: [
        Readout(tl('Current I = V / R'), fmtAmps(i), color: c.accent),
        Readout(tl('Power P = V × I'), fmt(v * i, 2), unit: 'W', color: c.danger),
        Readout(tl('Resistance'), fmtOhms(r)),
      ],
      controls: [
        ParamSlider(symbol: 'V', label: tl('Battery voltage (the "push")'), value: v, min: 0, max: 12, unit: 'V',
            color: c.primary, onChanged: (x) => setState(() => v = x)),
        ParamSlider(symbol: 'R', label: tl('Resistance (how hard it is to flow)'), value: r, min: 10, max: 1000, unit: 'Ω',
            decimals: 0, color: c.secondary, onChanged: (x) => setState(() => r = x)),
      ],
    );
  }
}

class _OhmPainter extends CustomPainter {
  _OhmPainter(this.v, this.r, this.clock, this.c) : super(repaint: clock);
  final double v, r;
  final SimClock clock;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final i = v / r;
    final l = 44.0, t = 54.0, rr = size.width * 0.48, b = size.height - 46;
    final topL = Offset(l, t), tr = Offset(rr, t), br = Offset(rr, b), bl = Offset(l, b);

    drawResistor(canvas, topL, tr, c.text, c.secondary, glow: (v * i) / 3);
    drawWire(canvas, [tr, br, bl], c.text);
    drawBattery(canvas, bl, topL, c.text, c.primary);
    drawCurrentDots(canvas, [topL, tr, br, bl, topL], dotSpeed(i, 1.2), clock.time, c.accent);
    drawMeter(canvas, Offset((l + rr) / 2, b), 'A', fmtAmps(i), c, color: c.accent);

    drawText(canvas, '+', Offset(l - 22, (t + b) / 2 - 22), color: c.primary, size: 16, weight: FontWeight.w800);
    drawText(canvas, '${fmt(v, 1)} V', Offset(l + 26, (t + b) / 2), color: c.primary, size: 13, weight: FontWeight.w800,
        anchor: Alignment.centerLeft, background: c.background);
    drawText(canvas, 'R = ${fmtOhms(r)}', Offset((l + rr) / 2, t - 16), color: c.secondary, size: 13, weight: FontWeight.w800,
        anchor: Alignment.bottomCenter);
    drawText(canvas, tl('dots = current flowing + → −'), const Offset(10, 8), color: c.textDim, size: 11);

    // I–V graph with reference resistors. The current axis grows when the current gets big
    // (e.g. 12 V across 10 Ω = 1200 mA), so the point you are at always stays on the graph.
    final yMax = [200.0, 500.0, 1000.0, 1500.0].firstWhere((m) => i * 1000 <= 0.92 * m, orElse: () => 1500.0);
    final g = Graph(Rect.fromLTWH(size.width * 0.6, 30, size.width * 0.37, size.height - 66),
        xMin: 0, xMax: 12, yMin: 0, yMax: yMax);
    g.drawFrame(canvas, c, xLabel: tl('V (volts)'), yLabel: tl('I (mA)'));
    for (final ref in const [10.0, 50.0, 100.0, 500.0]) {
      if (12 / ref * 1000 < yMax * 0.12) continue; // too flat to tell apart at this scale
      if (ref == 10 && yMax < 1000) continue;
      g.plot(canvas, [const Offset(0, 0), Offset(12, 12 / ref * 1000)], strokePaint(c.textDim.withValues(alpha: 0.6), 1), dashed: true);
      final end = math.min(12.0, 0.95 * yMax * ref / 1000);
      drawText(canvas, '${fmt(ref, 0)} Ω', g.map(end, end / ref * 1000) + const Offset(-2, -2),
          color: c.textDim, size: 9, anchor: Alignment.bottomRight);
    }
    g.plot(canvas, [const Offset(0, 0), Offset(12, 12 / r * 1000)], strokePaint(c.accent, 2.6));
    if (i * 1000 <= yMax) {
      // Dashed guides from the operating point to both axes, so students can read V and I off the graph.
      final p = g.map(v, i * 1000);
      final guide = strokePaint(c.accent.withValues(alpha: 0.85), 1.4);
      drawDashedPath(canvas, Path()..moveTo(p.dx, p.dy)..lineTo(p.dx, g.rect.bottom), guide);
      drawDashedPath(canvas, Path()..moveTo(p.dx, p.dy)..lineTo(g.rect.left, p.dy), guide);
      drawText(canvas, '${fmt(v, 1)} V', Offset(p.dx, g.rect.bottom - 4), color: c.primary, size: 11,
          weight: FontWeight.w800, anchor: Alignment.bottomCenter, background: c.background);
      drawText(canvas, fmtAmps(i), Offset(g.rect.left + 4, p.dy - 3), color: c.accent, size: 11,
          weight: FontWeight.w800, anchor: Alignment.bottomLeft, background: c.background);
      canvas.drawCircle(p, 6, fillPaint(c.accent));
    }
    // Name the line by its resistance where it leaves the graph (the right edge, or the top for small R).
    final lineEnd = math.min(12.0, yMax * r / 1000);
    final endPt = g.map(lineEnd, lineEnd / r * 1000);
    final atTop = lineEnd < 12;
    drawText(canvas, 'R = ${fmtOhms(r)}', endPt + (atTop ? const Offset(0, -4) : const Offset(-2, -6)),
        color: c.accent, size: 12, weight: FontWeight.w800, background: c.background,
        anchor: atTop ? Alignment.bottomCenter : Alignment.bottomRight);
    drawText(canvas, tl('slope = 1/R'), Offset(g.rect.left + 6, g.rect.top + 18), color: c.accent, size: 11, weight: FontWeight.w700);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ───────────────────────── Series & parallel ─────────────────────────

class SeriesParallelLab extends StatefulWidget {
  const SeriesParallelLab({super.key});

  @override
  State<SeriesParallelLab> createState() => _SeriesParallelLabState();
}

class _SeriesParallelLabState extends State<SeriesParallelLab> with SingleTickerProviderStateMixin {
  double v = 9, r1 = 100, r2 = 200;
  bool parallel = false;
  late final SimClock clock = SimClock(this);

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final req = parallel ? r1 * r2 / (r1 + r2) : r1 + r2;
    final itot = v / req;
    return LabLayout(
      canvas: CanvasBox(painter: _SeriesParallelPainter(v, r1, r2, parallel, clock, c)),
      readouts: [
        Readout(parallel ? tl('Total R = R₁R₂/(R₁+R₂)') : tl('Total R = R₁ + R₂'), fmtOhms(req), color: c.secondary),
        Readout(tl('Battery current'), fmtAmps(itot), color: c.accent),
        Readout(tl('Through R₁'), fmtAmps(parallel ? v / r1 : itot)),
        Readout(tl('Through R₂'), fmtAmps(parallel ? v / r2 : itot)),
      ],
      controls: [
        ChoiceRow<bool>(
          label: tl('How are the resistors connected?'),
          value: parallel,
          options: {false: tl('Series (one path)'), true: tl('Parallel (two paths)')},
          onChanged: (x) => setState(() => parallel = x),
        ),
        ParamSlider(symbol: 'V', label: tl('Battery voltage'), value: v, min: 0, max: 12, unit: 'V',
            onChanged: (x) => setState(() => v = x)),
        ParamSlider(symbol: 'R₁', label: tl('Resistor 1'), value: r1, min: 10, max: 1000, unit: 'Ω', decimals: 0,
            color: c.secondary, onChanged: (x) => setState(() => r1 = x)),
        ParamSlider(symbol: 'R₂', label: tl('Resistor 2'), value: r2, min: 10, max: 1000, unit: 'Ω', decimals: 0,
            color: c.danger, onChanged: (x) => setState(() => r2 = x)),
      ],
    );
  }
}

class _SeriesParallelPainter extends CustomPainter {
  _SeriesParallelPainter(this.v, this.r1, this.r2, this.parallel, this.clock, this.c) : super(repaint: clock);
  final double v, r1, r2;
  final bool parallel;
  final SimClock clock;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    const imax = 2.4;
    final t = clock.time;
    final l = 60.0, rt = size.width - 60, top = 60.0, bot = size.height - 40;
    final topL = Offset(l, top), bl = Offset(l, bot);
    drawBattery(canvas, bl, topL, c.text, c.primary);
    // In parallel the battery label sits higher, so it never meets R₁'s label (which is centred lower down).
    drawText(canvas, '${fmt(v, 1)} V', Offset(l + 26, parallel ? top + (bot - top) * 0.25 : (top + bot) / 2), color: c.primary,
        size: 13, weight: FontWeight.w800, anchor: Alignment.centerLeft, background: c.background);

    if (!parallel) {
      final i = v / (r1 + r2);
      final tr = Offset(rt, top), br = Offset(rt, bot);
      drawResistor(canvas, topL, tr, c.text, c.secondary, glow: i * i * r1 / 2);
      drawResistor(canvas, tr, br, c.text, c.danger, glow: i * i * r2 / 2);
      drawWire(canvas, [br, bl], c.text);
      drawCurrentDots(canvas, [topL, tr, br, bl, topL], dotSpeed(i, imax), t, c.accent);
      drawText(canvas, 'R₁ = ${fmtOhms(r1)}   V₁ = ${fmt(i * r1, 2)} V', Offset((l + rt) / 2, top - 16),
          color: c.secondary, size: 12, weight: FontWeight.w800, anchor: Alignment.bottomCenter);
      drawText(canvas, tl('R₂ = {0}\nV₂ = {1} V', [fmtOhms(r2), fmt(i * r2, 2)]), Offset(rt - 22, (top + bot) / 2),
          color: c.danger, size: 12, weight: FontWeight.w800, anchor: Alignment.centerRight, background: c.background);
      drawText(canvas, tl('Same current everywhere: {0}.  Voltages add up: V₁ + V₂ = V', [fmtAmps(i)]),
          Offset(size.width / 2, bot + 8), color: c.textDim, size: 11, anchor: Alignment.topCenter, maxWidth: size.width - 16);
    } else {
      final i1 = v / r1, i2 = v / r2;
      final x1 = l + (rt - l) * 0.55;
      final a1 = Offset(x1, top), b1 = Offset(x1, bot), a2 = Offset(rt, top), b2 = Offset(rt, bot);
      drawWire(canvas, [topL, a1, a2], c.text);
      drawWire(canvas, [b2, b1, bl], c.text);
      drawResistor(canvas, a1, b1, c.text, c.secondary, glow: i1 * i1 * r1 / 2);
      drawResistor(canvas, a2, b2, c.text, c.danger, glow: i2 * i2 * r2 / 2);
      canvas.drawCircle(a1, 4, fillPaint(c.text));
      canvas.drawCircle(b1, 4, fillPaint(c.text));
      // The current splits at the junction, so each branch moves slower than the main wire,
      // in proportion to its share: I₁/I and I₂/I.
      final main = dotSpeed(i1 + i2, imax);
      final share1 = i1 + i2 <= 0 ? 0.0 : i1 / (i1 + i2);
      drawCurrentDots(canvas, [b1, bl, topL, a1], main, t, c.accent);
      drawCurrentDots(canvas, [a1, b1], main * share1, t, c.accent);
      drawCurrentDots(canvas, [a1, a2, b2, b1], main * (1 - share1), t, c.accent);
      // One label per branch (resistor, its current and its share), each next to its own resistor, so a
      // student can always tell which current belongs to which resistor, even on a narrow screen.
      final mid = top + (bot - top) * 0.62;
      drawText(canvas, '${tl('R₁ = {0}\nI₁ = {1}', [fmtOhms(r1), fmtAmps(i1)])}\n${tl('{0} % of the current', [fmt(share1 * 100, 0)])}',
          Offset(x1 - 18, mid), color: c.secondary, size: 12, weight: FontWeight.w800, anchor: Alignment.centerRight,
          background: c.background);
      drawText(canvas, '${tl('R₂ = {0}\nI₂ = {1}', [fmtOhms(r2), fmtAmps(i2)])}\n${tl('{0} % of the current', [fmt((1 - share1) * 100, 0)])}',
          Offset(rt - 18, mid), color: c.danger, size: 12, weight: FontWeight.w800, anchor: Alignment.centerRight,
          background: c.background);
      drawText(canvas, tl('Same voltage on both ({0} V).  Currents add up: I = I₁ + I₂ = {1}', [fmt(v, 1), fmtAmps(i1 + i2)]),
          Offset(size.width / 2, bot + 8), color: c.textDim, size: 11, anchor: Alignment.topCenter, maxWidth: size.width - 16);
    }
    drawText(canvas, parallel ? tl('PARALLEL: the current splits') : tl('SERIES: one single path'), const Offset(10, 8),
        color: c.text, size: 13, weight: FontWeight.w800);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ───────────────────────── Switches & logic ─────────────────────────

class SwitchLogicLab extends StatefulWidget {
  const SwitchLogicLab({super.key});

  @override
  State<SwitchLogicLab> createState() => _SwitchLogicLabState();
}

class _SwitchLogicLabState extends State<SwitchLogicLab> with SingleTickerProviderStateMixin {
  bool a = true, b = false, orMode = false;
  bool _hover = false;
  late final SimClock clock = SimClock(this);

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  bool out(bool x, bool y) => orMode ? (x || y) : (x && y);

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final theme = Theme.of(context);
    final on = out(a, b);
    return LabLayout(
      // Tap a switch in the drawing to flip it (the chips below do the same for keyboards and screen readers).
      canvas: Builder(builder: (box) {
        (Rect, Rect)? zones() {
          final s = box.size;
          return s == null ? null : switchZones(s, orMode);
        }

        return MouseRegion(
          cursor: _hover ? SystemMouseCursors.click : MouseCursor.defer,
          onHover: (e) {
            final z = zones();
            final over = z != null && (z.$1.contains(e.localPosition) || z.$2.contains(e.localPosition));
            if (over != _hover) setState(() => _hover = over);
          },
          onExit: (_) {
            if (_hover) setState(() => _hover = false);
          },
          child: GestureDetector(
            // Tapping needs a position, which a screen-reader "activate" doesn't have: those users get the chips.
            // Without this, Flutter web turns the drawing into one big button that swallows the clicks.
            excludeFromSemantics: true,
            onTapUp: (d) {
              final z = zones();
              if (z == null) return;
              if (z.$1.contains(d.localPosition)) setState(() => a = !a);
              if (z.$2.contains(d.localPosition)) setState(() => b = !b);
            },
            child: CanvasBox(painter: _SwitchPainter(a, b, orMode, clock, c)),
          ),
        );
      }),
      readouts: [
        Readout('LED', on ? tl('ON') : tl('OFF'), color: on ? c.good : c.textDim),
        Readout(tl('Logic'), orMode ? tl('A OR B') : tl('A AND B'), color: c.primary),
      ],
      controls: [
        ChoiceRow<bool>(
          label: tl('How are the switches wired?'),
          value: orMode,
          options: {false: tl('Series → AND'), true: tl('Parallel → OR')},
          onChanged: (x) => setState(() => orMode = x),
        ),
        const SizedBox(height: 6),
        Wrap(spacing: 10, children: [
          FilterChip(label: Text(tl('Switch A: {0}', [a ? 'closed (1)' : 'open (0)'])), selected: a, onSelected: (x) => setState(() => a = x)),
          FilterChip(label: Text(tl('Switch B: {0}', [b ? 'closed (1)' : 'open (0)'])), selected: b, onSelected: (x) => setState(() => b = x)),
        ]),
        const SizedBox(height: 12),
        Text(tl('Truth table'), style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Table(
          border: TableBorder.all(color: theme.colorScheme.outlineVariant, borderRadius: BorderRadius.circular(8)),
          children: [
            TableRow(children: [
              for (final h in ['A', 'B', orMode ? tl('A OR B') : tl('A AND B')])
                Padding(padding: const EdgeInsets.all(8), child: Text(h, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800))),
            ]),
            for (final row in const [(false, false), (false, true), (true, false), (true, true)])
              TableRow(
                decoration: BoxDecoration(color: row.$1 == a && row.$2 == b ? theme.colorScheme.primaryContainer : null),
                children: [
                  for (final v in [row.$1, row.$2, out(row.$1, row.$2)])
                    Padding(padding: const EdgeInsets.all(8), child: Text(v ? '1' : '0', textAlign: TextAlign.center)),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

/// The tap areas of switches A and B, matching where [_SwitchPainter] draws them.
(Rect, Rect) switchZones(Size size, bool orMode) {
  final l = 56.0, rt = size.width - 70, top = size.height * 0.28;
  final x1 = l + (rt - l) * 0.3, x2 = l + (rt - l) * 0.75;
  if (!orMode) {
    final m = (x1 + x2) / 2;
    return (Rect.fromLTRB(x1 - 30, top - 34, m, top + 24), Rect.fromLTRB(m, top - 34, x2 + 30, top + 24));
  }
  const gap = 56.0;
  return (Rect.fromLTRB(x1, top - 34, x2, top + 24), Rect.fromLTRB(x1, top + gap - 24, x2, top + gap + 34));
}

class _SwitchPainter extends CustomPainter {
  _SwitchPainter(this.a, this.b, this.orMode, this.clock, this.c) : super(repaint: clock);
  final bool a, b, orMode;
  final SimClock clock;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.time;
    final on = orMode ? (a || b) : (a && b);
    final l = 56.0, rt = size.width - 70, top = size.height * 0.28, bot = size.height - 40;
    final topL = Offset(l, top), bl = Offset(l, bot), tr = Offset(rt, top), br = Offset(rt, bot);
    drawBattery(canvas, bl, topL, c.text, c.primary);
    drawText(canvas, '5 V', Offset(l + 26, (top + bot) / 2), color: c.primary, size: 13, weight: FontWeight.w800,
        anchor: Alignment.centerLeft);
    drawLed(canvas, tr, br, c.text, c.text, brightness: on ? 1 : 0, light: c.good);
    drawWire(canvas, [br, bl], c.text);
    final speed = on ? 120.0 : 0.0;
    final x1 = l + (rt - l) * 0.3, x2 = l + (rt - l) * 0.75;
    drawText(canvas, tl('Tap a switch to flip it'), const Offset(10, 30), color: c.textDim, size: 11);

    if (!orMode) {
      final m = Offset((x1 + x2) / 2, top);
      drawWire(canvas, [topL, Offset(x1 - 30, top)], c.text);
      drawSwitch(canvas, Offset(x1 - 30, top), m, c.text, a ? c.good : c.danger, closed: a);
      drawSwitch(canvas, m, Offset(x2 + 30, top), c.text, b ? c.good : c.danger, closed: b);
      drawWire(canvas, [Offset(x2 + 30, top), tr], c.text);
      drawText(canvas, 'A', Offset((x1 - 30 + m.dx) / 2, top - 22), color: c.text, size: 14, weight: FontWeight.w800, anchor: Alignment.bottomCenter);
      drawText(canvas, 'B', Offset((m.dx + x2 + 30) / 2, top - 22), color: c.text, size: 14, weight: FontWeight.w800, anchor: Alignment.bottomCenter);
      drawCurrentDots(canvas, [topL, tr, br, bl, topL], speed, t, c.accent);
    } else {
      final gap = 56.0;
      final p1 = Offset(x1, top), p2 = Offset(x2, top), q1 = Offset(x1, top + gap), q2 = Offset(x2, top + gap);
      drawWire(canvas, [topL, p1], c.text);
      drawWire(canvas, [p2, tr], c.text);
      drawWire(canvas, [p1, q1], c.text);
      drawWire(canvas, [p2, q2], c.text);
      drawSwitch(canvas, p1, p2, c.text, a ? c.good : c.danger, closed: a);
      drawSwitch(canvas, q1, q2, c.text, b ? c.good : c.danger, closed: b);
      canvas.drawCircle(p1, 4, fillPaint(c.text));
      canvas.drawCircle(p2, 4, fillPaint(c.text));
      drawText(canvas, 'A', Offset((x1 + x2) / 2, top - 22), color: c.text, size: 14, weight: FontWeight.w800, anchor: Alignment.bottomCenter);
      drawText(canvas, 'B', Offset((x1 + x2) / 2, top + gap + 10), color: c.text, size: 14, weight: FontWeight.w800, anchor: Alignment.topCenter);
      drawCurrentDots(canvas, [p2, tr, br, bl, topL, p1], speed, t, c.accent);
      if (a) drawCurrentDots(canvas, [p1, p2], speed, t, c.accent);
      if (b) drawCurrentDots(canvas, [p1, q1, q2, p2], speed, t, c.accent);
    }
    drawText(canvas, on ? tl('Current has a complete path → LED ON') : tl('The path is broken → LED OFF'), const Offset(10, 8),
        color: on ? c.good : c.danger, size: 13, weight: FontWeight.w800);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ───────────────────────── LEDs & diodes ─────────────────────────

/// An LED colour and the forward voltage it uses up when lit.
class LedColour {
  const LedColour(this.name, this.vf, this.light);
  final String name;
  final double vf;
  final Color light;
}

const ledColours = [
  LedColour('Red', 2.0, Color(0xFFFF5252)),
  LedColour('Yellow', 2.1, Color(0xFFFFC107)),
  LedColour('Green', 2.2, Color(0xFF43A047)),
  LedColour('Blue', 3.0, Color(0xFF2979FF)),
  LedColour('White', 3.0, Color(0xFFB0BEC5)),
];

/// Current ratings of a small 5 mm LED: 20 mA is its normal maximum, above 30 mA it burns out.
const ledRated = 0.020, ledBurn = 0.030;

/// The LED current for supply [vs], resistor [r] and forward voltage [vf] (the fixed-V_f model of the lesson).
/// Infinite when there is no resistor and the supply is above V_f.
/// The LED current as shown: '0 mA' when it is dark (not '0 μA'), '∞' with no resistor.
String _ledAmps(double i) => i == 0 ? '0 mA' : (i.isFinite ? fmtAmps(i) : '∞');

double ledCurrent(double vs, double r, double vf, {bool reversed = false}) {
  if (reversed || vs <= vf) return 0;
  if (r < 0.5) return double.infinity;
  return (vs - vf) / r;
}

class LedLab extends StatefulWidget {
  const LedLab({super.key});

  @override
  State<LedLab> createState() => _LedLabState();
}

class _LedLabState extends State<LedLab> with SingleTickerProviderStateMixin {
  double vs = 5, r = 220;
  int colour = 0;
  bool reversed = false;

  /// Too much current destroys the LED for good: it stays dark until a new one is fitted.
  bool burnt = false;
  late final SimClock clock = SimClock(this);

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  void _change(VoidCallback f) => setState(() {
        f();
        if (ledCurrent(vs, r, ledColours[colour].vf, reversed: reversed) > ledBurn) burnt = true;
      });

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final led = ledColours[colour];
    final i = burnt ? 0.0 : ledCurrent(vs, r, led.vf, reversed: reversed);
    final vr = i > 0 && i.isFinite ? vs - led.vf : 0.0;
    final (status, statusColour) = burnt
        ? (tl('Burnt out'), c.danger)
        : reversed
            ? (tl('Off: reversed, the diode blocks'), c.textDim)
            : vs <= led.vf
                ? (tl('Off: supply below V_f'), c.textDim)
                : i < 0.002
                    ? (tl('Very dim'), c.textDim)
                    : i <= ledRated
                        ? (tl('Good'), c.good)
                        : (tl('Too much current: it will wear out fast'), c.danger);
    return LabLayout(
      canvas: CanvasBox(painter: _LedPainter(vs, r, led, reversed, burnt, clock, c)),
      readouts: [
        Readout('LED', status, color: statusColour),
        Readout(tl('Current I = (V_s − V_f) / R'), _ledAmps(i), color: c.accent),
        Readout(tl('Across the resistor V_R'), fmt(vr, 2), unit: 'V', color: c.secondary),
        Readout(tl('Resistor heat P_R'), i.isFinite ? fmt(vr * i * 1000, 0) : '∞', unit: 'mW', color: c.danger),
        Readout(tl('Resistor for 15 mA'), vs > led.vf ? fmtOhms((vs - led.vf) / 0.015) : '—', color: c.primary),
      ],
      controls: [
        ChoiceRow<int>(
          label: tl('LED colour (sets V_f)'),
          value: colour,
          options: {for (final (k, l) in ledColours.indexed) k: '${tl(l.name)} ${fmt(l.vf, 1)} V'},
          onChanged: (x) => _change(() => colour = x),
        ),
        ParamSlider(symbol: 'V_s', label: tl('Supply voltage'), value: vs, min: 0, max: 12, unit: 'V',
            color: c.primary, onChanged: (x) => _change(() => vs = x)),
        ParamSlider(symbol: 'R', label: tl('Series resistor (0 = no resistor)'), value: r, min: 0, max: 1000, unit: 'Ω',
            decimals: 0, color: c.secondary, onChanged: (x) => _change(() => r = x)),
        ToggleRow(label: tl('Flip the LED round'), value: reversed, onChanged: (x) => _change(() => reversed = x)),
        if (burnt)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: FilledButton.tonalIcon(
              key: const ValueKey('led.replace'),
              onPressed: () => _change(() {
                burnt = false;
                // A new LED in the same circuit would burn out again at once, so turn the resistor up to a safe value.
                final safe = vs > led.vf ? (vs - led.vf) / 0.015 : r;
                if (ledCurrent(vs, r, led.vf, reversed: reversed) > ledBurn) r = safe.clamp(0, 1000).roundToDouble();
              }),
              icon: const Icon(Icons.autorenew, size: 18),
              label: Text(tl('Fit a new LED (and a safer resistor)')),
            ),
          ),
      ],
    );
  }
}

class _LedPainter extends CustomPainter {
  _LedPainter(this.vs, this.r, this.led, this.reversed, this.burnt, this.clock, this.c) : super(repaint: clock);
  final double vs, r;
  final LedColour led;
  final bool reversed, burnt;
  final SimClock clock;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final i = burnt ? 0.0 : ledCurrent(vs, r, led.vf, reversed: reversed);
    final shown = i.isFinite ? i : ledBurn * 2;
    final l = 44.0, t = 60.0, rr = size.width * 0.46, b = size.height - 46;
    final topL = Offset(l, t), tr = Offset(rr, t), br = Offset(rr, b), bl = Offset(l, b);

    drawResistor(canvas, topL, tr, c.text, c.secondary, glow: (vs - led.vf) * shown / 0.25);
    drawBattery(canvas, bl, topL, c.text, c.primary);
    drawWire(canvas, [br, bl], c.text);
    // Forward: the triangle points down, from + (anode, long leg) to − (cathode, the bar).
    final brightness = burnt ? 0.0 : math.sqrt((shown / ledRated).clamp(0.0, 1.0));
    reversed
        ? drawLed(canvas, br, tr, c.text, c.text, brightness: 0, light: led.light)
        : drawLed(canvas, tr, br, c.text, c.text, brightness: brightness, light: led.light);
    final ledMid = Offset(rr, (t + b) / 2);
    if (burnt) {
      final x = strokePaint(c.danger, 3);
      canvas.drawLine(ledMid + const Offset(-14, -14), ledMid + const Offset(14, 14), x);
      canvas.drawLine(ledMid + const Offset(14, -14), ledMid + const Offset(-14, 14), x);
    }
    drawCurrentDots(canvas, [topL, tr, br, bl, topL], dotSpeed(shown, 0.03), clock.time, c.accent);
    drawMeter(canvas, Offset((l + rr) / 2, b), 'A', _ledAmps(i), c, color: c.accent);

    // How the supply is shared out: V_R across the resistor, V_f across the LED.
    drawText(canvas, '+', Offset(l - 22, (t + b) / 2 - 22), color: c.primary, size: 16, weight: FontWeight.w800);
    drawText(canvas, 'V_s = ${fmt(vs, 1)} V', Offset(l + 22, (t + b) / 2), color: c.primary, size: 13,
        weight: FontWeight.w800, anchor: Alignment.centerLeft, background: c.background);
    final on = i > 0 && !burnt;
    drawText(canvas, 'R = ${fmtOhms(r)}', Offset((l + rr) / 2, t - 18), color: c.secondary, size: 13, weight: FontWeight.w800,
        anchor: Alignment.bottomCenter);
    drawText(canvas, 'V_R = ${fmt(on && i.isFinite ? vs - led.vf : 0, 2)} V', Offset((l + rr) / 2, t + 16), color: c.secondary,
        size: 11, weight: FontWeight.w700, anchor: Alignment.topCenter, background: c.background);
    final across = burnt || reversed || !on ? vs : led.vf;
    drawText(canvas, 'V_LED = ${fmt(across, 2)} V', ledMid + const Offset(-30, 0), color: c.text, size: 11,
        weight: FontWeight.w700, anchor: Alignment.centerRight, background: c.background);
    drawText(canvas, burnt ? tl('burnt out') : (reversed ? tl('reversed') : tl(led.name)), ledMid + const Offset(26, -28),
        color: burnt ? c.danger : c.textDim, size: 11, weight: FontWeight.w700, anchor: Alignment.centerLeft);
    drawText(canvas, tl('dots = current flowing + → −'), const Offset(10, 8), color: c.textDim, size: 11);

    // Current against supply voltage: nothing until V_f, then a straight line of slope 1/R.
    const yMax = 40.0;
    final g = Graph(Rect.fromLTWH(size.width * 0.6, 30, size.width * 0.37, size.height - 66), xMin: 0, xMax: 12, yMin: 0, yMax: yMax);
    canvas.drawRect(Rect.fromPoints(g.map(0, 10), g.map(12, 20)), fillPaint(c.good.withValues(alpha: 0.12)));
    canvas.drawRect(Rect.fromPoints(g.map(0, 30), g.map(12, yMax)), fillPaint(c.danger.withValues(alpha: 0.12)));
    g.drawFrame(canvas, c, xLabel: tl('V_s (volts)'), yLabel: tl('I (mA)'));
    drawText(canvas, tl('good 10–20 mA'), g.map(11.8, 15), color: c.good, size: 10, weight: FontWeight.w700, anchor: Alignment.centerRight);
    drawText(canvas, tl('burns out'), g.map(11.8, 35), color: c.danger, size: 10, weight: FontWeight.w700, anchor: Alignment.centerRight);
    final line = strokePaint(reversed ? c.textDim : c.accent, 2.6);
    if (reversed) {
      g.plot(canvas, const [Offset(0, 0), Offset(12, 0)], line);
    } else if (r < 0.5) {
      g.plot(canvas, [const Offset(0, 0), Offset(led.vf, 0), Offset(led.vf, yMax * 1.2)], line);
    } else {
      g.plot(canvas, [const Offset(0, 0), Offset(led.vf, 0), Offset(12, (12 - led.vf) / r * 1000)], line);
    }
    drawText(canvas, 'V_f = ${fmt(led.vf, 1)} V', g.map(led.vf, 0) + const Offset(3, -4), color: c.textDim, size: 10,
        anchor: Alignment.bottomLeft, background: c.background);
    final now = reversed ? 0.0 : (i.isFinite ? i * 1000 : yMax);
    final p = g.map(vs, math.min(now, yMax));
    canvas.drawCircle(p, 6, fillPaint(c.accent));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ───────────────────────── Voltage divider ─────────────────────────

class VoltageDividerLab extends StatefulWidget {
  const VoltageDividerLab({super.key});

  @override
  State<VoltageDividerLab> createState() => _VoltageDividerLabState();
}

class _VoltageDividerLabState extends State<VoltageDividerLab> with SingleTickerProviderStateMixin {
  double vin = 5, r1 = 10000, r2 = 10000, rl = 10000;
  bool load = false;
  late final SimClock clock = SimClock(this);

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final r2eff = load ? r2 * rl / (r2 + rl) : r2;
    final vout = vin * r2eff / (r1 + r2eff);
    final ideal = vin * r2 / (r1 + r2);
    return LabLayout(
      canvas: CanvasBox(painter: _DividerPainter(vin, r1, r2, load ? rl : null, clock, c)),
      readouts: [
        Readout('V_out', fmt(vout, 2), unit: 'V', color: c.accent),
        Readout(load ? tl('Fraction R₂/(R₁+R₂) without the load') : tl('Fraction R₂/(R₁+R₂)'),
            '${fmt(r2 / (r1 + r2) * 100, 0)} %'),
        // With a load, R₂ and the load share the bottom half (R₂ ∥ R_L), so the real fraction is smaller.
        if (load) Readout(tl('Fraction with the load'), '${fmt(r2eff / (r1 + r2eff) * 100, 0)} %', color: c.accent),
        if (load) Readout(tl('Drop caused by the load'), fmt(ideal - vout, 2), unit: 'V', color: c.danger),
        Readout(tl('Current through R₁'), fmtAmps(vin / (r1 + r2eff))),
        Readout(tl('Arduino analogRead()'), vout <= 5 ? '${(vout / 5 * 1023).round()}' : tl('over 5 V!'),
            color: vout <= 5 ? c.good : c.danger),
      ],
      controls: [
        ParamSlider(symbol: 'V_in', label: tl('Input voltage'), value: vin, min: 0, max: 12, unit: 'V', decimals: 2,
            onChanged: (x) => setState(() => vin = x)),
        ParamSlider(symbol: 'R₁', label: tl('Top resistor'), value: r1, min: 100, max: 20000, unit: 'Ω', decimals: 0,
            color: c.secondary, onChanged: (x) => setState(() => r1 = x)),
        ParamSlider(symbol: 'R₂', label: tl('Bottom resistor (or a sensor like an LDR)'), value: r2, min: 100, max: 20000,
            unit: 'Ω', decimals: 0, color: c.danger, onChanged: (x) => setState(() => r2 = x)),
        ToggleRow(
          label: tl('Connect a load to the output'),
          subtitle: tl('A real device draws current from V_out and pulls it down.'),
          value: load,
          onChanged: (x) => setState(() => load = x),
        ),
        if (load)
          ParamSlider(symbol: 'R_L', label: tl('Load resistance'), value: rl, min: 100, max: 20000, unit: 'Ω', decimals: 0,
              color: c.good, onChanged: (x) => setState(() => rl = x)),
      ],
    );
  }
}

class _DividerPainter extends CustomPainter {
  _DividerPainter(this.vin, this.r1, this.r2, this.rl, this.clock, this.c) : super(repaint: clock);
  final double vin, r1, r2;
  final double? rl;
  final SimClock clock;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.time;
    final r2eff = rl == null ? r2 : r2 * rl! / (r2 + rl!);
    final itot = vin / (r1 + r2eff);
    final vout = itot * r2eff;
    final i2 = vout / r2, il = rl == null ? 0.0 : vout / rl!;
    const imax = 0.06;

    final l = 50.0, cx = size.width * 0.36, ox = size.width * 0.58, top = 40.0, bot = size.height - 36;
    final mid = (top + bot) / 2;
    drawBattery(canvas, Offset(l, bot), Offset(l, top), c.text, c.primary);
    drawText(canvas, '${fmt(vin, 1)} V', Offset(l + 24, (top + bot) / 2), color: c.primary, size: 13, weight: FontWeight.w800,
        anchor: Alignment.centerLeft, background: c.background);
    drawWire(canvas, [Offset(l, top), Offset(cx, top)], c.text);
    drawResistor(canvas, Offset(cx, top), Offset(cx, mid), c.text, c.secondary);
    drawResistor(canvas, Offset(cx, mid), Offset(cx, bot), c.text, c.danger);
    drawWire(canvas, [Offset(cx, bot), Offset(l, bot)], c.text);
    drawWire(canvas, [Offset(cx, mid), Offset(ox, mid)], c.text);
    drawWire(canvas, [Offset(cx, bot), Offset(ox, bot)], c.text);
    canvas.drawCircle(Offset(cx, mid), 4, fillPaint(c.text));
    canvas.drawCircle(Offset(cx, bot), 4, fillPaint(c.text));
    drawText(canvas, 'R₁ ${fmtOhms(r1)}', Offset(cx + 18, (top + mid) / 2), color: c.secondary, size: 12, weight: FontWeight.w800,
        anchor: Alignment.centerLeft);
    drawText(canvas, 'R₂ ${fmtOhms(r2)}', Offset(cx + 18, (mid + bot) / 2), color: c.danger, size: 12, weight: FontWeight.w800,
        anchor: Alignment.centerLeft);

    drawCurrentDots(canvas, [Offset(l, top), Offset(cx, top), Offset(cx, mid)], dotSpeed(itot, imax), t, c.accent);
    drawCurrentDots(canvas, [Offset(cx, mid), Offset(cx, bot), Offset(l, bot), Offset(l, top)], dotSpeed(i2, imax), t, c.accent);
    if (rl != null) {
      drawResistor(canvas, Offset(ox, mid), Offset(ox, bot), c.text, c.good);
      drawCurrentDots(canvas, [Offset(cx, mid), Offset(ox, mid), Offset(ox, bot), Offset(cx, bot)], dotSpeed(il, imax), t, c.accent);
      drawText(canvas, tl('load'), Offset(ox + 18, (mid + bot) / 2), color: c.good, size: 12, weight: FontWeight.w800, anchor: Alignment.centerLeft);
    } else {
      drawTerminal(canvas, Offset(ox, mid), c);
      drawTerminal(canvas, Offset(ox, bot), c);
    }
    drawText(canvas, tl('V_out = {0} V', [fmt(vout, 2)]), Offset(ox, mid - 12), color: c.accent, size: 14, weight: FontWeight.w800,
        anchor: Alignment.bottomCenter, background: c.background);
    drawGround(canvas, Offset(ox + 40, bot), c.text);
    drawWire(canvas, [Offset(ox, bot), Offset(ox + 40, bot)], c.text);

    // Gauge: how much of V_in appears at the output.
    final gx = size.width * 0.8, gTop = top + 10, gBot = bot - 10;
    final frac = vin <= 0 ? 0.0 : (vout / vin).clamp(0.0, 1.0);
    final barRect = Rect.fromLTRB(gx, gTop, gx + 34, gBot);
    canvas.drawRRect(RRect.fromRectAndRadius(barRect, const Radius.circular(8)), fillPaint(c.grid));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(gx, gBot - (gBot - gTop) * frac, gx + 34, gBot), const Radius.circular(8)),
        fillPaint(c.accent));
    drawText(canvas, 'V_in', Offset(gx + 40, gTop), color: c.textDim, size: 11, anchor: Alignment.centerLeft);
    drawText(canvas, '0 V', Offset(gx + 40, gBot), color: c.textDim, size: 11, anchor: Alignment.centerLeft);
    drawText(canvas, '${fmt(frac * 100, 0)}%', Offset(gx + 17, gBot - (gBot - gTop) * frac - 4), color: c.accent, size: 12,
        weight: FontWeight.w800, anchor: Alignment.bottomCenter);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
