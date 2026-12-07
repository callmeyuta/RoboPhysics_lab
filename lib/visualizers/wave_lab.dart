import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../widgets/controls.dart';
import 'common.dart';

/// y(x, t) = A sin(2π(x/λ − f t)), optionally superposed with a second wave.
class WaveLab extends StatefulWidget {
  const WaveLab({super.key});

  @override
  State<WaveLab> createState() => _WaveLabState();
}

class _WaveLabState extends State<WaveLab> with SingleTickerProviderStateMixin {
  double amp = 1, lambda = 4, freq = 0.5, lambda2 = 3.4;
  bool superpose = false;
  late final SimClock clock = SimClock(this);

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final v = freq * lambda;
    return LabLayout(
      canvas: CanvasBox(
        aspectRatio: 16 / 9,
        painter: _WavePainter(amp, lambda, freq, superpose ? lambda2 : null, clock, c),
      ),
      toolbar: Row(children: [PlaybackBar(clock: clock)]),
      readouts: [
        Readout('Wave speed v = fλ', fmt(v, 2), unit: 'm/s', color: c.primary),
        Readout('Period T = 1/f', fmt(1 / freq, 2), unit: 's'),
        Readout('Wave number k = 2π/λ', fmt(2 * math.pi / lambda, 2), unit: 'rad/m'),
        Readout('Angular freq. ω = 2πf', fmt(2 * math.pi * freq, 2), unit: 'rad/s'),
      ],
      controls: [
        ParamSlider(
          symbol: 'A',
          label: 'Amplitude (height of a crest)',
          value: amp,
          min: 0.1,
          max: 2.2,
          unit: 'm',
          decimals: 2,
          color: c.good,
          onChanged: (x) => setState(() => amp = x),
        ),
        ParamSlider(
          symbol: 'λ',
          label: 'Wavelength (crest to crest)',
          value: lambda,
          min: 0.5,
          max: 8,
          unit: 'm',
          decimals: 2,
          color: c.accent,
          onChanged: (x) => setState(() => lambda = x),
        ),
        ParamSlider(
          symbol: 'f',
          label: 'Frequency (waves per second)',
          value: freq,
          min: 0.05,
          max: 2,
          unit: 'Hz',
          decimals: 2,
          onChanged: (x) => setState(() => freq = x),
        ),
        ToggleRow(
          label: 'Add a second wave (superposition)',
          subtitle: 'Same medium, so same speed. The bold curve is the sum of both.',
          value: superpose,
          onChanged: (x) => setState(() => superpose = x),
        ),
        if (superpose)
          ParamSlider(
            symbol: 'λ₂',
            label: 'Second wavelength',
            value: lambda2,
            min: 0.5,
            max: 8,
            unit: 'm',
            decimals: 2,
            color: c.secondary,
            onChanged: (x) => setState(() => lambda2 = x),
          ),
      ],
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.amp, this.lambda, this.freq, this.lambda2, this.clock, this.c) : super(repaint: clock);
  final double amp, lambda, freq;
  final double? lambda2;
  final SimClock clock;
  final VizColors c;

  static const xMax = 16.0;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.time;
    final v = freq * lambda;
    double y1(double x) => amp * math.sin(2 * math.pi * (x / lambda - freq * t));
    double y2(double x) => lambda2 == null ? 0 : amp * math.sin(2 * math.pi * (x - v * t) / lambda2!);

    final yLim = lambda2 == null ? 2.6 : 4.8;
    final graph = Graph(Rect.fromLTWH(38, 16, size.width - 52, size.height - 36),
        xMin: 0, xMax: xMax, yMin: -yLim, yMax: yLim);
    graph.drawFrame(canvas, c, xLabel: 'x (m)', yLabel: 'y (m)');

    const n = 400;
    List<Offset> sample(double Function(double) f) => [for (var i = 0; i <= n; i++) Offset(xMax * i / n, f(xMax * i / n))];

    if (lambda2 == null) {
      graph.plot(canvas, sample(y1), strokePaint(c.primary, 3));
    } else {
      graph.plot(canvas, sample(y1), strokePaint(c.primary.withValues(alpha: 0.55), 1.5));
      graph.plot(canvas, sample(y2), strokePaint(c.secondary.withValues(alpha: 0.55), 1.5));
      graph.plot(canvas, sample((x) => y1(x) + y2(x)), strokePaint(c.accent, 3));
    }

    // Find the first crest of wave 1 that leaves room for a full wavelength.
    var crest = (lambda * (0.25 + freq * t)) % lambda;
    while (crest < 0.6) {
      crest += lambda;
    }
    if (crest + lambda <= xMax) {
      final a = graph.map(crest, amp);
      final b = graph.map(crest + lambda, amp);
      final yBar = a.dy - 16;
      canvas.drawLine(Offset(a.dx, a.dy - 4), Offset(a.dx, yBar - 6), strokePaint(c.accent, 1));
      canvas.drawLine(Offset(b.dx, b.dy - 4), Offset(b.dx, yBar - 6), strokePaint(c.accent, 1));
      final mid = Offset((a.dx + b.dx) / 2, yBar);
      drawArrow(canvas, mid, Offset(a.dx, yBar), c.accent, width: 1.5, head: 7);
      drawArrow(canvas, mid, Offset(b.dx, yBar), c.accent, width: 1.5, head: 7);
      drawText(canvas, 'λ = ${fmt(lambda, 2)} m', Offset(mid.dx, yBar - 3),
          color: c.accent, size: 12, weight: FontWeight.w700, anchor: Alignment.bottomCenter, background: c.background);
    }
    if (crest <= xMax) {
      final top = graph.map(crest, amp);
      final base = graph.map(crest, 0);
      drawArrow(canvas, base, top, c.good, width: 2, head: 7);
      drawText(canvas, 'A', Offset(base.dx + 6, (base.dy + top.dy) / 2),
          color: c.good, size: 13, weight: FontWeight.w800, anchor: Alignment.centerLeft);
    }

    // A single particle of the medium: it only moves up and down.
    const px = 1.5;
    final py = y1(px) + y2(px);
    final pTop = graph.map(px, yLim * 0.9), pBot = graph.map(px, -yLim * 0.9);
    drawDashedLine(canvas, pTop, pBot, strokePaint(c.danger.withValues(alpha: 0.5), 1));
    canvas.drawCircle(graph.map(px, py), 7, fillPaint(c.danger));
    drawText(canvas, 'a particle only moves ↕', graph.map(px, -yLim * 0.9) + const Offset(6, -2),
        color: c.danger, size: 10, anchor: Alignment.bottomLeft);

    drawText(canvas, 'energy travels → at v = ${fmt(v, 2)} m/s', Offset(graph.rect.right - 4, graph.rect.top + 4),
        color: c.textDim, size: 11, anchor: Alignment.topRight, background: c.background);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
