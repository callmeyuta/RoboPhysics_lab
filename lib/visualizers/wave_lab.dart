import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/sound.dart';
import '../widgets/controls.dart';
import 'common.dart';
import 'view3d.dart';
import '../l10n/tr.dart';

/// y(x, t) = A sin(2π(x/λ − f t)), optionally superposed with a second wave.
class WaveLab extends StatefulWidget {
  const WaveLab({super.key});

  @override
  State<WaveLab> createState() => _WaveLabState();
}

class _WaveLabState extends State<WaveLab> with SingleTickerProviderStateMixin {
  double amp = 1, lambda = 4, freq = 0.5, lambda2 = 3.4;
  bool superpose = false, surface3d = false;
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
    // Signal-generator tones, like feeding the wave to an oscilloscope and a speaker. The lab's
    // frequencies are too low to hear, so each is played 440× higher: double f → one octave up.
    // Loudness follows amplitude. With a second wave (same speed, f₂ = v/λ₂) you hear beats.
    SoundFrame tone(double f) => clock.running ? SoundFrame(440 * f, amp / 2.2) : SoundFrame.silent;
    return LabLayout(
      sounds: [
        SoundSpec(SoundKind.tone, (_) => tone(freq)),
        if (superpose) SoundSpec(SoundKind.tone, (_) => tone(v / lambda2)),
      ],
      canvas: surface3d
          ? Orbit3DBox(
              aspectRatio: 16 / 9,
              semanticLabel: tl('A wave on a water surface in 3D. From the side it is the sine curve; from above you only see stripes of crests and troughs.'),
              initial: View3D.angled,
              painter: (view) => _Wave3DPainter(amp, lambda, freq, superpose ? lambda2 : null, clock, view, c),
            )
          : CanvasBox(
              aspectRatio: 16 / 9,
              painter: _WavePainter(amp, lambda, freq, superpose ? lambda2 : null, clock, c),
            ),
      toolbar: Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
        PlaybackBar(clock: clock),
        FilterChip(
          avatar: const Icon(Icons.threed_rotation, size: 18),
          label: Text(tl('3D water surface')),
          selected: surface3d,
          onSelected: (x) => setState(() => surface3d = x),
        ),
      ]),
      readouts: [
        Readout(tl('Wave speed v = fλ'), fmt(v, 2), unit: 'm/s', color: c.primary),
        Readout(tl('Period T = 1/f'), fmt(1 / freq, 2), unit: 's'),
        Readout(tl('Wave number k = 2π/λ'), fmt(2 * math.pi / lambda, 2), unit: 'rad/m'),
        Readout(tl('Angular freq. ω = 2πf'), fmt(2 * math.pi * freq, 2), unit: 'rad/s'),
      ],
      controls: [
        ParamSlider(
          symbol: 'A',
          label: tl('Amplitude (height of a crest)'),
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
          label: tl('Wavelength (crest to crest)'),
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
          label: tl('Frequency (waves per second)'),
          value: freq,
          min: 0.05,
          max: 2,
          unit: 'Hz',
          decimals: 2,
          onChanged: (x) => setState(() => freq = x),
        ),
        ToggleRow(
          label: tl('Add a second wave (superposition)'),
          subtitle: tl('Same medium, so same speed. The bold curve is the sum of both.'),
          value: superpose,
          onChanged: (x) => setState(() => superpose = x),
        ),
        if (superpose)
          ParamSlider(
            symbol: 'λ₂',
            label: tl('Second wavelength'),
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
    drawText(canvas, tl('a particle only moves ↕'), graph.map(px, -yLim * 0.9) + const Offset(6, -2),
        color: c.danger, size: 10, anchor: Alignment.bottomLeft);

    drawText(canvas, tl('energy travels → at v = {0} m/s', [fmt(v, 2)]), Offset(graph.rect.right - 4, graph.rect.top + 4),
        color: c.textDim, size: 11, anchor: Alignment.topRight, background: c.background);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// The same wave as a surface: z = A sin(2π(x/λ − f t)) for every y, like a wave on a pond seen in 3D.
class _Wave3DPainter extends CustomPainter {
  _Wave3DPainter(this.amp, this.lambda, this.freq, this.lambda2, this.clock, this.view, this.c) : super(repaint: clock);
  final double amp, lambda, freq;
  final double? lambda2;
  final SimClock clock;
  final View3D view;
  final VizColors c;

  static const xMax = 16.0, yMax = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.time;
    final v = freq * lambda;
    double h(double x) =>
        amp * math.sin(2 * math.pi * (x / lambda - freq * t)) +
        (lambda2 == null ? 0 : amp * math.sin(2 * math.pi * (x - v * t) / lambda2!));
    final hMax = lambda2 == null ? amp : 2 * amp;
    final pr = Projector(view, size, center: const Vec3(xMax / 2, yMax / 2, 0), radius: xMax / 2, zoom: 1.05);

    // Lines across the surface (constant x), coloured by height: crests bright, troughs dark.
    // Seen from above, only these colours remain: stripes.
    const nx = 120;
    for (var i = 0; i <= nx; i++) {
      final x = xMax * i / nx;
      final z = h(x);
      final k = hMax == 0 ? 0.5 : (z / hMax + 1) / 2;
      final col = Color.lerp(c.secondary.withValues(alpha: 0.35), c.primary, k)!;
      canvas.drawLine(pr.p(Vec3(x, 0, z)), pr.p(Vec3(x, yMax, z)), strokePaint(col, 1.6));
    }
    // Lines along the wave (constant y): from the side these are the familiar sine curve.
    for (var j = 0; j <= 6; j++) {
      final y = yMax * j / 6;
      final pts = [for (var i = 0; i <= 300; i++) Vec3(xMax * i / 300, y, h(xMax * i / 300))];
      canvas.drawPath(pr.polyline(pts), strokePaint(j == 0 ? c.accent : c.primary.withValues(alpha: 0.5), j == 0 ? 2.6 : 1));
    }

    // A floating buoy: it only bobs up and down.
    const bx = 1.5, by = 3.0;
    final bz = h(bx);
    drawDashedLine(canvas, pr.p(Vec3(bx, by, -hMax - 0.3)), pr.p(Vec3(bx, by, hMax + 0.3)),
        strokePaint(c.danger.withValues(alpha: 0.5), 1));
    canvas.drawCircle(pr.p(Vec3(bx, by, bz)), 7, fillPaint(c.danger));

    // Direction of travel.
    drawArrow(canvas, pr.p(const Vec3(xMax * 0.6, yMax + 0.6, 0)), pr.p(const Vec3(xMax * 0.85, yMax + 0.6, 0)), c.textDim,
        width: 1.5, head: 7);
    drawText(canvas, tl('buoy only bobs ↕ · energy travels → at {0} m/s', [fmt(v, 2)]), Offset(10, size.height - 8),
        color: c.textDim, size: 10, anchor: Alignment.bottomLeft, background: c.background);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
