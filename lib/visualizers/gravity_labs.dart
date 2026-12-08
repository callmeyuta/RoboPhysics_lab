import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/sound.dart';
import '../widgets/controls.dart';
import 'common.dart';
import 'view3d.dart';
import '../l10n/tr.dart';

/// A planet orbiting a star, in scaled units (GM and distances of order 1).
/// With [einstein] on, gravity gets the general-relativity correction
///   a = −GM/r² · (1 + 3h²/(c²r²)),  h = r × v,
/// which makes the orbit's long axis slowly turn (perihelion precession). [c] is set very low to exaggerate it.
class OrbitRun {
  OrbitRun({required this.gm, required this.r0, required this.v0, this.einstein = false, this.c = 5}) {
    vCirc = math.sqrt(gm / r0);
    vEsc = math.sqrt(2 * gm / r0);
    energy = v0 * v0 / 2 - gm / r0;
    final bound = energy < 0;
    if (bound) {
      final a = -gm / (2 * energy);
      period = 2 * math.pi * math.sqrt(a * a * a / gm);
    }
    final tMax = bound ? math.min(period! * (einstein ? 6 : 2.2), 80.0) : 40.0;
    const dt = 0.002;
    var x = r0, y = 0.0, vx = 0.0, vy = v0;
    final h = r0 * v0;
    (double, double) acc(double x, double y) {
      final r2 = x * x + y * y, r = math.sqrt(r2);
      var k = -gm / (r2 * r);
      if (einstein) k *= 1 + 3 * h * h / (c * c * r2);
      return (k * x, k * y);
    }

    var (ax, ay) = acc(x, y);
    var lastR = r0, falling = false;
    for (var i = 0; i * dt <= tMax; i++) {
      final r = math.sqrt(x * x + y * y);
      if (i % 10 == 0) samples.add((i * dt, Offset(x, y), math.sqrt(vx * vx + vy * vy)));
      if (r < 0.12) {
        crashed = true;
        break;
      }
      if (r > 14) {
        escaped = true;
        break;
      }
      // Closest approach (periapsis): r stops falling and starts rising.
      if (falling && r > lastR) periapses.add(math.atan2(y, x));
      falling = r < lastR;
      lastR = r;
      // Velocity Verlet: keeps the energy of an orbit from drifting.
      vx += ax * dt / 2;
      vy += ay * dt / 2;
      x += vx * dt;
      y += vy * dt;
      (ax, ay) = acc(x, y);
      vx += ax * dt / 2;
      vy += ay * dt / 2;
    }
  }

  final double gm, r0, v0, c;
  final bool einstein;
  late final double vCirc, vEsc, energy;
  double? period;
  bool crashed = false, escaped = false;
  final samples = <(double t, Offset pos, double speed)>[];
  final periapses = <double>[];

  double get duration => samples.last.$1;

  String get kind {
    if (crashed) return tl('falls into the star');
    if (energy >= 0) return tl('escapes (open path)');
    if ((v0 - vCirc).abs() / vCirc < 0.02) return tl('circle');
    return tl('ellipse');
  }

  /// How far the closest-approach point turns per orbit (degrees). Zero for pure Newtonian gravity.
  double? get precessionDeg {
    if (periapses.length < 2) return null;
    var d = periapses[1] - periapses[0];
    d = math.atan2(math.sin(d), math.cos(d));
    return rad2deg(d);
  }

  (double, Offset, double) at(double t) {
    final i = ((t % (duration + 0.8)) / 0.02).floor().clamp(0, samples.length - 1);
    return samples[i];
  }
}

// ─────────────────────────── Newton: orbits seen from above ───────────────────────────

class OrbitLab extends StatefulWidget {
  const OrbitLab({super.key});

  @override
  State<OrbitLab> createState() => _OrbitLabState();
}

