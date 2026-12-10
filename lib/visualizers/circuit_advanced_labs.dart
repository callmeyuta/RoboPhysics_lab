import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/sound.dart';
import '../widgets/controls.dart';
import 'circuit.dart';
import 'common.dart';
import '../l10n/tr.dart';

// ───────────────────────────── RC circuit ─────────────────────────────

class RcLab extends StatefulWidget {
  const RcLab({super.key});

  @override
  State<RcLab> createState() => _RcLabState();
}

class _RcLabState extends State<RcLab> with SingleTickerProviderStateMixin {
  static const window = 10.0;
  double v = 9, rk = 10, cu = 100; // kΩ, µF
  bool charging = true;
  late final SimClock clock = SimClock(this);

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  void _update(VoidCallback f) => setState(() {
        f();
        clock.reset();
      });

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final tau = rk * 1000 * cu * 1e-6;
    return LabLayout(
      // Like a camera flash charging: the whine's pitch follows the capacitor voltage V_C (rising while
      // charging, falling while discharging) and its loudness follows the current, which fades as e^(-t/τ).
      sounds: [
        SoundSpec(SoundKind.tone, (_) {
          if (!clock.running) return SoundFrame.silent;
          final t = clock.time % window;
          final frac = charging ? 1 - math.exp(-t / tau) : math.exp(-t / tau);
          final current = charging ? 1 - frac : frac;
          return SoundFrame(250 + 2200 * frac, 0.08 + 0.6 * current);
        }),
      ],
      canvas: CanvasBox(aspectRatio: 16 / 11, painter: _RcPainter(v, rk, cu, charging, clock, c)),
      toolbar: Row(children: [PlaybackBar(clock: clock)]),
      readouts: [
        Readout(tl('Time constant τ = RC'), fmt(tau, tau < 1 ? 3 : 2), unit: 's', color: c.accent),
        Readout(tl('≈ fully charged after 5τ'), fmt(5 * tau, 2), unit: 's'),
        Readout(tl('Current at t = 0'), fmtAmps(v / (rk * 1000)), color: c.primary),
        Readout(tl('Energy stored ½CV²'), fmt(0.5 * cu * 1e-6 * v * v * 1000, 1), unit: 'mJ', color: c.secondary),
      ],
      controls: [
        ChoiceRow<bool>(
          label: tl('What is happening?'),
          value: charging,
          options: {true: tl('Charging from the battery'), false: tl('Discharging through R')},
          onChanged: (x) => _update(() => charging = x),
        ),
        ParamSlider(symbol: 'V', label: tl('Battery voltage'), value: v, min: 1, max: 12, unit: 'V',
            onChanged: (x) => _update(() => v = x)),
        ParamSlider(symbol: 'R', label: tl('Resistance'), value: rk, min: 1, max: 50, unit: 'kΩ',
            color: c.secondary, onChanged: (x) => _update(() => rk = x)),
        ParamSlider(symbol: 'C', label: tl('Capacitance'), value: cu, min: 10, max: 200, unit: 'µF', decimals: 0,
            color: c.good, onChanged: (x) => _update(() => cu = x)),
      ],
    );
  }
}

class _RcPainter extends CustomPainter {
  _RcPainter(this.v, this.rk, this.cu, this.charging, this.clock, this.c) : super(repaint: clock);
  final double v, rk, cu;
  final bool charging;
  final SimClock clock;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    const window = _RcLabState.window;
    final tau = rk * 1000 * cu * 1e-6;
    final t = clock.time % window;
    double vc(double tt) => charging ? v * (1 - math.exp(-tt / tau)) : v * math.exp(-tt / tau);
    double vr(double tt) => charging ? v - vc(tt) : vc(tt);
    final i = vr(t) / (rk * 1000);

