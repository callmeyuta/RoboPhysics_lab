import 'dart:math' as math;

import '../builders.dart';
import '../question.dart';

const _g = 9.81;

final physicsQuestions = <PracticeTemplate>[
  // ───────────────────────────── Speed ─────────────────────────────
  PracticeTemplate('speed.calc', 'speed', PracticeKind.calculation, (r) {
    final d = r.between(60, 400, 20), t = r.between(8, 40, 2), v = d / t;
    return numberQuestion(
      prompt: px('A robot drives {0} m in {1} s at a steady speed. What is its speed?', [num2(d), num2(t)]),
      answer: v,
      unit: 'm/s',
      formula: Formula(r'v = \dfrac{d}{t}', const Quantity('v', 'm/s'), const [Quantity('d', 'm'), Quantity('t', 's')], (x) => x[0] / x[1],
          example: [d, t]),
      mistakes: [
        Mistake(t / d, px(r'You divided time by distance. Speed is distance ÷ time: $v = d/t$.')),
        Mistake(d * t, px(r'You multiplied. Speed is distance **divided** by time: $v = d/t$.')),
      ],
      solution: steps([
        px('Speed = distance ÷ time.'),
        tex(r'v = \dfrac{#0\ \text{m}}{#1\ \text{s}} = #2\ \text{m/s}', [d, t, v])
      ]),
    );
  }),
  PracticeTemplate('speed.convert', 'speed', PracticeKind.calculation, (r) {
    final v = r.pick([2.0, 3.0, 4.0, 5.0, 8.0, 10.0, 12.0, 15.0, 20.0, 25.0]);
    return numberQuestion(
      prompt: px('A delivery robot moves at {0} m/s. What is that in km/h?', [num2(v)]),
      answer: v * 3.6,
      unit: 'km/h',
      formula: Formula(r'v_\text{km/h} = 3.6\, v_\text{m/s}', const Quantity(r'v_\text{km/h}', 'km/h'),
          const [Quantity(r'v_\text{m/s}', 'm/s')], (x) => 3.6 * x[0],
          example: [v]),
      mistakes: [
        Mistake(v / 3.6, px('You divided by 3.6. Going from m/s to km/h the number gets **bigger**: multiply by 3.6.')),
        Mistake(v * 60, px('An hour has 3600 seconds, not 60. And a kilometre is 1000 m. So multiply by 3600 ÷ 1000 = 3.6.')),
        Mistake(v * 3600, px('That is metres per hour. Divide by 1000 to turn metres into kilometres.')),
      ],
      solution: steps([
        px('In one hour (3600 s) the robot covers 3600 times as many metres; a kilometre is 1000 m.'),
        tex(r'#0\ \text{m/s} \times \dfrac{3600}{1000} = #0 \times 3.6 = #1\ \text{km/h}', [v, v * 3.6]),
      ]),
    );
  }),
  PracticeTemplate('speed.graph', 'speed', PracticeKind.graph, (r) {
    final v = r.between(2, 5, 1);
    return graphChangeQuestion(
      r,
      prompt: px(
          "The graph shows a robot's distance against time. If the robot drove **twice as fast**, which graph would you see? (Dashed: before.)"),
      xLabel: px('time'),
      yLabel: px('distance'),
      before: Curve.fn((t) => v * t, 10),
      options: [
        (Curve.fn((t) => 2 * v * t, 10), px('Twice the speed covers twice the distance every second, so the line is twice as steep.')),
        (
          Curve.fn((t) => v * t + 3 * v, 10),
          px("This line starts further along but has the same slope, so the same speed. A head start isn't a speed.")
        ),
        (Curve.fn((t) => v * t / 2, 10), px('A gentler slope means fewer metres each second: slower, not faster.')),
        (
          Curve.fn((t) => 0.2 * v * t * t, 10),
          px('A curve that gets steeper means the speed keeps growing. A steady speed gives a straight line.')
        ),
      ],
      solution: px(
          'On a distance–time graph the slope is the speed. Double the speed and the slope doubles; it stays a straight line from the origin.'),
    );
  }),
  PracticeTemplate(
      'speed.flat',
      'speed',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px('Part of a distance–time graph is a **flat** (horizontal) line. What is the robot doing then?'),
            correct: Choice(px('Standing still'), why: px("The distance isn't changing, so the slope, which is the speed, is zero.")),
            wrong: [
              Choice(px('Moving at a steady speed'), why: px('A steady speed gives a sloping straight line. A flat line has zero slope.')),
              Choice(px('Speeding up'), why: px('Speeding up gives a curve that gets steeper and steeper.')),
              Choice(px('Driving backwards'),
                  why: px('Driving back towards the start makes the distance go down: the line slopes downwards.')),
            ],
            solution: px('Slope of a distance–time graph = speed. Flat line → slope 0 → speed 0.'),
          )),

  // ───────────────────────────── Torque ─────────────────────────────
  PracticeTemplate('torque.calc', 'torque', PracticeKind.calculation, (r) {
    final len = r.between(0.2, 1.2, 0.1), f = r.between(10, 80, 5), phi = r.pick([30.0, 45.0, 60.0]);
    final tau = len * f * math.sin(deg(phi));
    return numberQuestion(
      prompt: px('You push on a spanner {0} m from the bolt with {1} N, at {2}° to the spanner. What torque do you make?',
          [num2(len), num2(f), num2(phi)]),
      answer: tau,
      unit: 'N·m',
      formula: Formula(r'\tau = r F \sin\varphi', const Quantity(r'\tau', 'N·m'),
          const [Quantity('r', 'm'), Quantity('F', 'N'), Quantity(r'\varphi', '°')], (x) => x[0] * x[1] * math.sin(deg(x[2])),
          example: [len, f, phi]),
      mistakes: [
        Mistake(len * f,
            px(r'You used the whole force. Only the part **perpendicular** to the spanner turns the bolt: multiply by $\sin\varphi$.')),
        Mistake(len * f * math.cos(deg(phi)),
            px(r'$\cos\varphi$ gives the part of the force along the spanner, which pulls but does not turn. Use $\sin\varphi$.')),
        Mistake(len * f * math.sin(phi), px('Your calculator was in radians. Switch it to degrees (DEG) and try again.')),
      ],
      solution: steps([
        tex(r'\tau = r\,F\,\sin\varphi'),
        tex(r'\tau = #0 \times #1 \times \sin #2^\circ = #3\ \text{N}\cdot\text{m}', [len, f, phi, tau]),
      ]),
    );
  }),
  PracticeTemplate(
      'torque.door',
      'torque',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px('Why is a door handle put far from the hinges?'),
            correct: Choice(px('A longer lever arm gives more torque for the same push'),
                why: px(r'$\tau = rF$: doubling $r$ doubles the turning effect, so you need less force.')),
            wrong: [
              Choice(px('It reduces the friction in the hinges'),
                  why: px("The handle's position doesn't change hinge friction; it changes the lever arm.")),
              Choice(px('The door is lighter at that edge'),
                  why: px('The door weighs the same; what matters is how far from the hinge you push.')),
              Choice(px('It makes the force smaller'),
                  why: px('You choose the force. Being far away means a smaller force is **enough**, because the torque is bigger.')),
            ],
            solution: px(
                r'Torque $\tau = r F \sin\varphi$. The bigger the distance $r$ from the pivot, the less force you need for the same torque.'),
          )),
  PracticeTemplate('torque.graph', 'torque', PracticeKind.graph, (r) {
    final f = r.between(2, 4, 1);
    return graphChangeQuestion(
      r,
      prompt: px(
          'The graph shows torque against the push angle φ (0° to 180°) for one spanner. Which graph shows a spanner **twice as long**, with the same force?'),
      xLabel: 'φ',
      yLabel: 'τ',
      before: Curve.fn((x) => f * math.sin(deg(x)), 180),
      options: [
        (
          Curve.fn((x) => 2 * f * math.sin(deg(x)), 180),
          px('Torque is proportional to r, so every point doubles. The best angle is still 90°.')
        ),
        (
          Curve.fn((x) => 4 * f * math.sin(deg(x)), 180),
          px(r'That is 4 times higher. $\tau = rF\sin\varphi$ grows in proportion to $r$, not $r^2$.')
        ),
        (
          Curve.fn((x) => f * math.sin(deg(x)), 180, highlight: true),
          px('A longer spanner does change the torque: τ is proportional to r.')
        ),
        (
          Curve.fn((x) => 2 * f * math.sin(deg(x * 0.75)), 180),
          px('The length scales the torque; it does not move the best angle away from 90°.')
        ),
      ],
      solution: px(r'$\tau = rF\sin\varphi$. Doubling $r$ multiplies every value by 2, and the peak stays at 90°.'),
    );
  }),

  // ───────────────────────────── Constant acceleration ─────────────────────────────
  PracticeTemplate('kinematics.v', 'kinematics', PracticeKind.calculation, (r) {
    final u = r.between(0, 10, 1), a = r.between(0.5, 4, 0.5), t = r.between(2, 10, 1), v = u + a * t;
    return numberQuestion(
      prompt: px('A robot cart moving at {0} m/s speeds up at {1} m/s² for {2} s. How fast is it going now?', [num2(u), num2(a), num2(t)]),
      answer: v,
      unit: 'm/s',
      formula: Formula(r'v = u + a t', const Quantity('v', 'm/s'), const [Quantity('u', 'm/s'), Quantity('a', 'm/s²'), Quantity('t', 's')],
          (x) => x[0] + x[1] * x[2],
          example: [u, a, t]),
      mistakes: [
        if (u != 0) Mistake(a * t, px(r'You forgot the speed it already had. $v = u + at$, with $u$ the starting speed.')),
        Mistake(u + a, px(r'Acceleration is "m/s gained **each second**": multiply it by the time, $at$.')),
        Mistake(u + 0.5 * a * t * t, px(r'That formula gives a distance. For the speed use $v = u + at$.')),
      ],
      solution: steps([
        tex(r'v = u + at'),
        tex(r'v = #0 + #1 \times #2 = #3\ \text{m/s}', [u, a, t, v])
      ]),
    );
  }),
  PracticeTemplate('kinematics.s', 'kinematics', PracticeKind.calculation, (r) {
    final a = r.between(1, 4, 0.5), t = r.between(2, 8, 1), s = 0.5 * a * t * t;
    return numberQuestion(
      prompt: px('A robot starts from rest and accelerates at {0} m/s² for {1} s. How far does it travel?', [num2(a), num2(t)]),
      answer: s,
      unit: 'm',
      formula: Formula(r's = \tfrac{1}{2} a t^2', const Quantity('s', 'm'), const [Quantity('a', 'm/s²'), Quantity('t', 's')],
          (x) => 0.5 * x[0] * x[1] * x[1],
          example: [a, t]),
      mistakes: [
        Mistake(a * t * t, px(r"Don't forget the ½: $s = ut + \tfrac12 at^2$.")),
        Mistake(a * t, px(r'$at$ is the final speed, not the distance. The distance is $\tfrac12 at^2$.')),
        Mistake(0.5 * a * t, px(r'Square the time: $s = \tfrac12 a t^2$.')),
      ],
      solution: steps([
        px(r'From rest, $u = 0$:'),
        tex(r's = \tfrac12 a t^2 = \tfrac12 \times #0 \times #1^2 = #2\ \text{m}', [a, t, s]),
      ]),
    );
  }),
  PracticeTemplate('kinematics.graph', 'kinematics', PracticeKind.graph, (r) {
    final u = r.between(1, 3, 1), a = r.between(0.5, 1, 0.5);
    return graphChangeQuestion(
      r,
      prompt: px(
          'The graph shows velocity against time for a cart. Which graph shows the same cart with **twice the acceleration** (same starting speed)?'),
      xLabel: px('time'),
      yLabel: px('velocity'),
      before: Curve.fn((t) => u + a * t, 8),
      options: [
        (Curve.fn((t) => u + 2 * a * t, 8), px('Same starting point, twice the slope: on a v–t graph the slope is the acceleration.')),
        (Curve.fn((t) => 2 * u + a * t, 8), px("This starts twice as fast but has the same slope, so the same acceleration.")),
        (Curve.fn((t) => u + a * t / 2, 8), px('A gentler slope is a smaller acceleration.')),
        (Curve.fn((t) => u + 0.25 * a * t * t, 8), px('A curved v–t line means the acceleration itself keeps changing.')),
      ],
      solution: px(
          'On a velocity–time graph the slope is the acceleration and the starting height is the starting speed. Only the slope changes.'),
    );
  }),
  PracticeTemplate(
      'kinematics.area',
      'kinematics',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px('What does the **area under** a velocity–time graph tell you?'),
            correct: Choice(px('The displacement (distance travelled)'),
                why: px('Area = velocity × time, and metres per second × seconds = metres.')),
            wrong: [
              Choice(px('The acceleration'), why: px('The acceleration is the **slope** of a v–t graph, not the area.')),
              Choice(px('The average speed'), why: px('Average speed is the area divided by the time.')),
              Choice(px('The time taken'), why: px('Time is read off the horizontal axis.')),
            ],
            solution: px('Area under v–t = displacement. Slope of v–t = acceleration.'),
          )),

  // ───────────────────────────── Newton & friction ─────────────────────────────
  PracticeTemplate('newton.calc', 'newton', PracticeKind.calculation, (r) {
    final m = r.between(2, 20, 1), mu = r.pick([0.1, 0.2, 0.3]), push = (mu * m * _g + r.between(5, 40, 5)).roundToDouble();
    final a = (push - mu * m * _g) / m;
    return numberQuestion(
      prompt: px('You push a {0} kg robot with {1} N across a floor where μ = {2} (g = 9.81 m/s²). What is its acceleration?',
          [num2(m), num2(push), num2(mu)]),
      answer: a,
      unit: 'm/s²',
      formula: Formula(
          r'a = \dfrac{F - \mu m g}{m}',
          const Quantity('a', 'm/s²'),
          const [Quantity('F', 'N'), Quantity(r'\mu'), Quantity('m', 'kg'), Quantity('g', 'm/s²', 9.81)],
          (x) => (x[0] - x[1] * x[2] * x[3]) / x[2],
          example: [push, mu, m, _g]),
      mistakes: [
        Mistake(push / m, px(r'You ignored friction. Subtract the friction force $\mu m g$ from your push first.')),
        Mistake((push - mu * m) / m, px(r'Friction is $\mu \times m \times g$. You left out $g$.')),
        Mistake(push - mu * m * _g, px(r'That is the net force in newtons. Divide by the mass: $a = F_\text{net}/m$.')),
      ],
      solution: steps([
        tex(r'F_\text{friction} = \mu m g = #0 \times #1 \times 9.81 = #2\ \text{N}', [mu, m, mu * m * _g]),
        tex(r'F_\text{net} = #0 - #1 = #2\ \text{N}', [push, mu * m * _g, push - mu * m * _g]),
        tex(r'a = \dfrac{F_\text{net}}{m} = \dfrac{#0}{#1} = #2\ \text{m/s}^2', [push - mu * m * _g, m, a]),
      ]),
    );
  }),
  PracticeTemplate(
      'newton.static',
      'newton',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px("You push a heavy box gently and it doesn't move. How big is the friction force?"),
            correct: Choice(px('Exactly as big as your push'),
                why: px('The box stays still, so the net force is zero: static friction matches your push, up to its limit μmg.')),
            wrong: [
              Choice(px('Bigger than your push'),
                  why: px('Then the box would accelerate towards you. Friction only resists; it never wins.')),
              Choice(px('Always equal to μmg'),
                  why: px('μmg is the **most** static friction can give. Below that, friction is only as big as needed.')),
              Choice(px('Zero, because nothing moves'), why: px('Without friction even a gentle push would make it slide.')),
            ],
            solution: px(r'Not moving means $F_\text{net} = 0$, so friction = your push (as long as your push is below $\mu m g$).'),
          )),

  // ───────────────────────────── Projectile ─────────────────────────────
  PracticeTemplate('projectile.range', 'projectile', PracticeKind.calculation, (r) {
    final v = r.between(8, 30, 2), th = r.pick([15.0, 30.0, 45.0, 60.0, 75.0]);
    final range = v * v * math.sin(deg(2 * th)) / _g;
    return numberQuestion(
      prompt: px('A ball is launched from the ground at {0} m/s, {1}° above horizontal (g = 9.81 m/s², no air). How far away does it land?',
          [num2(v), num2(th)]),
      answer: range,
      unit: 'm',
      formula: Formula(
          r'R = \dfrac{v_0^2 \sin 2\theta}{g}',
          const Quantity('R', 'm'),
          const [Quantity('v_0', 'm/s'), Quantity(r'\theta', '°'), Quantity('g', 'm/s²', 9.81)],
          (x) => x[0] * x[0] * math.sin(deg(2 * x[1])) / x[2],
          example: [v, th, _g]),
      mistakes: [
        Mistake(v * math.sin(deg(2 * th)) / _g, px(r'Square the speed: $R = \dfrac{v_0^2 \sin 2\theta}{g}$.')),
        Mistake(v * v * math.sin(deg(th)) / _g, px(r'Use $\sin 2\theta$ (twice the angle), not $\sin\theta$.')),
        Mistake(v * v * math.sin(2 * th) / _g, px('Your calculator was in radians. Switch it to degrees (DEG).')),
        Mistake(
            v * v * math.sin(deg(2 * th)) / (2 * _g), px(r'There is no 2 under $g$ in the range formula: $R = v_0^2 \sin 2\theta / g$.')),
      ],
      solution: steps([
        texBlock(r'R = \dfrac{v_0^2 \sin 2\theta}{g}'),
        tex(r'R = \dfrac{#0^2 \times \sin #1^\circ}{9.81} = #2\ \text{m}', [v, 2 * th, range]),
      ]),
    );
  }),
  PracticeTemplate('projectile.time', 'projectile', PracticeKind.calculation, (r) {
    final v = r.between(10, 30, 2), th = r.pick([30.0, 45.0, 60.0]);
    final t = 2 * v * math.sin(deg(th)) / _g;
    return numberQuestion(
      prompt:
          px('A ball leaves the ground at {0} m/s, {1}° above horizontal. How long is it in the air? (g = 9.81 m/s²)', [num2(v), num2(th)]),
      answer: t,
      unit: 's',
      formula: Formula(
          r'T = \dfrac{2 v_0 \sin\theta}{g}',
          const Quantity('T', 's'),
          const [Quantity('v_0', 'm/s'), Quantity(r'\theta', '°'), Quantity('g', 'm/s²', 9.81)],
          (x) => 2 * x[0] * math.sin(deg(x[1])) / x[2],
          example: [v, th, _g]),
      mistakes: [
        Mistake(t / 2, px('That is only the time to the top. It takes just as long to come down again: double it.')),
        Mistake(2 * v * math.cos(deg(th)) / _g,
            px(r'Gravity acts on the **vertical** part of the speed, $v_0 \sin\theta$, not $v_0\cos\theta$.')),
        Mistake(2 * v / _g, px(r'Only the vertical part of the launch speed matters here: $v_0 \sin\theta$.')),
      ],
      solution: steps([
        px(r'Vertical speed at launch: $v_0\sin\theta$. Gravity takes it to zero at the top in $v_0\sin\theta / g$, and the fall takes the same time.'),
        tex(r'T = \dfrac{2 v_0 \sin\theta}{g} = \dfrac{2 \times #0 \times \sin #1^\circ}{9.81} = #2\ \text{s}', [v, th, t]),
      ]),
    );
  }),
  PracticeTemplate('projectile.graph', 'projectile', PracticeKind.graph, (r) {
    const th = 45.0, v = 10.0;
    double path(double x, double speed) => x * math.tan(deg(th)) - _g * x * x / (2 * speed * speed * math.pow(math.cos(deg(th)), 2));
    final range1 = v * v / _g, range2 = 4 * range1;
    return graphChangeQuestion(
      r,
      prompt: px(
          'The graph shows the path of a ball (height against distance). Which graph shows the ball thrown at **twice the speed**, same angle?'),
      xLabel: px('distance'),
      yLabel: px('height'),
      before: Curve.fn((x) => path(x, v), range1),
      options: [
        (Curve.fn((x) => path(x, 2 * v), range2), px('Range and height both depend on v², so doubling v makes both 4 times bigger.')),
        (
          Curve.fn((x) => 2 * path(x / 2, v), 2 * range1),
          px('Twice as far and twice as high would need v² to double, not v. Both grow with the square of the speed.')
        ),
        (
          Curve.fn((x) => path(x / 4, v), 4 * range1),
          px('Speed raises the height too: the vertical part of the speed is doubled as well.')
        ),
        (Curve.fn((x) => 4 * path(x, v), range1), px("A faster throw doesn't land in the same place: the range grows with v² as well.")),
      ],
      solution: px(
          r'$R = v_0^2\sin 2\theta/g$ and $H = v_0^2\sin^2\theta/(2g)$: both are proportional to $v_0^2$, so doubling $v_0$ scales the whole parabola by 4.'),
    );
  }),
  PracticeTemplate(
      'projectile.top',
      'projectile',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px("At the highest point of a ball's flight (no air resistance), its velocity is…"),
            correct:
                Choice(px('Horizontal only'), why: px('The vertical speed is zero at the top, but the horizontal speed never changes.')),
            wrong: [
              Choice(px('Zero'), why: px('Only the vertical part is zero. The ball is still moving sideways.')),
              Choice(px('Vertical only'), why: px('At the top the vertical part is exactly zero.')),
              Choice(px('At its largest'), why: px('It is at its smallest at the top: the vertical part has gone.')),
            ],
            solution:
                px('Horizontal and vertical motion are independent. Gravity only changes the vertical part, which is zero at the top.'),
          )),

  // ───────────────────────────── Waves ─────────────────────────────
  PracticeTemplate('waves.lambda', 'waves', PracticeKind.calculation, (r) {
    final v = r.pick([340.0, 1500.0, 3.0, 12.0]), f = r.pick([2.0, 5.0, 10.0, 20.0, 50.0, 100.0]), lambda = v / f;
    return numberQuestion(
      prompt: px('A wave travels at {0} m/s with a frequency of {1} Hz. What is its wavelength?', [num2(v), num2(f)]),
      answer: lambda,
      unit: 'm',
      formula: Formula(
          r'\lambda = \dfrac{v}{f}', const Quantity(r'\lambda', 'm'), const [Quantity('v', 'm/s'), Quantity('f', 'Hz')], (x) => x[0] / x[1],
          example: [v, f]),
      mistakes: [
        Mistake(v * f, px(r"$v = f\lambda$, so $\lambda = v / f$: divide, don't multiply.")),
        Mistake(f / v, px(r'Upside down: $\lambda = v / f$.')),
      ],
      solution: steps([
        tex(r'v = f\lambda \Rightarrow \lambda = \dfrac{v}{f}'),
        tex(r'\lambda = \dfrac{#0}{#1} = #2\ \text{m}', [v, f, lambda])
      ]),
    );
  }),
  PracticeTemplate('waves.graph', 'waves', PracticeKind.graph, (r) {
    final amp = r.between(1, 2, 0.5);
    return graphChangeQuestion(
      r,
      prompt: px(
          'The graph shows a wave at one moment (displacement against position). If the **frequency doubles** and the wave speed stays the same, which graph is right?'),
      xLabel: px('position'),
      yLabel: px('displacement'),
      before: Curve.fn((x) => amp * math.sin(2 * math.pi * x / 4), 8),
      options: [
        (
          Curve.fn((x) => amp * math.sin(2 * math.pi * x / 2), 8),
          px(r'Same speed, double frequency → half the wavelength ($\lambda = v/f$): twice as many waves fit.')
        ),
        (
          Curve.fn((x) => amp * math.sin(2 * math.pi * x / 8), 8),
          px(r'That doubles the wavelength. With $\lambda = v/f$ a higher frequency gives a **shorter** wavelength.')
        ),
        (
          Curve.fn((x) => 2 * amp * math.sin(2 * math.pi * x / 4), 8),
          px("That's a bigger amplitude. Frequency doesn't change how tall the wave is.")
        ),
        (
          Curve.fn((x) => amp * math.sin(2 * math.pi * x / 4 + math.pi / 2), 8),
          px("That's the same wave shifted along. Its wavelength hasn't changed.")
        ),
      ],
      solution: px(r'$\lambda = v/f$. With $v$ fixed, doubling $f$ halves $\lambda$. Amplitude is set by the source, not by $f$.'),
    );
  }),
  PracticeTemplate(
      'waves.superpose',
      'waves',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px('Two waves with the same amplitude A meet **in phase** (crest on crest). What is the amplitude where they overlap?'),
            correct: Choice('2A', why: px('In phase, the displacements add: A + A = 2A. This is constructive interference.')),
            wrong: [
              Choice('0', why: px('They cancel only when they meet **out of phase** (crest on trough).')),
              Choice('A', why: px('The two displacements add together; they don\'t stay at A.')),
              Choice('4A',
                  why: px('Amplitudes add (2A). It is the **energy**, which goes with amplitude squared, that becomes 4 times bigger.')),
            ],
            solution: px('Superposition: the total displacement is the sum. In phase → 2A; half a wavelength out of phase → 0.'),
          )),

  // ───────────────────────────── Pendulum ─────────────────────────────
  PracticeTemplate('pendulum.period', 'pendulum', PracticeKind.calculation, (r) {
    final len = r.between(0.2, 2.5, 0.1), t = 2 * math.pi * math.sqrt(len / _g);
    return numberQuestion(
      prompt: px('A pendulum is {0} m long. What is its period for small swings? (g = 9.81 m/s²)', [num2(len)]),
      answer: t,
      unit: 's',
      formula: Formula(r'T = 2\pi\sqrt{\dfrac{L}{g}}', const Quantity('T', 's'), const [Quantity('L', 'm'), Quantity('g', 'm/s²', 9.81)],
          (x) => 2 * math.pi * math.sqrt(x[0] / x[1]),
          example: [len, _g]),
      mistakes: [
        Mistake(2 * math.pi * len / _g, px(r'You forgot the square root: $T = 2\pi\sqrt{L/g}$.')),
        Mistake(2 * math.pi * math.sqrt(_g / len), px(r'It is $L/g$ under the root, not $g/L$: a longer pendulum swings more slowly.')),
        Mistake(math.sqrt(len / _g), px(r"Don't forget the $2\pi$ in front.")),
      ],
      solution: steps([
        tex(r'T = 2\pi\sqrt{\dfrac{L}{g}}'),
        tex(r'T = 2\pi\sqrt{\dfrac{#0}{9.81}} = #1\ \text{s}', [len, t])
      ]),
    );
  }),
  PracticeTemplate(
      'pendulum.mass',
      'pendulum',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px('You swap a pendulum bob for one **twice as heavy**, same length. What happens to the period?'),
            correct: Choice(px('It stays the same'), why: px(r'Mass cancels out: $T = 2\pi\sqrt{L/g}$ has no $m$ in it.')),
            wrong: [
              Choice(px('It doubles'), why: px('A heavier bob is pulled harder but is also harder to speed up; the two effects cancel.')),
              Choice(px('It halves'), why: px('Heavier things do not fall or swing faster (without air resistance).')),
              Choice(px('It grows by √2'), why: px(r'The $\sqrt{\ }$ belongs to the length: $T \propto \sqrt{L}$, not $\sqrt{m}$.')),
            ],
            solution: px(r'$T = 2\pi\sqrt{L/g}$ depends only on the length and on $g$.'),
          )),
  PracticeTemplate(
      'pendulum.graph',
      'pendulum',
      PracticeKind.graph,
      (r) => graphChangeQuestion(
            r,
            prompt: px(
                'The graph shows the period T against length L on Earth. Which graph shows the same pendulums **on the Moon** (g is about 6 times smaller)?'),
            xLabel: 'L',
            yLabel: 'T',
            before: Curve.fn((l) => 2 * math.pi * math.sqrt(l / _g), 2),
            options: [
              (
                Curve.fn((l) => 2 * math.pi * math.sqrt(l / 1.62), 2),
                px(r'Smaller $g$ → slower swing. $T \propto 1/\sqrt{g}$, so every period is about $\sqrt6 \approx 2.5$ times longer.')
              ),
              (
                Curve.fn((l) => 2 * math.pi * math.sqrt(l / _g) / 2.46, 2),
                px('Weaker gravity pulls the bob back more gently, so it swings **more slowly**: a longer period.')
              ),
              (
                Curve.fn((l) => 2 * math.pi * math.sqrt(l / _g) * 6, 2),
                px(r'Too much: $T$ goes with $1/\sqrt{g}$, so 6 times weaker gravity gives $\sqrt6 \approx 2.5$, not 6.')
              ),
              (
                Curve.fn((l) => 2 * math.pi * math.sqrt(2 / _g) * l / 2 * 2.46, 2),
                px(r'The shape stays a square-root curve: $T \propto \sqrt{L}$ on the Moon too.')
              ),
            ],
            solution: px(
                r'$T = 2\pi\sqrt{L/g}$. Dividing $g$ by 6 multiplies every $T$ by $\sqrt6 \approx 2.45$; the curve keeps its square-root shape.'),
          )),

  // ───────────────────────────── Energy ─────────────────────────────
  PracticeTemplate('energy.speed', 'energy', PracticeKind.calculation, (r) {
    final h = r.between(0.5, 20, 0.5), v = math.sqrt(2 * _g * h);
    return numberQuestion(
      prompt:
          px('A cart rolls from rest down a frictionless track that drops {0} m. How fast is it at the bottom? (g = 9.81 m/s²)', [num2(h)]),
      answer: v,
      unit: 'm/s',
      formula: Formula(r'v = \sqrt{2 g h}', const Quantity('v', 'm/s'), const [Quantity('g', 'm/s²', 9.81), Quantity('h', 'm')],
          (x) => math.sqrt(2 * x[0] * x[1]),
          example: [_g, h]),
      mistakes: [
        Mistake(2 * _g * h, px(r'That is $v^2$. Take the square root: $v = \sqrt{2gh}$.')),
        Mistake(math.sqrt(_g * h), px(r'From $mgh = \tfrac12 mv^2$ you get $v^2 = 2gh$. You lost the 2.')),
        Mistake(_g * h, px(r'Set the energies equal: $mgh = \tfrac12 mv^2$, then solve for $v$.')),
      ],
      solution: steps([
        px(r'Potential energy at the top becomes kinetic energy at the bottom: $mgh = \tfrac12 mv^2$ (the mass cancels).'),
        tex(r'v = \sqrt{2gh} = \sqrt{2 \times 9.81 \times #0} = #1\ \text{m/s}', [h, v]),
      ]),
    );
  }),
  PracticeTemplate(
      'energy.friction',
      'energy',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px('With friction, a rolling cart never gets back to its starting height. Where did the missing energy go?'),
            correct: Choice(px('It became heat (and a little sound)'),
                why: px('Friction turns kinetic energy into thermal energy. Energy is conserved; it just changes form.')),
            wrong: [
              Choice(px('It was destroyed'), why: px('Energy is never destroyed, only changed into other forms.')),
              Choice(px('It turned into extra potential energy'), why: px("Then the cart would go **higher**, not lower.")),
              Choice(px('It is stored in the cart\'s mass'),
                  why: px('The mass is unchanged. The energy went into warming the track, wheels and air.')),
            ],
            solution:
                px('Total energy = kinetic + potential + heat stays constant. Friction moves energy into heat, so less is left to climb.'),
          )),
  PracticeTemplate(
      'energy.graph',
      'energy',
      PracticeKind.graph,
      (r) => graphChangeQuestion(
            r,
            prompt: px(
                'The graph shows the kinetic energy of a falling ball against the distance it has fallen. Which graph shows a ball with **twice the mass**?'),
            xLabel: px('distance fallen'),
            yLabel: 'KE',
            before: Curve.fn((h) => _g * h, 5),
            options: [
              (
                Curve.fn((h) => 2 * _g * h, 5),
                px(r'$KE = mgh$: twice the mass gains twice the energy over each metre, so the line is twice as steep.')
              ),
              (Curve.fn((h) => _g * h, 5), px('Both fall at the same **speed**, but the heavier ball carries twice the energy.')),
              (Curve.fn((h) => 4 * _g * h, 5), px(r'$KE$ is proportional to $m$, not $m^2$.')),
              (Curve.fn((h) => 0.4 * _g * h * h, 5), px(r'Energy gained is $mg$ for each metre fallen: a straight line, not a curve.')),
            ],
            solution:
                px(r'Energy gained = potential energy lost = $mgh$. It is proportional to $h$ (straight line) and to $m$ (slope doubles).'),
          )),

  // ───────────────────────────── Gravity & orbits ─────────────────────────────
  PracticeTemplate('gravity.ratio', 'gravity-orbits', PracticeKind.calculation, (r) {
    final k = r.pick([2.0, 3.0, 4.0, 5.0, 10.0]), answer = 1 / (k * k);
    return numberQuestion(
      prompt: px(
          'A satellite moves to {0} times its distance from the centre of the Earth. By what factor does the gravity force on it change? (Write e.g. 0.25 or 1/4.)',
          [num2(k)]),
      answer: answer,
      unit: '×',
      formula: Formula(r'\dfrac{F_\text{new}}{F_\text{old}} = \dfrac{1}{k^2}', const Quantity(r'F_\text{new}/F_\text{old}', '×'),
          const [Quantity('k')], (x) => 1 / (x[0] * x[0]),
          example: [k]),
      mistakes: [
        Mistake(1 / k, px(r'Gravity follows an inverse **square** law: $F \propto 1/r^2$. Square the factor.')),
        Mistake(k * k, px('Further away means **weaker** gravity: divide, don\'t multiply.')),
        Mistake(k, px(r'The force gets weaker with distance, and with the square: $1/k^2$.')),
      ],
      solution: steps([
        tex(r'F = \dfrac{GMm}{r^2} \propto \dfrac{1}{r^2}'),
        tex(r'\dfrac{F_\text{new}}{F_\text{old}} = \dfrac{1}{#0^2} = #1', [k, answer])
      ]),
    );
  }),
  PracticeTemplate('gravity.orbitSpeed', 'gravity-orbits', PracticeKind.calculation, (r) {
    final h = r.pick([400.0, 800.0, 2000.0, 20200.0, 35786.0]);
    const gm = 3.986e14, re = 6371.0;
    final v = math.sqrt(gm / ((re + h) * 1000)) / 1000;
    return numberQuestion(
      prompt: px(
          'A satellite circles {0} km above the ground. Earth: GM = 3.986×10¹⁴ m³/s², radius 6371 km. What is its orbital speed in km/s?',
          [num2(h, 5)]),
      answer: v,
      unit: 'km/s',
      formula: Formula(
          r'v = \sqrt{\dfrac{GM}{R_E + h}}',
          const Quantity('v', 'km/s'),
          const [Quantity('GM', 'm³/s²', 3.986e14), Quantity('R_E', 'km', 6371), Quantity('h', 'km')],
          (x) => math.sqrt(x[0] / ((x[1] + x[2]) * 1000)) / 1000,
          example: [gm, re, h]),
      mistakes: [
        Mistake(math.sqrt(gm / (h * 1000)) / 1000, px("Measure r from Earth's **centre**: add Earth's radius (6371 km) to the height.")),
        Mistake(gm / ((re + h) * 1000) / 1e6, px(r'Take the square root: $v = \sqrt{GM/r}$.')),
        Mistake(math.sqrt(gm / (re + h)) / 1000, px('Convert r to metres before using GM in m³/s².')),
      ],
      solution: steps([
        px('Gravity provides the pull towards the centre:'),
        tex(r'\dfrac{GMm}{r^2} = \dfrac{mv^2}{r} \Rightarrow v = \sqrt{\dfrac{GM}{r}}'),
        tex(r'r = 6371 + #0 = #1\ \text{km}', [h, re + h]),
        tex(r'v = \sqrt{\dfrac{3.986\times10^{14}}{#0\times10^{3}}} = #1\ \text{km/s}', [re + h, v]),
      ]),
    );
  }),
  PracticeTemplate(
      'gravity.iss',
      'gravity-orbits',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px("Why doesn't the International Space Station fall down to Earth?"),
            correct: Choice(px('It is falling, but moving sideways so fast that it keeps missing the Earth'),
                why: px(
                    'Orbiting is free fall with enough sideways speed (about 7.7 km/s) that the ground curves away as fast as you fall.')),
            wrong: [
              Choice(px('There is no gravity up there'), why: px('At 400 km gravity is still about 90 % as strong as on the ground.')),
              Choice(px('Its engines hold it up'), why: px('Its engines only fire now and then to make up for thin air drag.')),
              Choice(px('It is above the atmosphere, so nothing pulls it'),
                  why: px("Gravity doesn't need air; it reaches through empty space.")),
            ],
            solution: px(r'In a circular orbit gravity supplies exactly the centripetal force: $GMm/r^2 = mv^2/r$.'),
          )),

  // ───────────────────────────── Gravity well ─────────────────────────────
  PracticeTemplate('well.rs', 'gravity-well', PracticeKind.calculation, (r) {
    final k = r.pick([1.0, 2.0, 5.0, 10.0, 20.0]);
    const gmSun = 1.327e20, c = 2.998e8;
    final rs = 2 * k * gmSun / (c * c) / 1000;
    return numberQuestion(
      prompt: px(
          'What is the Schwarzschild radius (event horizon) of a black hole with {0} times the Sun\'s mass? GM of the Sun = 1.327×10²⁰ m³/s², c = 3.00×10⁸ m/s. Answer in km.',
          [num2(k)]),
      answer: rs,
      unit: 'km',
      formula: Formula(
          r'r_s = \dfrac{2\, k\, GM_\odot}{c^2}',
          const Quantity('r_s', 'km'),
          const [Quantity('k'), Quantity(r'GM_\odot', 'm³/s²', 1.327e20), Quantity('c', 'm/s', 2.998e8)],
          (x) => 2 * x[0] * x[1] / (x[2] * x[2]) / 1000,
          example: [k, gmSun, c]),
      mistakes: [
        Mistake(rs / 2, px(r'You lost the 2: $r_s = 2GM/c^2$.')),
        Mistake(2 * k * gmSun / c / 1000, px(r'Square the speed of light: $c^2$.')),
      ],
      solution: steps([
        texBlock(r'r_s = \dfrac{2GM}{c^2}'),
        tex(r'r_s = \dfrac{2 \times #0 \times 1.327\times10^{20}}{(3.00\times10^8)^2} \approx #1\ \text{km}', [k, rs]),
      ]),
    );
  }),
  PracticeTemplate(
      'well.mercury',
      'gravity-well',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px("What did Einstein's general relativity explain about Mercury's orbit that Newton's gravity could not?"),
            correct: Choice(px('Its ellipse slowly turns (precesses) a little more each orbit'),
                why: px('Near the Sun spacetime is curved slightly more than Newton predicts, adding 43 arc-seconds per century.')),
            wrong: [
              Choice(px('Why Mercury is the fastest planet'), why: px("Newton's law already explains that: closer orbits are faster.")),
              Choice(px('Why its orbit is an ellipse'),
                  why: px('Ellipses come straight out of Newton\'s inverse-square law (Kepler\'s first law).')),
              Choice(px('Why Mercury has no moon'), why: px("That's about how Mercury formed, not about relativity.")),
            ],
            solution: px(
                "In the 'rubber sheet' picture, mass curves spacetime. The extra curvature close to the Sun makes Mercury's orbit rotate slowly."),
          )),

  // ───────────────────────────── Spring–mass–damper ─────────────────────────────
  PracticeTemplate('spring.period', 'spring', PracticeKind.calculation, (r) {
    final m = r.between(0.2, 5, 0.2), k = r.between(20, 400, 20), t = 2 * math.pi * math.sqrt(m / k);
    return numberQuestion(
      prompt: px('A {0} kg mass hangs on a spring with k = {1} N/m. What is its period of oscillation (no damping)?', [num2(m), num2(k)]),
      answer: t,
      unit: 's',
      formula: Formula(r'T = 2\pi\sqrt{\dfrac{m}{k}}', const Quantity('T', 's'), const [Quantity('m', 'kg'), Quantity('k', 'N/m')],
          (x) => 2 * math.pi * math.sqrt(x[0] / x[1]),
          example: [m, k]),
      mistakes: [
        Mistake(2 * math.pi * math.sqrt(k / m),
            px(r'It is $m/k$ under the root: a heavier mass bounces more slowly, a stiffer spring faster.')),
        Mistake(2 * math.pi * m / k, px(r'You forgot the square root: $T = 2\pi\sqrt{m/k}$.')),
        Mistake(math.sqrt(k / m), px(r'That is the angular frequency $\omega_n$ (rad/s). The period is $T = 2\pi/\omega_n$.')),
      ],
      solution: steps([
        tex(r'T = 2\pi\sqrt{\dfrac{m}{k}} = 2\pi\sqrt{\dfrac{#0}{#1}} = #2\ \text{s}', [m, k, t])
      ]),
    );
  }),
  PracticeTemplate('spring.zeta', 'spring', PracticeKind.theory, (r) {
    final m = r.pick([1.0, 2.0, 4.0]), k = r.pick([100.0, 200.0, 400.0]);
    final cc = 2 * math.sqrt(k * m), c = (r.pick([0.3, 1.0, 2.5]) * cc).roundToDouble();
    final zeta = c / cc;
    final kind = zeta < 0.97 ? 0 : (zeta <= 1.03 ? 1 : 2);
    final under = Choice(px('Underdamped: it overshoots and oscillates as it settles'),
        why: kind == 0 ? px('ζ < 1: damping is too weak to stop it overshooting.') : px('That needs ζ < 1.'));
    final critical = Choice(px('Critically damped: fastest return, no overshoot'),
        why: kind == 1 ? px('ζ = 1: the quickest settling without overshoot.') : px('That needs ζ = 1 exactly.'));
    final over = Choice(px('Overdamped: creeps back slowly, no overshoot'),
        why: kind == 2 ? px('ζ > 1: so much damping that it oozes back slowly.') : px('That needs ζ > 1.'));
    final all = [under, critical, over];
    return choiceQuestion(
      r,
      prompt: px('A mass m = {0} kg on a spring k = {1} N/m has damping c = {2} N·s/m. You pull it and let go. What does it do?',
          [num2(m), num2(k), num2(c)]),
      correct: all[kind],
      wrong: [
        for (var i = 0; i < 3; i++)
          if (i != kind) all[i]
      ],
      solution: steps([
        tex(r'\zeta = \dfrac{c}{2\sqrt{km}} = \dfrac{#0}{2\sqrt{#1 \times #2}} = #3', [c, k, m, zeta]),
        px('ζ < 1 underdamped, ζ = 1 critically damped, ζ > 1 overdamped.'),
      ]),
    );
  }),
  PracticeTemplate('spring.graph', 'spring', PracticeKind.graph, (r) {
    double x(double t, double zeta) {
      const w = 2.0;
      final wd = w * math.sqrt(1 - zeta * zeta);
      return math.exp(-zeta * w * t) * math.cos(wd * t);
    }

    return graphChangeQuestion(
      r,
      prompt:
          px('The graph shows the position of a bouncing mass against time. Which graph shows **more damping** (still below critical)?'),
      xLabel: px('time'),
      yLabel: 'x',
      before: Curve.fn((t) => x(t, 0.1), 12),
      options: [
        (Curve.fn((t) => x(t, 0.3), 12), px('More damping removes energy faster, so the swings die out sooner.')),
        (Curve.fn((t) => math.cos(2 * t), 12), px("Those swings never shrink: that's **no** damping at all.")),
        (Curve.fn((t) => 1.6 * x(t, 0.1), 12), px('Damping makes swings smaller, not bigger.')),
        (
          Curve.fn((t) => math.exp(-0.2 * t) * math.cos(4 * t), 12),
          px('That mostly makes it bounce **faster** (stiffer spring). Damping changes how fast the swings fade.')
        ),
      ],
      solution: px(
          r'The envelope $e^{-\zeta\omega_n t}$ shrinks faster when $\zeta$ is bigger; the swing rate barely changes while $\zeta$ is small.'),
    );
  }),
];