class _OrbitLabState extends State<OrbitLab> with SingleTickerProviderStateMixin {
  double gm = 1.5, r0 = 2.5, v0 = 0.6;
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
    final run = OrbitRun(gm: gm, r0: r0, v0: v0);
    return LabLayout(
      // A tone that rises as the planet speeds up near the star (Kepler's second law, by ear).
      sounds: [
        SoundSpec(SoundKind.tone,
            (_) => clock.running ? SoundFrame(180 + 260 * run.at(clock.time).$3, 0.35) : SoundFrame.silent),
      ],
      canvas: CanvasBox(aspectRatio: 4 / 3, painter: _OrbitPainter(run, clock, c)),
      toolbar: Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
        PlaybackBar(clock: clock),
        OutlinedButton(onPressed: () => _update(() => v0 = run.vCirc), child: Text(tl('Circular speed'))),
        OutlinedButton(onPressed: () => _update(() => v0 = math.min(2.5, run.vEsc)), child: Text(tl('Escape speed'))),
      ]),
      readouts: [
        Readout(tl('Orbit'), run.kind, color: run.energy < 0 ? c.good : c.danger),
        Readout(tl('Circular speed √(GM/r)'), fmt(run.vCirc, 2), color: c.primary),
        Readout(tl('Escape speed √(2GM/r)'), fmt(run.vEsc, 2), color: c.danger),
        Readout(tl('Period (Kepler)'), run.period == null ? '—' : fmt(run.period!, 1), unit: run.period == null ? '' : 's',
            color: c.accent),
      ],
      controls: [
        ParamSlider(symbol: 'v₀', label: tl('Sideways launch speed'), value: v0, min: 0.1, max: 2.5, decimals: 2,
            color: c.accent, onChanged: (v) => _update(() => v0 = v)),
        ParamSlider(symbol: 'r₀', label: tl('Starting distance from the star'), value: r0, min: 1, max: 4, decimals: 2,
            onChanged: (v) => _update(() => r0 = v)),
        ParamSlider(symbol: 'GM', label: tl('Star mass (× G)'), value: gm, min: 0.5, max: 3, decimals: 2,
            color: c.secondary, onChanged: (v) => _update(() => gm = v)),
      ],
    );
  }
}

class _OrbitPainter extends CustomPainter {
  _OrbitPainter(this.run, this.clock, this.c) : super(repaint: clock);
  final OrbitRun run;
  final SimClock clock;
  final VizColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final vp = WorldView.fit(size, const Rect.fromLTRB(-5, -4, 5, 4), padding: 6);
    drawWorldGrid(canvas, size, vp, c, unit: '');
    final star = vp.toPx(0, 0);
    canvas.drawCircle(star, 10 + 5 * run.gm, fillPaint(c.accent.withValues(alpha: 0.25)));
    canvas.drawCircle(star, 6 + 3 * run.gm, fillPaint(c.accent));

    final (t, pos, _) = run.at(clock.time);
    final full = Path(), done = Path();
    for (final (i, s) in run.samples.indexed) {
      final q = vp.p(s.$2);
      i == 0 ? full.moveTo(q.dx, q.dy) : full.lineTo(q.dx, q.dy);
      if (s.$1 <= t) i == 0 ? done.moveTo(q.dx, q.dy) : done.lineTo(q.dx, q.dy);
    }
    drawDashedPath(canvas, full, strokePaint(c.primary.withValues(alpha: 0.35), 1.2));
    canvas.drawPath(done, strokePaint(c.primary, 2.2));

    final planet = vp.p(pos);
    // Gravity arrow: always points at the star, longer when closer (1/r²).
    final r = pos.distance;
    final gLen = math.min(70.0, 40 * run.gm / (r * r));
    drawArrow(canvas, planet, planet + (star - planet) / (star - planet).distance * gLen, c.danger, width: 2);
    canvas.drawCircle(planet, 8, fillPaint(c.primary));
    drawText(canvas, tl('gravity'), planet + (star - planet) / (star - planet).distance * (gLen + 12), color: c.danger, size: 10,
        anchor: Alignment.center);
    drawText(canvas, tl('Seen from above. Space is silent, so this lab has no sound.'), Offset(10, size.height - 8),
        color: c.textDim, size: 10, anchor: Alignment.bottomLeft);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ─────────────────────────── Einstein: the gravity well in 3D ───────────────────────────

class GravityWellLab extends StatefulWidget {
  const GravityWellLab({super.key});

  @override
  State<GravityWellLab> createState() => _GravityWellLabState();
}

class _GravityWellLabState extends State<GravityWellLab> with SingleTickerProviderStateMixin {
  double gm = 1.5, r0 = 2.5, v0 = 0.65;
  bool einstein = true;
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
    final run = OrbitRun(gm: gm, r0: r0, v0: v0, einstein: einstein);
    final prec = run.precessionDeg;
    return LabLayout(
      // A tone that rises as the planet speeds up near the star (Kepler's second law, by ear).
      sounds: [
        SoundSpec(SoundKind.tone,
            (_) => clock.running ? SoundFrame(180 + 260 * run.at(clock.time).$3, 0.35) : SoundFrame.silent),
      ],
      canvas: Orbit3DBox(
        semanticLabel: tl('A planet orbiting a star, drawn on a stretched rubber sheet that dips into a well around the star. From above the orbit looks flat; from the side you see how deep the well is.'),
        painter: (view) => _WellPainter(run, view, clock, c),
      ),
      toolbar: Row(children: [PlaybackBar(clock: clock)]),
      readouts: [
        Readout(tl('Orbit'), run.kind, color: run.energy < 0 ? c.good : c.danger),
        Readout(tl('Turn of the orbit per lap'), prec == null ? '—' : '${fmt(prec, 1)}°', color: c.accent),
        Readout(tl('Circular speed'), fmt(run.vCirc, 2), color: c.primary),
        Readout(tl('Escape speed'), fmt(run.vEsc, 2), color: c.danger),
      ],
      controls: [
        ToggleRow(
          label: tl('Einstein\'s correction (hugely exaggerated)'),
          subtitle: tl('Newton: the ellipse stays put. Einstein: the ellipse slowly turns, like Mercury\'s orbit does.'),
          value: einstein,
          onChanged: (v) => _update(() => einstein = v),
        ),
        ParamSlider(symbol: 'v₀', label: tl('Sideways launch speed'), value: v0, min: 0.2, max: 1.4, decimals: 2,
            color: c.accent, onChanged: (v) => _update(() => v0 = v)),
        ParamSlider(symbol: 'r₀', label: tl('Starting distance'), value: r0, min: 1.2, max: 3.5, decimals: 2,
            onChanged: (v) => _update(() => r0 = v)),
        ParamSlider(symbol: 'GM', label: tl('Star mass (× G): a deeper well'), value: gm, min: 0.5, max: 3, decimals: 2,
            color: c.secondary, onChanged: (v) => _update(() => gm = v)),
      ],
    );
  }
}