    // ---- Circuit ----
    final l = 50.0, rt = size.width - 60, top = 34.0, bot = size.height * 0.36;
    final topL = Offset(l, top), tr = Offset(rt, top), br = Offset(rt, bot), bl = Offset(l, bot);
    if (charging) {
      drawBattery(canvas, bl, topL, c.text, c.primary);
      drawText(canvas, '${fmt(v, 1)} V', Offset(l + 24, (top + bot) / 2), color: c.primary, size: 12, weight: FontWeight.w800,
          anchor: Alignment.centerLeft);
    } else {
      drawWire(canvas, [bl, topL], c.text);
      drawText(canvas, tl('battery removed'), Offset(l + 8, (top + bot) / 2), color: c.textDim, size: 11, anchor: Alignment.centerLeft);
    }
    drawResistor(canvas, topL, tr, c.text, c.secondary, glow: i * i * rk * 1000 / 0.15);
    // Top plate (towards the battery's +) collects positive charge.
    drawCapacitor(canvas, tr, br, c.text, c.good, charge: vc(t) / 12, plus: c.danger, minus: c.primary);
    drawWire(canvas, [br, bl], c.text);
    final speed = dotSpeed(i, 0.012);
    drawCurrentDots(canvas, [topL, tr, br, bl, topL], charging ? speed : -speed, clock.time, c.accent);
    drawText(canvas, 'R = ${fmt(rk, 1)} kΩ', Offset((l + rt) / 2, top + 16), color: c.secondary, size: 12, weight: FontWeight.w800,
        anchor: Alignment.topCenter);
    drawText(canvas, tl('C = {0} µF\nV_C = {1} V', [fmt(cu, 0), fmt(vc(t), 2)]), Offset(rt - 30, (top + bot) / 2), color: c.good, size: 12,
        weight: FontWeight.w800, anchor: Alignment.centerRight, background: c.background);

    // ---- Graph ----
    final g = Graph(Rect.fromLTWH(40, size.height * 0.46, size.width - 54, size.height * 0.46),
        xMin: 0, xMax: window, yMin: 0, yMax: 12.5);
    g.drawFrame(canvas, c, xLabel: 't (s)', yLabel: tl('volts'));
    const n = 300;
    g.plot(canvas, [for (var k = 0; k <= n; k++) Offset(window * k / n, vc(window * k / n))], strokePaint(c.good, 2.6));
    g.plot(canvas, [for (var k = 0; k <= n; k++) Offset(window * k / n, vr(window * k / n))], strokePaint(c.secondary, 1.8), dashed: true);
    if (tau <= window) {
      final p = g.map(tau, vc(tau));
      drawDashedLine(canvas, Offset(p.dx, g.rect.bottom), p, strokePaint(c.accent, 1.2));
      canvas.drawCircle(p, 4, fillPaint(c.accent));
      drawText(canvas, tl('t = τ: {0} of V', [charging ? '63%' : '37%']), p + const Offset(6, -4), color: c.accent, size: 11,
          weight: FontWeight.w700, anchor: Alignment.bottomLeft, background: c.background);
    }
    final cur = g.map(t, vc(t));
    drawDashedLine(canvas, Offset(cur.dx, g.rect.top), Offset(cur.dx, g.rect.bottom), strokePaint(c.textDim, 1));
    canvas.drawCircle(cur, 5, fillPaint(c.good));
    drawText(canvas, tl('— V_C (capacitor)'), Offset(g.rect.right - 4, g.rect.top + 4), color: c.good, size: 11, weight: FontWeight.w700,
        anchor: Alignment.topRight);
    drawText(canvas, tl('- - V_R (resistor) ∝ current'), Offset(g.rect.right - 4, g.rect.top + 20), color: c.secondary, size: 11,
        weight: FontWeight.w700, anchor: Alignment.topRight);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ───────────────────────── Transistor switch ─────────────────────────

class TransistorLab extends StatefulWidget {
  const TransistorLab({super.key});

