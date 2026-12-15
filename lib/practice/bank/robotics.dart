import 'dart:math' as math;

import '../builders.dart';
import '../question.dart';

const _g = 9.81;

final roboticsQuestions = <PracticeTemplate>[
  // ───────────────────────────── 2D rotation ─────────────────────────────
  PracticeTemplate('transforms.rotate', 'transforms', PracticeKind.calculation, (r) {
    final x = r.between(1, 5, 1), th = r.pick([30.0, 45.0, 60.0, 90.0]);
    var y = r.between(1, 4, 1);
    if (th == 45 && y == x) y = x + 1; // otherwise x' would be exactly 0
    final xr = x * math.cos(deg(th)) - y * math.sin(deg(th));
    return numberQuestion(
      prompt: px('The point ({0}, {1}) is rotated {2}° anticlockwise about the origin. What is its new x coordinate?',
          [num2(x), num2(y), num2(th)]),
      answer: xr,
      unit: '',
      formula: Formula(r"x' = x\cos\theta - y\sin\theta", const Quantity("x'"),
          const [Quantity('x'), Quantity('y'), Quantity(r'\theta', '°')], (x) => x[0] * math.cos(deg(x[2])) - x[1] * math.sin(deg(x[2])),
          example: [x, y, th]),
      mistakes: [
        Mistake(x * math.cos(deg(th)) + y * math.sin(deg(th)),
            px(r"Check the sign: for an anticlockwise rotation $x' = x\cos\theta - y\sin\theta$.")),
        Mistake(x * math.sin(deg(th)) + y * math.cos(deg(th)), px(r'That is the new **y**. The new x is $x\cos\theta - y\sin\theta$.')),
        Mistake(x * math.cos(th) - y * math.sin(th), px('Your calculator was in radians. Switch it to degrees (DEG).')),
      ],
      solution: steps([
        texBlock(
            r"\begin{bmatrix}x'\\y'\end{bmatrix} = \begin{bmatrix}\cos\theta & -\sin\theta\\ \sin\theta & \cos\theta\end{bmatrix}\begin{bmatrix}x\\y\end{bmatrix}"),
        tex(r"x' = #0\cos #2^\circ - #1\sin #2^\circ = #3", [x, y, th, xr]),
      ]),
    );
  }),
  PracticeTemplate(
      'transforms.columns',
      'transforms',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px('In a 2D rotation matrix R, what are its two **columns**?'),
            correct: Choice(px('The rotated frame\'s x-axis and y-axis, written in the original frame'),
                why: px(r'Multiply $R$ by (1, 0) and you get the first column: where the x-axis points after rotating.')),
            wrong: [
              Choice(px('The sine and the cosine of the angle'),
                  why: px('They contain sines and cosines, but each column is a whole unit vector.')),
              Choice(px('The position of the robot'),
                  why: px('Position is the translation part, which a pure rotation matrix doesn\'t have.')),
              Choice(px('Two random unit vectors'), why: px('They are always perpendicular unit vectors: the new axes.')),
            ],
            solution: px(r'$R = [\,\hat{x}\ \ \hat{y}\,]$: the columns are the new axes, so $R^{-1} = R^T$.'),
          )),

  // ───────────────────────────── Forward kinematics ─────────────────────────────
  PracticeTemplate('fk.x', 'forward-kinematics', PracticeKind.calculation, (r) {
    final l1 = r.between(0.3, 0.6, 0.1), l2 = r.between(0.2, 0.5, 0.1);
    final t1 = r.pick([0.0, 30.0, 45.0, 60.0]), t2 = r.pick([30.0, 45.0, 60.0, 90.0]);
    final x = l1 * math.cos(deg(t1)) + l2 * math.cos(deg(t1 + t2));
    return numberQuestion(
      prompt: px(
          'A 2-link arm has L₁ = {0} m, L₂ = {1} m, θ₁ = {2}°, θ₂ = {3}° (θ₂ measured from link 1). What is the x position of the gripper?',
          [num2(l1), num2(l2), num2(t1), num2(t2)]),
      answer: x,
      unit: 'm',
      formula: Formula(
          r'x = L_1\cos\theta_1 + L_2\cos(\theta_1 + \theta_2)',
          const Quantity('x', 'm'),
          const [Quantity('L_1', 'm'), Quantity('L_2', 'm'), Quantity(r'\theta_1', '°'), Quantity(r'\theta_2', '°')],
          (x) => x[0] * math.cos(deg(x[2])) + x[1] * math.cos(deg(x[2] + x[3])),
          example: [l1, l2, t1, t2]),
      mistakes: [
        Mistake(l1 * math.cos(deg(t1)) + l2 * math.cos(deg(t2)),
            px(r'θ₂ is measured from link 1, so the second link points at $\theta_1 + \theta_2$: use $\cos(\theta_1+\theta_2)$.')),
        Mistake(l1 * math.sin(deg(t1)) + l2 * math.sin(deg(t1 + t2)), px('That is the y position. For x use cosines.')),
        Mistake(l1 * math.cos(t1) + l2 * math.cos(t1 + t2), px('Your calculator was in radians. Switch it to degrees (DEG).')),
      ],
      solution: steps([
        tex(r'x = L_1\cos\theta_1 + L_2\cos(\theta_1+\theta_2)'),
        tex(r'x = #0\cos #1^\circ + #2\cos #3^\circ = #4\ \text{m}', [l1, t1, l2, t1 + t2, x]),
      ]),
    );
  }),
  PracticeTemplate(
      'fk.workspace',
      'forward-kinematics',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px(
                'A 2-link arm has L₁ = 0.5 m and L₂ = 0.3 m, and both joints can turn all the way round. What shape is the area the gripper can reach?'),
            correct: Choice(px('A ring from 0.2 m to 0.8 m from the base'),
                why: px('Folded back it reaches L₁ − L₂ = 0.2 m; stretched out it reaches L₁ + L₂ = 0.8 m.')),
            wrong: [
              Choice(px('A full disc of radius 0.8 m'),
                  why: px('The arm cannot fold its tip back onto the base, because L₂ is shorter than L₁.')),
              Choice(px('A circle of radius 0.5 m'), why: px('That is only where the elbow can go.')),
              Choice(px('A square 0.8 m wide'), why: px('Rotating joints sweep circles, not squares.')),
            ],
            solution: px('Workspace of a 2R arm: inner radius |L₁ − L₂|, outer radius L₁ + L₂.'),
          )),

  // ───────────────────────────── Inverse kinematics ─────────────────────────────
  PracticeTemplate('ik.reach', 'inverse-kinematics', PracticeKind.theory, (r) {
    const l1 = 0.5, l2 = 0.3;
    final d = r.pick([0.1, 0.15, 0.4, 0.6, 0.7, 0.9, 1.0]);
    final x = d * math.cos(deg(35)), y = d * math.sin(deg(35));
    final kind = d < l1 - l2 ? 1 : (d > l1 + l2 ? 2 : 0);
    final ok = Choice(px('Yes, it can reach it'),
        why: kind == 0 ? px('The distance is between L₁ − L₂ and L₁ + L₂.') : px('Compare the distance with L₁ − L₂ and L₁ + L₂.'));
    final far = Choice(px('No, it is too far away'),
        why: kind == 2
            ? px('The distance is more than L₁ + L₂, even fully stretched.')
            : px('Fully stretched, the arm reaches L₁ + L₂ = 0.8 m.'));
    final near = Choice(px('No, it is too close to the base'),
        why: kind == 1
            ? px('The distance is less than L₁ − L₂: the arm cannot fold that tightly.')
            : px('Folded back, the arm reaches in to L₁ − L₂ = 0.2 m.'));
    final all = [ok, near, far];
    return choiceQuestion(
      r,
      prompt: px('An arm with L₁ = 0.5 m and L₂ = 0.3 m must reach the point ({0}, {1}) m. Can it?', [num2(x, 2), num2(y, 2)]),
      correct: all[kind],
      wrong: [
        for (var i = 0; i < 3; i++)
          if (i != kind) all[i]
      ],
      solution: steps([
        tex(r'd = \sqrt{x^2 + y^2} = #0\ \text{m}', [d]),
        px('Reachable when 0.2 m ≤ d ≤ 0.8 m.'),
      ]),
    );
  }),
  PracticeTemplate('ik.elbow', 'inverse-kinematics', PracticeKind.calculation, (r) {
    const l1 = 0.5, l2 = 0.3;
    final t2True = r.pick([40.0, 60.0, 90.0, 120.0]), t1 = r.pick([10.0, 30.0]);
    final x = l1 * math.cos(deg(t1)) + l2 * math.cos(deg(t1 + t2True));
    final y = l1 * math.sin(deg(t1)) + l2 * math.sin(deg(t1 + t2True));
    final xs = double.parse(num2(x, 3)), ys = double.parse(num2(y, 3));
    final c2 = (xs * xs + ys * ys - l1 * l1 - l2 * l2) / (2 * l1 * l2);
    final t2 = toDeg(math.acos(c2.clamp(-1.0, 1.0)));
    return numberQuestion(
      prompt: px(
          'An arm with L₁ = 0.5 m and L₂ = 0.3 m must put its gripper at ({0}, {1}) m. Find the elbow angle θ₂ (elbow-down, positive), in degrees.',
          [num2(xs), num2(ys)]),
      answer: t2,
      unit: '°',
      formula: Formula(
          r'\theta_2 = \cos^{-1}\!\left(\dfrac{x^2 + y^2 - L_1^2 - L_2^2}{2 L_1 L_2}\right)',
          const Quantity(r'\theta_2', '°'),
          const [Quantity('x', 'm'), Quantity('y', 'm'), Quantity('L_1', 'm', 0.5), Quantity('L_2', 'm', 0.3)],
          (x) => toDeg(math.acos(((x[0] * x[0] + x[1] * x[1] - x[2] * x[2] - x[3] * x[3]) / (2 * x[2] * x[3])).clamp(-1.0, 1.0))),
          example: [xs, ys, l1, l2]),
      relTolerance: 0.03,
      mistakes: [
        Mistake(math.acos(c2.clamp(-1.0, 1.0)), px('That is in radians. Multiply by 180/π for degrees.')),
        Mistake(toDeg(math.acos(((xs * xs + ys * ys + l1 * l1 + l2 * l2) / (2 * l1 * l2)).clamp(-1.0, 1.0))),
            px(r'Check the signs: $\cos\theta_2 = \dfrac{x^2+y^2-L_1^2-L_2^2}{2L_1L_2}$.')),
      ],
      solution: steps([
        tex(r'\cos\theta_2 = \dfrac{x^2+y^2-L_1^2-L_2^2}{2L_1L_2} = #0', [c2]),
        tex(r'\theta_2 = \arccos(#0) = #1^\circ', [c2, t2]),
      ]),
    );
  }),
  PracticeTemplate(
      'ik.solutions',
      'inverse-kinematics',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px('For a point well inside its workspace, how many ways can a 2-link arm place its gripper there?'),
            correct:
                Choice(px('Two: elbow up and elbow down'), why: px(r'$\theta_2 = \pm\arccos(\dots)$ gives two mirror-image solutions.')),
            wrong: [
              Choice(px('Exactly one'),
                  why: px('Only on the edge of the workspace (arm fully stretched or folded) do the two solutions merge into one.')),
              Choice(px('Infinitely many'),
                  why: px('That happens with redundant arms (more joints than needed), not a 2-link planar arm.')),
              Choice(px('None: inverse kinematics has no exact answer'),
                  why: px('For two links there is a closed-form answer using the cosine rule.')),
            ],
            solution: px('Inside the workspace: 2 solutions. On the boundary: 1. Outside: none.'),
          )),

  // ───────────────────────────── Differential drive ─────────────────────────────
  PracticeTemplate('diff.omega', 'diff-drive', PracticeKind.calculation, (r) {
    final vl = r.between(0.1, 0.5, 0.1), vr = vl + r.between(0.1, 0.4, 0.1), b = r.pick([0.2, 0.25, 0.3, 0.4]);
    final w = (vr - vl) / b;
    return numberQuestion(
      prompt: px(
          'A differential-drive robot has its wheels {0} m apart. The left wheel moves at {1} m/s and the right at {2} m/s. What is its turning rate ω (anticlockwise positive)?',
          [num2(b), num2(vl), num2(vr)]),
      answer: w,
      unit: 'rad/s',
      formula: Formula(r'\omega = \dfrac{v_R - v_L}{L}', const Quantity(r'\omega', 'rad/s'),
          const [Quantity('v_R', 'm/s'), Quantity('v_L', 'm/s'), Quantity('L', 'm')], (x) => (x[0] - x[1]) / x[2],
          example: [vr, vl, b]),
      mistakes: [
        Mistake((vl - vr) / b, px('Sign: the right wheel is faster, so the robot turns left (anticlockwise, positive). Use v_R − v_L.')),
        Mistake(vr - vl, px(r'Divide by the wheel spacing: $\omega = (v_R - v_L)/L$.')),
        Mistake((vr - vl) / (2 * b), px(r'No 2 here: $\omega = (v_R - v_L)/L$. The ½ belongs to the forward speed $v$.')),
        Mistake((vr + vl) / 2, px('That is the forward speed v, not the turning rate.')),
      ],
      solution: steps([
        tex(r'\omega = \dfrac{v_R - v_L}{L} = \dfrac{#0 - #1}{#2} = #3\ \text{rad/s}', [vr, vl, b, w])
      ]),
    );
  }),
  PracticeTemplate('diff.radius', 'diff-drive', PracticeKind.calculation, (r) {
    final v = r.between(0.2, 1, 0.1), w = r.between(0.5, 2, 0.5), radius = v / w;
    return numberQuestion(
      prompt: px(
          'A robot drives forward at {0} m/s while turning at {1} rad/s. What is the radius of the circle it drives?', [num2(v), num2(w)]),
      answer: radius,
      unit: 'm',
      formula: Formula(r'R = \dfrac{v}{\omega}', const Quantity('R', 'm'), const [Quantity('v', 'm/s'), Quantity(r'\omega', 'rad/s')],
          (x) => x[0] / x[1],
          example: [v, w]),
      mistakes: [
        Mistake(v * w, px(r'$v = \omega R$, so $R = v/\omega$: divide.')),
        Mistake(w / v, px(r'Upside down: $R = v/\omega$.')),
      ],
      solution: steps([
        tex(r'R = \dfrac{v}{\omega} = \dfrac{#0}{#1} = #2\ \text{m}', [v, w, radius])
      ]),
    );
  }),
  PracticeTemplate(
      'diff.spin',
      'diff-drive',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px('What does a differential-drive robot do when v_L = −v_R (same speed, opposite directions)?'),
            correct: Choice(px('Spins on the spot'),
                why: px(r'Forward speed $v = (v_R + v_L)/2 = 0$, but $\omega \neq 0$: it turns without moving.')),
            wrong: [
              Choice(px('Drives straight'), why: px('Straight needs both wheels at the same speed **and** direction.')),
              Choice(px('Stops'), why: px('The wheels are still turning, so the robot rotates.')),
              Choice(px('Drives a wide circle'), why: px('A circle needs some forward speed; here the forward speed is zero.')),
            ],
            solution: px(r'$v = (v_R+v_L)/2$, $\omega = (v_R-v_L)/L$. Opposite wheel speeds: $v = 0$, so it turns in place.'),
          )),

  // ───────────────────────────── Arm from A to B ─────────────────────────────
  PracticeTemplate(
      'traj.path',
      'arm-trajectory',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px(
                'An arm moves from A to B by turning every joint smoothly from its start angle to its end angle (a joint-space move). What path does the gripper follow?'),
            correct: Choice(px('Usually a curve'),
                why: px('Straight lines in joint angles become curves in space, because of the sines and cosines in forward kinematics.')),
            wrong: [
              Choice(px('Always a straight line'),
                  why: px('For a straight line you must plan in Cartesian space and solve IK at each step.')),
              Choice(px('A circle around the base'), why: px('Only if the shoulder alone moves; normally both joints move.')),
              Choice(px('It jumps straight to B'), why: px('Real joints move continuously; the gripper sweeps through space.')),
            ],
            solution: px(
                'Joint-space moves are simple and safe for the motors; Cartesian moves give straight lines (welding, drawing) but need IK all the way.'),
          )),
  PracticeTemplate('traj.time', 'arm-trajectory', PracticeKind.calculation, (r) {
    // Speeds and accelerations chosen so the joint always reaches top speed (v²/a ≤ angle).
    final angle = r.pick([60.0, 90.0, 120.0, 180.0]), speed = r.pick([30.0, 45.0, 60.0]), acc = r.pick([90.0, 180.0]);
    final tAcc = speed / acc;
    final t = angle / speed + tAcc;
    return numberQuestion(
      prompt: px(
          'A joint must turn {0}°. Its top speed is {1}°/s and it speeds up and slows down at {2}°/s². How long does the move take (trapezoidal profile)?',
          [num2(angle), num2(speed), num2(acc)]),
      answer: t,
      unit: 's',
      formula: Formula(
          r'T = \dfrac{\theta}{\omega_\text{max}} + \dfrac{\omega_\text{max}}{\alpha}',
          const Quantity('T', 's'),
          const [Quantity(r'\theta', '°'), Quantity(r'\omega_\text{max}', '°/s'), Quantity(r'\alpha', '°/s²')],
          (x) => x[0] / x[1] + x[1] / x[2],
          example: [angle, speed, acc]),
      mistakes: [
        Mistake(angle / speed,
            px('That assumes it reaches top speed instantly. Add the extra time for speeding up and slowing down: speed ÷ acceleration.')),
        Mistake(angle / speed + 2 * tAcc,
            px('Speeding up and slowing down together cost one extra v/a, not two (the joint still moves during them).')),
      ],
      solution: steps([
        tex(r't_a = \dfrac{v}{a} = \dfrac{#0}{#1} = #2\ \text{s}', [speed, acc, tAcc]),
        tex(r'T = \dfrac{\Delta\theta}{v} + t_a = \dfrac{#0}{#1} + #2 = #3\ \text{s}', [angle, speed, tAcc, t]),
      ]),
    );
  }),

  // ───────────────────────────── Go to goal ─────────────────────────────
  PracticeTemplate('goal.heading', 'go-to-goal', PracticeKind.calculation, (r) {
    final dx = r.between(1, 5, 1), dy = r.between(1, 5, 1), h = toDeg(math.atan2(dy, dx));
    return numberQuestion(
      prompt: px(
          'A robot at (0, 0) must drive to ({0}, {1}) m. Which heading should it face, in degrees from the x-axis?', [num2(dx), num2(dy)]),
      answer: h,
      unit: '°',
      formula: Formula(r'\theta = \tan^{-1}\!\left(\dfrac{\Delta y}{\Delta x}\right)', const Quantity(r'\theta', '°'),
          const [Quantity(r'\Delta x', 'm'), Quantity(r'\Delta y', 'm')], (x) => toDeg(math.atan2(x[1], x[0])),
          example: [dx, dy]),
      relTolerance: 0.02,
      mistakes: [
        if (dx != dy)
          Mistake(toDeg(math.atan2(dx, dy)), px(r'Swap them: the heading is $\operatorname{atan2}(\Delta y, \Delta x)$, y first.')),
        Mistake(math.atan2(dy, dx), px('That is in radians. Multiply by 180/π.')),
      ],
      solution: steps([
        tex(r'\theta = \operatorname{atan2}(\Delta y, \Delta x) = \operatorname{atan2}(#0, #1) = #2^\circ', [dy, dx, h])
      ]),
    );
  }),
  PracticeTemplate('goal.distance', 'go-to-goal', PracticeKind.calculation, (r) {
    final dx = r.pick([3.0, 5.0, 6.0, 8.0]), dy = r.pick([4.0, 2.0, 8.0, 6.0]), d = math.sqrt(dx * dx + dy * dy);
    return numberQuestion(
      prompt: px('How far is the goal ({0}, {1}) m from a robot at the origin, in a straight line?', [num2(dx), num2(dy)]),
      answer: d,
      unit: 'm',
      formula: Formula(r'd = \sqrt{\Delta x^2 + \Delta y^2}', const Quantity('d', 'm'),
          const [Quantity(r'\Delta x', 'm'), Quantity(r'\Delta y', 'm')], (x) => math.sqrt(x[0] * x[0] + x[1] * x[1]),
          example: [dx, dy]),
      mistakes: [
        Mistake(dx + dy, px('That is the distance along the grid. In a straight line use Pythagoras: √(Δx² + Δy²).')),
        Mistake(dx * dx + dy * dy, px('Take the square root at the end.')),
      ],
      solution: steps([
        tex(r'd = \sqrt{#0^2 + #1^2} = #2\ \text{m}', [dx, dy, d])
      ]),
    );
  }),
  PracticeTemplate(
      'goal.steer',
      'go-to-goal',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px('What is the advantage of "steer while driving" over "turn, then drive straight" to reach a goal?'),
            correct: Choice(px('A smooth, continuous path that is usually faster'),
                why: px('The robot never stops to turn on the spot; heading errors are fixed on the way.')),
            wrong: [
              Choice(px('It always drives a shorter path'),
                  why: px('Turn-then-drive follows the straight line, which is the shortest path.')),
              Choice(px('It needs no sensors'), why: px('Both need the robot\'s position and heading (odometry or GPS).')),
              Choice(px('The wheels never change speed'),
                  why: px('Steering while driving constantly adjusts the left and right wheel speeds.')),
            ],
            solution: px('Steer-while-driving: v and ω together, smooth arc. Turn-then-drive: simpler, straight line, but stops to turn.'),
          )),
];