class _WellPainter extends CustomPainter {
  _WellPainter(this.run, this.view, this.clock, this.c) : super(repaint: clock);
  final OrbitRun run;
  final View3D view;
  final SimClock clock;
  final VizColors c;

  static const rMax = 4.5, soft = 0.35, depthScale = 0.55;

  /// Height of the sheet: the Newtonian potential Φ = −GM/r, softened near the centre and scaled for display.
  double z(double r) => -depthScale * run.gm / math.sqrt(r * r + soft * soft);

  Vec3 onSheet(Offset p) => Vec3(p.dx, p.dy, z(p.distance));

  @override
  void paint(Canvas canvas, Size size) {
    final pr = Projector(view, size, center: Vec3(0, 0, (z(rMax) + z(0)) / 2), radius: rMax);

    // The sheet: rings (equal distance) and spokes (directions).
    for (var r = 0.25; r <= rMax + 1e-6; r += 0.25) {
      final ring = [for (var a = 0; a <= 72; a++) Vec3(r * math.cos(a * math.pi / 36), r * math.sin(a * math.pi / 36), z(r))];
      final major = (r * 4).round() % 4 == 0;
      canvas.drawPath(pr.polyline(ring), strokePaint(c.gridStrong.withValues(alpha: major ? 0.9 : 0.45), major ? 1.1 : 0.7));
    }
    for (var k = 0; k < 24; k++) {
      final a = k * math.pi / 12;
      final spoke = [for (var r = 0.0; r <= rMax; r += 0.1) Vec3(r * math.cos(a), r * math.sin(a), z(r))];
      canvas.drawPath(pr.polyline(spoke), strokePaint(c.gridStrong.withValues(alpha: 0.55), 0.8));
    }

    // The star at the bottom of the well.
    final starPx = pr.p(Vec3(0, 0, z(0)));
    canvas.drawCircle(starPx, 9 + 3 * run.gm, fillPaint(c.accent.withValues(alpha: 0.3)));
    canvas.drawCircle(starPx, 5 + 2 * run.gm, fillPaint(c.accent));

    // The orbit, drawn on the sheet.
    final (t, pos, _) = run.at(clock.time);
    final done = [for (final s in run.samples) if (s.$1 <= t && s.$2.distance <= rMax) onSheet(s.$2)];
    final all = [for (final s in run.samples) if (s.$2.distance <= rMax) onSheet(s.$2)];
    canvas.drawPath(pr.polyline(all), strokePaint(c.primary.withValues(alpha: 0.3), 1.2));
    if (done.length > 1) canvas.drawPath(pr.polyline(done), strokePaint(c.primary, 2.4));
    if (pos.distance <= rMax) {
      canvas.drawCircle(pr.p(onSheet(pos)), 7, fillPaint(c.primary));
      // A drop line from the planet to the flat plane shows its depth in the well.
      drawDashedLine(canvas, pr.p(onSheet(pos)), pr.p(Vec3(pos.dx, pos.dy, 0)), strokePaint(c.textDim, 1));
    }

    // Periapsis markers: where the planet came closest each lap (they turn with Einstein's correction).
    for (final a in run.periapses) {
      final rp = run.samples.map((s) => s.$2.distance).reduce(math.min);
      canvas.drawCircle(pr.p(onSheet(Offset(rp * math.cos(a), rp * math.sin(a)))), 3.5, fillPaint(c.danger));
    }
    drawText(canvas, tl('red dots: closest approach each lap'), Offset(10, size.height - 8), color: c.danger, size: 10,
        anchor: Alignment.bottomLeft);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