  @override
  State<TransistorLab> createState() => _TransistorLabState();
}

/// Simple NPN model: Vbe = 0.7 V, Vce(sat) = 0.2 V, Ic = β·Ib until saturation.
class NpnState {
  NpnState(double vin, double rb, this.beta, double rl, {this.vcc = 12}) {
    ib = math.max(0, (vin - 0.7) / rb);
    icMax = (vcc - 0.2) / rl;
    ic = math.min(beta * ib, icMax);
    vce = vcc - ic * rl;
    region = ib <= 0 ? 'cutoff' : (beta * ib < icMax ? 'active' : 'saturation');
  }
  final double beta, vcc;
  late final double ib, ic, icMax, vce;
  late final String region;
  double get power => vce * ic;
}

class _TransistorLabState extends State<TransistorLab> with SingleTickerProviderStateMixin {
  double vin = 5, rbk = 1, beta = 100, rl = 50;
  late final SimClock clock = SimClock(this);

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    final s = NpnState(vin, rbk * 1000, beta, rl);
    final regionColor = switch (s.region) { 'cutoff' => c.textDim, 'active' => c.accent, _ => c.good };
    return LabLayout(
      // The motor on the collector hums with the collector current: silent in cutoff, partly on in
      // the active region, full speed in saturation.
      sounds: [
        SoundSpec(SoundKind.motor,
            (_) => clock.running ? motorHum(s.ic, s.icMax <= 0 ? 1 : s.icMax, low: 60, high: 300) : SoundFrame.silent),
      ],
      canvas: CanvasBox(painter: _TransistorPainter(vin, rbk, beta, rl, clock, c)),
      readouts: [
        Readout(tl('Region'), tl(s.region.toUpperCase()), color: regionColor),
        Readout(tl('Base current I_B'), fmtAmps(s.ib), color: c.secondary),
        Readout(tl('Collector current I_C'), fmtAmps(s.ic), color: c.accent),
        Readout('V_CE', fmt(s.vce, 2), unit: 'V'),
        Readout(tl('Power inside transistor'), fmt(s.power, 2), unit: 'W', color: s.power > 0.6 ? c.danger : c.good),
      ],
      controls: [
        ParamSlider(symbol: 'V_in', label: tl('Input voltage (e.g. an Arduino pin)'), value: vin, min: 0, max: 5, unit: 'V',
            decimals: 2, onChanged: (x) => setState(() => vin = x)),
        ParamSlider(symbol: 'R_B', label: tl('Base resistor'), value: rbk, min: 0.1, max: 100, unit: 'kΩ', decimals: 1,
            color: c.secondary, onChanged: (x) => setState(() => rbk = x)),
        ParamSlider(symbol: 'β', label: tl('Current gain (h_FE, from the datasheet)'), value: beta, min: 20, max: 300, decimals: 0,
            color: c.accent, onChanged: (x) => setState(() => beta = x)),
        ParamSlider(symbol: 'R_L', label: tl('Load resistance (lamp / motor)'), value: rl, min: 10, max: 500, unit: 'Ω', decimals: 0,
            color: c.good, onChanged: (x) => setState(() => rl = x)),
      ],
    );
  }
}

class _TransistorPainter extends CustomPainter {
  _TransistorPainter(this.vin, this.rbk, this.beta, this.rl, this.clock, this.c) : super(repaint: clock);
  final double vin, rbk, beta, rl;
  final SimClock clock;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final s = NpnState(vin, rbk * 1000, beta, rl);
    final t = clock.time;
    final cx = size.width * 0.34, by = size.height * 0.56, top = 40.0, bot = size.height - 30;
    final (base, col, emi) = drawNpn(canvas, Offset(cx, by), c.text);

    // Input side: source → R_B → base.
    final src = Offset(30, by);
    drawTerminal(canvas, src, c);
    drawText(canvas, tl('V_in\n{0} V', [fmt(vin, 2)]), src + const Offset(0, 10), color: c.primary, size: 11, weight: FontWeight.w800,
        anchor: Alignment.topCenter);
    drawResistor(canvas, src + const Offset(5, 0), base, c.text, c.secondary);
    drawText(canvas, 'R_B ${fmt(rbk, 1)} kΩ', Offset((src.dx + base.dx) / 2, by - 16), color: c.secondary, size: 11,
        weight: FontWeight.w800, anchor: Alignment.bottomCenter);

    // Output side: +12 V → load → collector; emitter → ground.
    final rail = Offset(col.dx, top);
    canvas.drawLine(rail - const Offset(18, 0), rail + const Offset(18, 0), strokePaint(c.danger, 3));
    drawText(canvas, '+12 V', rail + const Offset(22, 0), color: c.danger, size: 12, weight: FontWeight.w800, anchor: Alignment.centerLeft);
    drawLamp(canvas, rail, col, c.text, c.text, brightness: s.ic / s.icMax);
    drawText(canvas, tl('load {0} Ω', [fmt(rl, 0)]), Offset(col.dx + 30, (rail.dy + col.dy) / 2), color: c.good, size: 11,
        weight: FontWeight.w800, anchor: Alignment.centerLeft);
    final gnd = Offset(emi.dx, bot - 16);
    drawWire(canvas, [emi, gnd], c.text);
    drawGround(canvas, gnd, c.text);
    drawText(canvas, 'B', base + const Offset(4, -14), color: c.textDim, size: 10);
    drawText(canvas, 'C', col + const Offset(6, 4), color: c.textDim, size: 10);
    drawText(canvas, 'E', emi + const Offset(6, -14), color: c.textDim, size: 10);