final dynamicsQuestions = <PracticeTemplate>[
  // ───────────────────────────── Gears ─────────────────────────────
  PracticeTemplate('gears.speed', 'gears', PracticeKind.calculation, (r) {
    final n1 = r.pick([10.0, 12.0, 15.0, 20.0]), n2 = r.pick([30.0, 40.0, 45.0, 60.0]), rpm = r.pick([600.0, 1200.0, 3000.0]);
    final out = rpm * n1 / n2;
    return numberQuestion(
      prompt: px('A {0}-tooth motor gear drives a {1}-tooth gear. The motor turns at {2} rpm. How fast does the output turn?',
          [num2(n1), num2(n2), num2(rpm)]),
      answer: out,
      unit: 'rpm',
      formula: Formula(r'\omega_\text{out} = \omega_\text{in}\,\dfrac{N_1}{N_2}', const Quantity(r'\omega_\text{out}', 'rpm'),
          const [Quantity(r'\omega_\text{in}', 'rpm'), Quantity('N_1'), Quantity('N_2')], (x) => x[0] * x[1] / x[2],
          example: [rpm, n1, n2]),
      mistakes: [
        Mistake(rpm * n2 / n1, px('Upside down: the bigger output gear turns **slower**. Multiply by N₁/N₂.')),
      ],
      solution: steps([
        tex(r'\omega_\text{out} = \omega_\text{in}\dfrac{N_1}{N_2} = #0 \times \dfrac{#1}{#2} = #3\ \text{rpm}', [rpm, n1, n2, out])
      ]),
    );
  }),
  PracticeTemplate('gears.torque', 'gears', PracticeKind.calculation, (r) {
    final ratio = r.pick([3.0, 4.0, 5.0, 10.0]), tin = r.pick([0.1, 0.2, 0.5]);
    return numberQuestion(
      // Same symbols as the Gears lesson (τ, "ratio", η), so students recognise the formula.
      prompt: px('A motor gives {0} N·m into a {1}:1 gearbox, which slows the turning down {1} times (ratio = {1}). Ignore friction (η = 100 %). What torque comes out?',
          [num2(tin), num2(ratio)]),
      answer: tin * ratio,
      unit: 'N·m',
      formula: Formula(r'\tau_\text{out} = \tau_\text{in} \times \text{ratio}', const Quantity(r'\tau_\text{out}', 'N·m'),
          const [Quantity(r'\tau_\text{in}', 'N·m'), Quantity(r'\text{ratio}')], (x) => x[0] * x[1],
          example: [tin, ratio]),
      mistakes: [
        Mistake(tin / ratio, px('A reduction gearbox trades speed **for** torque: the output turns slower but harder. Multiply.')),
      ],
      solution: steps([
        tex(r'\tau_\text{out} = \tau_\text{in} \times \text{ratio} = #0 \times #1 = #2\ \text{N}\cdot\text{m}', [tin, ratio, tin * ratio])
      ]),
    );
  }),
  PracticeTemplate(
      'gears.trade',
      'gears',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px('With perfect gears, what stays the same between input and output?'),
            correct: Choice(px('The power (torque × speed)'),
                why: px('Gears can only trade speed for torque; ideal gears neither add nor lose energy.')),
            wrong: [
              Choice(px('The torque'), why: px('Torque changes by the gear ratio.')),
              Choice(px('The speed'), why: px('Speed changes by the gear ratio (the other way round).')),
              Choice(px('The number of teeth'), why: px('The gears have different numbers of teeth; that is what makes the ratio.')),
            ],
            solution: px(r'$P = \tau\omega$ is the same on both sides (minus friction losses in real gearboxes).'),
          )),

  // ───────────────────────────── Traction & slopes ─────────────────────────────
  PracticeTemplate('traction.maxSlope', 'traction', PracticeKind.calculation, (r) {
    final mu = r.pick([0.3, 0.5, 0.6, 0.8, 1.0]), th = toDeg(math.atan(mu));
    return numberQuestion(
      prompt: px('Rubber wheels have μ = {0} on a ramp. What is the steepest slope the robot can climb before the wheels slip, in degrees?',
          [num2(mu)]),
      answer: th,
      unit: '°',
      formula: Formula(r'\theta_\text{max} = \tan^{-1}\mu', const Quantity(r'\theta_\text{max}', '°'), const [Quantity(r'\mu')],
          (x) => toDeg(math.atan(x[0])),
          example: [mu]),
      mistakes: [
        Mistake(toDeg(math.asin(mu.clamp(0, 1))),
            px(r'Grip is $\mu mg\cos\theta$ and the pull down the slope is $mg\sin\theta$. Setting them equal gives $\tan\theta = \mu$, not $\sin\theta$.')),
        Mistake(math.atan(mu), px('That is in radians. Multiply by 180/π.')),
      ],
      solution: steps([
        tex(r'\mu m g\cos\theta = m g\sin\theta \Rightarrow \tan\theta = \mu'),
        tex(r'\theta = \arctan(#0) = #1^\circ', [mu, th]),
      ]),
    );
  }),
  PracticeTemplate('traction.force', 'traction', PracticeKind.calculation, (r) {
    final m = r.between(2, 20, 1), th = r.pick([10.0, 15.0, 20.0, 30.0]), f = m * _g * math.sin(deg(th));
    return numberQuestion(
      prompt: px(
          'A {0} kg robot drives slowly up a {1}° slope. What driving force must the wheels give to hold it against gravity? (g = 9.81 m/s²)',
          [num2(m), num2(th)]),
      answer: f,
      unit: 'N',
      formula: Formula(r'F = m g \sin\theta', const Quantity('F', 'N'),
          const [Quantity('m', 'kg'), Quantity('g', 'm/s²', 9.81), Quantity(r'\theta', '°')], (x) => x[0] * x[1] * math.sin(deg(x[2])),
          example: [m, _g, th]),
      mistakes: [
        Mistake(
            m * _g * math.cos(deg(th)), px(r'$mg\cos\theta$ presses into the slope. The part pulling down the slope is $mg\sin\theta$.')),
        Mistake(m * _g, px(r'Only part of the weight acts along the slope: $mg\sin\theta$.')),
        Mistake(m * math.sin(deg(th)), px('Weight is m × g: multiply by 9.81.')),
      ],
      solution: steps([
        tex(r'F = mg\sin\theta = #0 \times 9.81 \times \sin #1^\circ = #2\ \text{N}', [m, th, f])
      ]),
    );
  }),
  PracticeTemplate(
      'traction.heavy',
      'traction',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt:
                px('You add weight to a robot (same wheels, same μ). What happens to the steepest slope it can climb without slipping?'),
            correct: Choice(px('It stays the same'),
                why: px(r'Both the grip and the pull down the slope grow with $m$, so $\tan\theta = \mu$ has no mass in it.')),
            wrong: [
              Choice(px('It gets steeper'), why: px('More weight gives more grip, but also more pull down the slope; they cancel.')),
              Choice(px('It gets less steep'), why: px('The extra weight adds grip in the same proportion.')),
              Choice(px('It depends on the motor'),
                  why: px('The motor sets whether it **can push** hard enough; slipping is about grip only.')),
            ],
            solution: px(r'Slip limit: $\tan\theta = \mu$, independent of mass. (The motor still has to supply $mg\sin\theta$.)'),
          )),

  // ───────────────────────────── DC motor curve ─────────────────────────────
  PracticeTemplate('motor.speed', 'motor-curve', PracticeKind.calculation, (r) {
    final w0 = r.pick([3000.0, 6000.0, 12000.0]), ts = r.pick([0.2, 0.5, 1.0]), load = ts * r.pick([0.2, 0.25, 0.5, 0.75]);
    final w = w0 * (1 - load / ts);
    return numberQuestion(
      prompt: px('A DC motor has a no-load speed of {0} rpm and a stall torque of {1} N·m. How fast does it turn with a {2} N·m load?',
          [num2(w0), num2(ts), num2(load)]),
      answer: w,
      unit: 'rpm',
      formula: Formula(r'n = n_0 \left(1 - \dfrac{\tau}{\tau_s}\right)', const Quantity('n', 'rpm'),
          const [Quantity('n_0', 'rpm'), Quantity(r'\tau', 'N·m'), Quantity(r'\tau_s', 'N·m')], (x) => x[0] * (1 - x[1] / x[2]),
          example: [w0, load, ts]),
      mistakes: [
        Mistake(w0 * load / ts, px('Upside down: more load means **slower**. Speed = no-load speed × (1 − τ/τ_stall).')),
        Mistake(w0, px('That is the speed with no load at all. A load slows the motor down along a straight line.')),
      ],
      solution: steps([
        tex(r'\omega = \omega_0\left(1 - \dfrac{\tau}{\tau_s}\right) = #0\left(1 - \dfrac{#1}{#2}\right) = #3\ \text{rpm}',
            [w0, load, ts, w])
      ]),
    );
  }),
  PracticeTemplate('motor.power', 'motor-curve', PracticeKind.calculation, (r) {
    final w0rpm = r.pick([3000.0, 6000.0]), ts = r.pick([0.2, 0.5, 1.0]);
    final w0 = w0rpm * 2 * math.pi / 60, p = ts * w0 / 4;
    return numberQuestion(
      prompt: px('A motor has a no-load speed of {0} rpm and a stall torque of {1} N·m. What is its maximum mechanical power?',
          [num2(w0rpm), num2(ts)]),
      answer: p,
      unit: 'W',
      formula: Formula(r'P_\text{max} = \dfrac{\tau_s}{4} \cdot \dfrac{2\pi\, n_0}{60}', const Quantity(r'P_\text{max}', 'W'),
          const [Quantity(r'\tau_s', 'N·m'), Quantity('n_0', 'rpm')], (x) => x[0] / 4 * (2 * math.pi * x[1] / 60),
          example: [ts, w0rpm]),
      mistakes: [
        Mistake(
            ts * w0, px('The motor never has full torque and full speed at once. Maximum power is at half of each: ¼ of τ_stall × ω₀.')),
        Mistake(ts * w0rpm / 4, px(r'Convert rpm to rad/s first: × 2π/60.')),
      ],
      solution: steps([
        tex(r'\omega_0 = #0 \times \dfrac{2\pi}{60} = #1\ \text{rad/s}', [w0rpm, w0]),
        tex(r'P_\text{max} = \dfrac{\tau_s}{2}\cdot\dfrac{\omega_0}{2} = \dfrac{#0 \times #1}{4} = #2\ \text{W}', [ts, w0, p]),
      ]),
    );
  }),
  PracticeTemplate(
      'motor.graph',
      'motor-curve',
      PracticeKind.graph,
      (r) => graphChangeQuestion(
            r,
            prompt:
                px('The graph shows a motor\'s speed against load torque. Which graph shows the output after a **2:1 reduction gearbox**?'),
            xLabel: px('torque'),
            yLabel: px('speed'),
            before: Curve.fn((t) => 10 - 10 * t / 2, 2),
            options: [
              (
                Curve.fn((t) => 5 - 5 * t / 4, 4),
                px('Half the speed at no load, twice the stall torque: the line ends further right and starts lower.')
              ),
              (Curve.fn((t) => 20 - 20 * t, 1), px('That is a 1:2 speed-up: faster but weaker. A reduction does the opposite.')),
              (
                Curve.fn((t) => 5 - 5 * t / 2, 2),
                px('Halving the speed is right, but the stall torque must double too: power is conserved.')
              ),
              (Curve.fn((t) => 10 - 10 * t / 4, 4), px('The stall torque doubles, but the no-load speed must halve as well.')),
            ],
            solution: px('A reduction of N:1 divides every speed by N and multiplies every torque by N (ideal gears).'),
          )),

  // ───────────────────────────── Joint torque ─────────────────────────────
  PracticeTemplate('joint.torque', 'joint-torque', PracticeKind.calculation, (r) {
    final m = r.between(0.2, 2, 0.2), len = r.between(0.2, 0.6, 0.1), th = r.pick([0.0, 30.0, 45.0, 60.0]);
    final tau = m * _g * len * math.cos(deg(th));
    return numberQuestion(
      prompt: px(
          'A robot arm holds a {0} kg load {1} m from the shoulder, with the arm {2}° above horizontal. Ignoring the arm\'s own weight, what torque must the shoulder give?',
          [num2(m), num2(len), num2(th)]),
      answer: tau,
      unit: 'N·m',
      formula: Formula(
          r'\tau = m g L \cos\theta',
          const Quantity(r'\tau', 'N·m'),
          const [Quantity('m', 'kg'), Quantity('g', 'm/s²', 9.81), Quantity('L', 'm'), Quantity(r'\theta', '°')],
          (x) => x[0] * x[1] * x[2] * math.cos(deg(x[3])),
          example: [m, _g, len, th]),
      mistakes: [
        if (th != 0)
          Mistake(m * _g * len * math.sin(deg(th)),
              px(r'Gravity acts straight down, so the lever arm is the **horizontal** distance $L\cos\theta$. Use cos, not sin.')),
        Mistake(m * len * math.cos(deg(th)), px('The force is the weight, m × g. Multiply by 9.81.')),
        if (th != 0) Mistake(m * _g * len, px(r'That is only true when the arm is horizontal. Tilted, the lever arm is $L\cos\theta$.')),
      ],
      solution: steps([
        tex(r'\tau = m g L\cos\theta = #0 \times 9.81 \times #1 \times \cos #2^\circ = #3\ \text{N}\cdot\text{m}', [m, len, th, tau])
      ]),
    );
  }),
  PracticeTemplate(
      'joint.worst',
      'joint-torque',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px('When does a shoulder motor need the **most** torque to hold a load still?'),
            correct: Choice(px('When the arm is horizontal'),
                why: px('The load is furthest from the shoulder sideways, so cos θ = 1 and the torque is largest.')),
            wrong: [
              Choice(px('When the arm points straight up'),
                  why: px('Then the weight acts through the joint: zero lever arm, zero torque.')),
              Choice(px('At 45°'), why: px('cos 45° ≈ 0.71, less than when horizontal.')),
              Choice(px('It is the same at every angle'), why: px('The lever arm L cos θ changes with the angle.')),
            ],
            solution: px('Size servos for the horizontal pose, plus a safety margin (often ×2).'),
          )),
  PracticeTemplate(
      'joint.graph',
      'joint-torque',
      PracticeKind.graph,
      (r) => graphChangeQuestion(
            r,
            prompt: px(
                'The graph shows the holding torque against arm angle (0° = horizontal, 90° = up). Which graph shows a load **twice as heavy**?'),
            xLabel: 'θ',
            yLabel: 'τ',
            before: Curve.fn((t) => 3 * math.cos(deg(t)), 90),
            options: [
              (
                Curve.fn((t) => 6 * math.cos(deg(t)), 90),
                px('τ = mgL cos θ: twice the mass doubles the torque at every angle, still zero at 90°.')
              ),
              (Curve.fn((t) => 3 * math.cos(deg(t)) + 3, 90), px('Pointing straight up the torque is still zero, however heavy the load.')),
              (
                Curve.fn((t) => 3 * math.cos(deg(t / 2)), 90),
                px('The angle where torque is zero (straight up) does not depend on the load.')
              ),
              (Curve.fn((t) => 12 * math.cos(deg(t)), 90), px('Torque is proportional to the mass, not to its square.')),
            ],
            solution: px(r'$\tau = mgL\cos\theta$: proportional to $m$, so every point doubles.'),
          )),

  // ───────────────────────────── PID ─────────────────────────────
  PracticeTemplate('pid.p', 'pid', PracticeKind.calculation, (r) {
    final kp = r.pick([0.5, 1.0, 2.0, 4.0]), sp = r.pick([90.0, 100.0, 45.0]), meas = sp - r.pick([5.0, 10.0, 20.0, 30.0]);
    final u = kp * (sp - meas);
    return numberQuestion(
      prompt: px('A P-controller has Kp = {0}. The setpoint is {1} and the sensor reads {2}. What is the controller output?',
          [num2(kp), num2(sp), num2(meas)]),
      answer: u,
      unit: '',
      formula: Formula(
          r'u = K_p\,(r - y)', const Quantity('u'), const [Quantity('K_p'), Quantity('r'), Quantity('y')], (x) => x[0] * (x[1] - x[2]),
          example: [kp, sp, meas]),
      mistakes: [
        Mistake(
            kp * (meas - sp), px('The error is setpoint − measurement. Here the output should push the value **up**, so it is positive.')),
        Mistake(sp - meas, px('That is the error. Multiply it by Kp.')),
        Mistake(kp * sp, px('Use the **error** (setpoint − measurement), not the setpoint.')),
      ],
      solution: steps([
        tex(r'e = #0 - #1 = #2', [sp, meas, sp - meas]),
        tex(r'u = K_p\,e = #0 \times #1 = #2', [kp, sp - meas, u])
      ]),
    );
  }),
  PracticeTemplate('pid.terms', 'pid', PracticeKind.theory, (r) {
    final which = r.nextInt(3);
    final p = Choice(px('P: reacts to the error now'),
        why: which == 0
            ? px('P pushes in proportion to the present error.')
            : px('P reacts to the present error, and leaves a steady error on its own.'));
    final i = Choice(px('I: removes the steady-state error'),
        why: which == 1
            ? px('I adds up the error over time until it is gone.')
            : px('I adds up past error; that removes steady error but can cause overshoot.'));
    final d = Choice(px('D: damps overshoot'),
        why: which == 2
            ? px('D reacts to how fast the error changes and brakes early.')
            : px('D reacts to the rate of change of the error.'));
    final prompts = [
      px('Which term makes the output proportional to the error **right now**?'),
      px('A robot arm always stops 2° short of the target under load. Which term fixes that?'),
      px('The response overshoots and rings. Which term mainly calms it down?'),
    ];
    final all = [p, i, d];
    return choiceQuestion(
      r,
      prompt: prompts[which],
      correct: all[which],
      wrong: [
        for (var k = 0; k < 3; k++)
          if (k != which) all[k]
      ],
      solution: px(r'$u = K_p e + K_i \int e\,dt + K_d \dfrac{de}{dt}$: present (P), past (I), future trend (D).'),
    );
  }),
  PracticeTemplate('pid.graph', 'pid', PracticeKind.graph, (r) {
    double step(double t, double zeta) {
      const w = 1.5;
      final wd = w * math.sqrt(1 - zeta * zeta);
      return 1 - math.exp(-zeta * w * t) * (math.cos(wd * t) + zeta / math.sqrt(1 - zeta * zeta) * math.sin(wd * t));
    }

    return graphChangeQuestion(
      r,
      prompt: px('The graph shows a step response with too much overshoot. Which graph shows the result of **raising Kd**?'),
      xLabel: px('time'),
      yLabel: px('output'),
      before: Curve.fn((t) => step(t, 0.2), 10),
      options: [
        (Curve.fn((t) => step(t, 0.7), 10), px('More D brakes as the output rushes up, so overshoot and ringing shrink.')),
        (Curve.fn((t) => step(t, 0.08), 10), px('That rings even more. D adds damping; it doesn\'t remove it.')),
        (Curve.fn((t) => 0.8 * step(t, 0.7), 10), px('D only acts while the error is changing; it does not leave a steady error.')),
        (Curve.fn((t) => step(t * 2, 0.2), 10), px('That is faster with the same overshoot, more like raising Kp.')),
      ],
      solution: px('Kd reacts to the slope of the error, adding damping: less overshoot, fewer oscillations.'),
    );
  }),

  // ───────────────────────────── Arm dynamics ─────────────────────────────
  PracticeTemplate('armdyn.gravity', 'arm-dynamics', PracticeKind.calculation, (r) {
    final m = r.between(0.5, 3, 0.5), len = r.between(0.3, 1, 0.1), th = r.pick([0.0, 30.0, 60.0]);
    final tau = m * _g * len / 2 * math.cos(deg(th));
    return numberQuestion(
      prompt: px(
          'A uniform link of mass {0} kg and length {1} m is held at {2}° above horizontal. What gravity torque must the joint cancel? (g = 9.81 m/s²)',
          [num2(m), num2(len), num2(th)]),
      answer: tau,
      unit: 'N·m',
      formula: Formula(
          r'\tau = m g \dfrac{L}{2} \cos\theta',
          const Quantity(r'\tau', 'N·m'),
          const [Quantity('m', 'kg'), Quantity('g', 'm/s²', 9.81), Quantity('L', 'm'), Quantity(r'\theta', '°')],
          (x) => x[0] * x[1] * x[2] / 2 * math.cos(deg(x[3])),
          example: [m, _g, len, th]),
      mistakes: [
        Mistake(m * _g * len * math.cos(deg(th)), px("A uniform link's weight acts at its **middle**: use L/2, not L.")),
        if (th != 0)
          Mistake(m * _g * len / 2 * math.sin(deg(th)), px('Lever arm of a vertical force: the horizontal distance, (L/2) cos θ.')),
      ],
      solution: steps([
        tex(r'G = m g \dfrac{L}{2}\cos\theta = #0 \times 9.81 \times #1 \times \cos #2^\circ = #3\ \text{N}\cdot\text{m}',
            [m, len / 2, th, tau])
      ]),
    );
  }),
  PracticeTemplate(
      'armdyn.comp',
      'arm-dynamics',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px('A PD-controlled arm sags below its target when holding still. What does **gravity compensation** do?'),
            correct: Choice(px('Adds the torque G(q) that gravity needs, so PD only fixes the remaining error'),
                why: px('With gravity cancelled by a model-based term, the PD part no longer needs an error to hold the arm up.')),
            wrong: [
              Choice(px('Raises Kp until the sag is invisible'),
                  why: px('A bigger Kp shrinks the sag but never removes it, and can cause shaking.')),
              Choice(px('Removes the D term'), why: px('D has nothing to do with the steady sag; it damps motion.')),
              Choice(px('Makes the arm lighter'),
                  why: px('The arm\'s mass is the same; the controller just supplies its weight torque on purpose.')),
            ],
            solution:
                px(r'$\tau = K_p e + K_d\dot e + G(q)$. The $G(q)$ term holds the arm against gravity, so the steady error goes away.'),
          )),
];