    drawCurrentDots(canvas, [src, base, Offset(cx - 7, by), emi, gnd], dotSpeed(s.ib, 1.2), t, c.secondary, radius: 2.6);
    drawCurrentDots(canvas, [rail, col, Offset(cx + 12, by), emi, gnd], dotSpeed(s.ic, 1.2), t, c.accent);

    // I_C vs V_in graph with regions.
    final g = Graph(Rect.fromLTWH(size.width * 0.6, 34, size.width * 0.37, size.height - 70),
        xMin: 0, xMax: 5, yMin: 0, yMax: math.max(0.05, s.icMax * 1.2) * 1000);
    final vSat = 0.7 + s.icMax * rbk * 1000 / beta;
    canvas.drawRect(Rect.fromLTRB(g.rect.left, g.rect.top, g.map(0.7, 0).dx, g.rect.bottom), fillPaint(c.textDim.withValues(alpha: 0.12)));
    if (vSat < 5) {
      canvas.drawRect(Rect.fromLTRB(g.map(vSat, 0).dx, g.rect.top, g.rect.right, g.rect.bottom), fillPaint(c.good.withValues(alpha: 0.12)));
    }
    g.drawFrame(canvas, c, xLabel: tl('V_in (V)'), yLabel: tl('I_C (mA)'));
    g.plot(canvas, [for (var k = 0; k <= 200; k++) Offset(5 * k / 200, NpnState(5 * k / 200, rbk * 1000, beta, rl).ic * 1000)],
        strokePaint(c.accent, 2.6));
    canvas.drawCircle(g.map(vin, s.ic * 1000), 6, fillPaint(c.accent));
    drawText(canvas, tl('off'), Offset(g.map(0.35, 0).dx, g.rect.bottom - 4), color: c.textDim, size: 10, anchor: Alignment.bottomCenter);
    if (vSat < 4.6) {
      drawText(canvas, tl('saturated (fully on)'), Offset(g.rect.right - 4, g.rect.bottom - 4), color: c.good, size: 10,
          weight: FontWeight.w700, anchor: Alignment.bottomRight);
    }
    final msg = switch (s.region) {
      'cutoff' => tl('CUTOFF: V_in < 0.7 V, no base current → switch OFF'),
      'active' => tl('ACTIVE: I_C = β·I_B (amplifier, gets hot)'),
      _ => tl('SATURATION: switch fully ON'),
    };
    drawText(canvas, msg, const Offset(10, 8), color: s.region == 'saturation' ? c.good : (s.region == 'active' ? c.accent : c.textDim),
        size: 13, weight: FontWeight.w800);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ───────────────────────────── PWM ─────────────────────────────

class PwmLab extends StatefulWidget {
  const PwmLab({super.key});

  @override
  State<PwmLab> createState() => _PwmLabState();
}

class _PwmLabState extends State<PwmLab> with SingleTickerProviderStateMixin {
  double duty = 40, freq = 490, vs = 12;
  late final SimClock clock = SimClock(this);

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = VizColors.of(context);
    return LabLayout(
      // The real sound of PWM: the switching itself is a square wave at f (this is the whine you hear from
      // motors driven at audible PWM frequencies). The motor hum underneath follows the average voltage.
      sounds: [
        SoundSpec(SoundKind.square, (_) => duty <= 0 || duty >= 100 ? SoundFrame.silent : SoundFrame(freq, 0.7)),
        SoundSpec(SoundKind.motor, (_) => motorHum(duty / 100 * vs, 12, low: 55, high: 260)),
      ],
      canvas: CanvasBox(painter: _PwmPainter(duty, freq, vs, clock, c)),
      readouts: [
        Readout(tl('Average voltage D × V'), fmt(duty / 100 * vs, 2), unit: 'V', color: c.accent),
        Readout(tl('analogWrite(pin, …)'), '${(duty / 100 * 255).round()}', color: c.primary),
        Readout(tl('Period T = 1/f'), fmt(1000 / freq, 2), unit: 'ms'),
        Readout(tl('ON time per period'), fmt(duty / 100 * 1000 / freq, 2), unit: 'ms'),
      ],
      controls: [
        ParamSlider(symbol: 'D', label: tl('Duty cycle (% of time ON)'), value: duty, min: 0, max: 100, unit: '%', decimals: 0,
            color: c.accent, onChanged: (x) => setState(() => duty = x)),
        ParamSlider(symbol: 'f', label: tl('PWM frequency (try very low values!)'), value: freq, min: 1, max: 1000, unit: 'Hz',
            decimals: 0, onChanged: (x) => setState(() => freq = x)),
        ParamSlider(symbol: 'V', label: tl('Supply voltage'), value: vs, min: 3, max: 12, unit: 'V',
            color: c.danger, onChanged: (x) => setState(() => vs = x)),
      ],
    );
  }
}

class _PwmPainter extends CustomPainter {
  _PwmPainter(this.duty, this.freq, this.vs, this.clock, this.c) : super(repaint: clock);
  final double duty, freq, vs;
  final SimClock clock;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final d = duty / 100;
    final periodMs = 1000 / freq;
    final g = Graph(Rect.fromLTWH(40, 30, size.width - 54, size.height * 0.48), xMin: 0, xMax: 3 * periodMs, yMin: 0, yMax: 13);
    g.drawFrame(canvas, c, xLabel: tl('t (ms)'), yLabel: tl('volts'));
    final pts = <Offset>[];
    for (var k = 0; k < 3; k++) {
      final t0 = k * periodMs, t1 = t0 + d * periodMs;
      pts.addAll([Offset(t0, 0), Offset(t0, d > 0 ? vs : 0), Offset(t1, d > 0 ? vs : 0), Offset(t1, 0), Offset(t0 + periodMs, 0)]);
    }
    g.plot(canvas, pts, strokePaint(c.primary, 2.4));
    g.plot(canvas, [Offset(0, d * vs), Offset(3 * periodMs, d * vs)], strokePaint(c.accent, 2), dashed: true);
    drawText(canvas, tl('average = {0} V', [fmt(d * vs, 2)]), g.map(3 * periodMs, d * vs) + const Offset(-4, -4), color: c.accent,
        size: 12, weight: FontWeight.w800, anchor: Alignment.bottomRight, background: c.background);
    final a = g.map(0, vs), b = g.map(d * periodMs, vs);
    if (d > 0.08) {
      drawArrow(canvas, Offset((a.dx + b.dx) / 2, a.dy - 10), Offset(a.dx, a.dy - 10), c.good, width: 1.4, head: 6);
      drawArrow(canvas, Offset((a.dx + b.dx) / 2, a.dy - 10), Offset(b.dx, a.dy - 10), c.good, width: 1.4, head: 6);
      drawText(canvas, 'ON', Offset((a.dx + b.dx) / 2, a.dy - 14), color: c.good, size: 10, weight: FontWeight.w800,
          anchor: Alignment.bottomCenter);
    }

    // LED: below ~40 Hz you can see it blink; above, it looks dimmed.
    final t = clock.time;
    final blinkVisible = freq < 40;
    final ledOn = blinkVisible ? ((t * freq) % 1) < d : true;
    final ledBrightness = blinkVisible ? (ledOn ? 1.0 : 0.0) : d;
    final y = size.height * 0.8;
    final ledA = Offset(size.width * 0.12, y), ledB = Offset(size.width * 0.3, y);
    drawLed(canvas, ledA, ledB, c.text, c.text, brightness: ledBrightness, light: c.danger);
    drawText(canvas, blinkVisible ? tl('LED: blinking (f too low)') : tl('LED: looks {0}% bright', [fmt(duty, 0)]),
        Offset((ledA.dx + ledB.dx) / 2, y + 28), color: c.textDim, size: 11, anchor: Alignment.topCenter);

    // Motor: speed roughly proportional to average voltage.
    final mc = Offset(size.width * 0.62, y);
    const rpmMax = 1.5; // revolutions per second at 12 V for the animation
    final angle = t * 2 * math.pi * rpmMax * d * vs / 12;
    canvas.drawCircle(mc, 30, fillPaint(c.grid));
    canvas.drawCircle(mc, 30, strokePaint(c.text, 2));
    for (var k = 0; k < 4; k++) {
      final dir = Offset.fromDirection(angle + k * math.pi / 2, 26);
      canvas.drawLine(mc, mc + dir, strokePaint(k == 0 ? c.accent : c.textDim, k == 0 ? 3 : 1.5));
    }
    canvas.drawCircle(mc, 5, fillPaint(c.text));
    drawText(canvas, tl('motor speed ≈ {0}% of max', [fmt(d * vs / 12 * 100, 0)]), mc + const Offset(42, 0), color: c.textDim, size: 11,
        anchor: Alignment.centerLeft);
    drawText(canvas, tl('PWM switches fully ON/OFF very fast. The device "feels" the average.'), const Offset(10, 8),
        color: c.text, size: 12, weight: FontWeight.w700);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
