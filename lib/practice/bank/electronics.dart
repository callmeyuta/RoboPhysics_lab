import 'dart:math' as math;

import '../builders.dart';
import '../question.dart';

final electronicsQuestions = <PracticeTemplate>[
  // ───────────────────────────── Ohm's law ─────────────────────────────
  PracticeTemplate('ohm.current', 'ohm', PracticeKind.calculation, (r) {
    final v = r.pick([3.0, 5.0, 6.0, 9.0, 12.0, 24.0]), res = r.pick([47.0, 100.0, 220.0, 330.0, 470.0, 1000.0]);
    final ma = v / res * 1000;
    return numberQuestion(
      prompt: px('A {0} V supply drives current through a {1} Ω resistor. What current flows, in mA?', [num2(v), num2(res)]),
      answer: ma,
      unit: 'mA',
      formula: Formula(
          r'I = \dfrac{V}{R}', const Quantity('I', 'mA'), const [Quantity('V', 'V'), Quantity('R', 'Ω')], (x) => x[0] / x[1] * 1000,
          example: [v, res]),
      mistakes: [
        Mistake(v * res * 1000, px(r'$V = IR$, so $I = V / R$: divide the voltage by the resistance.')),
        Mistake(v * res, px(r'$V = IR$, so $I = V / R$: divide the voltage by the resistance.')),
        Mistake(res / v * 1000, px(r'Upside down: $I = V / R$, volts on top.')),
      ],
      hint: px(r'Rearrange $V = IR$ for $I$, then turn amps into milliamps (× 1000).'),
      solution: steps([
        tex(r'I = \dfrac{V}{R} = \dfrac{#0}{#1} = #2\ \text{A}', [v, res, v / res]),
        tex(r'#0\ \text{A} \times 1000 = #1\ \text{mA}', [v / res, ma]),
      ]),
    );
  }),
  PracticeTemplate('ohm.graph', 'ohm', PracticeKind.graph, (r) {
    final res = r.pick([5.0, 10.0]);
    return graphChangeQuestion(
      r,
      prompt: px("The graph shows current against voltage for a resistor. Which graph shows a resistor with **twice the resistance**?"),
      xLabel: 'V',
      yLabel: 'I',
      before: Curve.fn((v) => v / res, 12),
      options: [
        (
          Curve.fn((v) => v / (2 * res), 12),
          px(r'$I = V/R$: twice the resistance lets half the current through at every voltage, so the slope halves.')
        ),
        (Curve.fn((v) => 2 * v / res, 12), px('That doubles the current. More resistance means **less** current.')),
        (Curve.fn((v) => v / res - 0.3, 12), px('Still a straight line through the origin: no current flows at 0 V.')),
        (Curve.fn((v) => v / res, 12), px('Resistance sets the slope of the I–V line, so it must change.')),
      ],
      solution: px(r'For a resistor $I = V/R$: a straight line through the origin with slope $1/R$. Doubling $R$ halves the slope.'),
    );
  }),
  PracticeTemplate(
      'ohm.bright',
      'ohm',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px('A lamp is in series with a variable resistor on a fixed battery. How do you make the lamp **brighter**?'),
            correct:
                Choice(px('Turn the resistance down'), why: px(r'Less resistance → more current ($I = V/R$) → more power in the lamp.')),
            wrong: [
              Choice(px('Turn the resistance up'), why: px('More resistance lets less current through, so the lamp dims.')),
              Choice(px('Add another resistor in series'), why: px('Series resistors add up, so the current drops.')),
              Choice(px('Nothing: the battery voltage fixes the brightness'),
                  why: px('The current, and so the brightness, depends on the total resistance too.')),
            ],
            solution: px(r'$I = V/R_\text{total}$. Lower the total resistance and more current flows.'),
          )),

  // ───────────────────────────── Series & parallel ─────────────────────────────
  PracticeTemplate('sp.parallel', 'series-parallel', PracticeKind.calculation, (r) {
    final r1 = r.pick([100.0, 220.0, 330.0, 470.0, 1000.0]), r2 = r.pick([100.0, 150.0, 220.0, 680.0, 1000.0]);
    final rt = r1 * r2 / (r1 + r2);
    return numberQuestion(
      prompt: px('Resistors of {0} Ω and {1} Ω are connected **in parallel**. What is the total resistance?', [num2(r1), num2(r2)]),
      answer: rt,
      unit: 'Ω',
      formula: Formula(r'R = \dfrac{R_1 R_2}{R_1 + R_2}', const Quantity('R', 'Ω'), const [Quantity('R_1', 'Ω'), Quantity('R_2', 'Ω')],
          (x) => x[0] * x[1] / (x[0] + x[1]),
          example: [r1, r2]),
      mistakes: [
        Mistake(r1 + r2, px('That is the **series** total. In parallel the total is smaller than either resistor.')),
        Mistake(1 / r1 + 1 / r2, px(r'That is $1/R_\text{total}$. Flip it over to get $R_\text{total}$.')),
        Mistake((r1 + r2) / 2, px('In parallel you don\'t average: use product over sum, R₁R₂/(R₁+R₂).')),
      ],
      solution: steps([
        tex(r'\dfrac{1}{R} = \dfrac{1}{R_1} + \dfrac{1}{R_2} \Rightarrow R = \dfrac{R_1 R_2}{R_1 + R_2}'),
        tex(r'R = \dfrac{#0 \times #1}{#0 + #1} = #2\ \Omega', [r1, r2, rt]),
      ]),
    );
  }),
  PracticeTemplate('sp.series', 'series-parallel', PracticeKind.calculation, (r) {
    final v = r.pick([5.0, 9.0, 12.0]), r1 = r.pick([100.0, 220.0, 330.0]), r2 = r.pick([100.0, 470.0, 680.0]);
    final ma = v / (r1 + r2) * 1000;
    return numberQuestion(
      prompt: px('A {0} V battery drives {1} Ω and {2} Ω **in series**. What current flows, in mA?', [num2(v), num2(r1), num2(r2)]),
      answer: ma,
      unit: 'mA',
      formula: Formula(r'I = \dfrac{V}{R_1 + R_2}', const Quantity('I', 'mA'),
          const [Quantity('V', 'V'), Quantity('R_1', 'Ω'), Quantity('R_2', 'Ω')], (x) => x[0] / (x[1] + x[2]) * 1000,
          example: [v, r1, r2]),
      mistakes: [
        Mistake(v / (r1 * r2 / (r1 + r2)) * 1000, px('You used the parallel formula. In series the resistances simply add.')),
        Mistake(v / r1 * 1000, px('The same current goes through **both** resistors: use the total R₁ + R₂.')),
        Mistake(v / r1 * 1000 + v / r2 * 1000,
            px('Adding the currents is for parallel branches. In series there is one current through R₁ + R₂.')),
      ],
      solution: steps([
        tex(r'R = R_1 + R_2 = #0 + #1 = #2\ \Omega', [r1, r2, r1 + r2]),
        tex(r'I = \dfrac{V}{R} = \dfrac{#0}{#1} = #2\ \text{mA}', [v, r1 + r2, ma]),
      ]),
    );
  }),
  PracticeTemplate(
      'sp.voltage',
      'series-parallel',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px('Two different resistors are in **parallel** across a 9 V battery. What voltage is across each one?'),
            correct:
                Choice(px('9 V across each'), why: px('Parallel branches connect to the same two points, so they share the full voltage.')),
            wrong: [
              Choice(px('4.5 V across each'), why: px('Splitting the voltage happens in **series**, not parallel.')),
              Choice(px('More across the bigger resistor'),
                  why: px('That is true in series. In parallel the voltage is the same; the **current** differs.')),
              Choice(px('It depends on the current'),
                  why: px('Each branch connects straight across the battery, so each gets 9 V whatever its current.')),
            ],
            solution: px('Parallel: same voltage, currents add. Series: same current, voltages add.'),
          )),

  // ───────────────────────────── Switches & logic ─────────────────────────────
  PracticeTemplate('logic.truth', 'switch-logic', PracticeKind.theory, (r) {
    final a = r.nextBool(), b = r.nextBool(), isAnd = r.nextBool();
    final on = isAnd ? a && b : a || b;
    String state(bool x) => x ? px('closed (on)') : px('open (off)');
    final gate = isAnd ? px('in series (AND)') : px('in parallel (OR)');
    final why = isAnd
        ? px('In series (AND) current needs **both** switches closed.')
        : px('In parallel (OR) **either** closed switch gives the current a path.');
    final yes = Choice(px('The LED is on'), why: on ? why : px('Check again: {0}', [why]));
    final no = Choice(px('The LED is off'), why: !on ? why : px('Check again: {0}', [why]));
    return choiceQuestion(
      r,
      prompt:
          px('Two switches A and B are wired {0} with an LED. A is {1} and B is {2}. What does the LED do?', [gate, state(a), state(b)]),
      correct: on ? yes : no,
      wrong: [on ? no : yes],
      solution: isAnd
          ? px('AND: on only when A **and** B are both closed. Truth table: 00→0, 01→0, 10→0, 11→1.')
          : px('OR: on when A **or** B (or both) is closed. Truth table: 00→0, 01→1, 10→1, 11→1.'),
    );
  }),
  PracticeTemplate(
      'logic.series',
      'switch-logic',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px(
                'A robot should only move when the safety key is in **and** the start button is pressed. How do you wire the two switches?'),
            correct: Choice(px('In series'), why: px('Series switches make an AND: the current needs both to be closed.')),
            wrong: [
              Choice(px('In parallel'), why: px('Parallel makes an OR: either switch alone would start the robot. Not safe!')),
              Choice(px('Only one switch is needed'), why: px('Then the robot ignores either the key or the button.')),
              Choice(px('One switch across the battery'), why: px('A switch straight across the battery is a short circuit.')),
            ],
            solution: px('Series = AND, parallel = OR.'),
          )),

  // ───────────────────────────── LEDs & diodes ─────────────────────────────
  PracticeTemplate('led.resistor', 'led', PracticeKind.calculation, (r) {
    final (name, vf) = _ledPick(r);
    final vs = r.pick([5.0, 9.0, 12.0]), ma = r.pick([10.0, 15.0, 20.0]);
    final res = (vs - vf) / (ma / 1000);
    return numberQuestion(
      prompt: px('A {0} LED (V_f = {1} V) runs from a {2} V supply. What series resistor gives it {3} mA?',
          [name, num2(vf), num2(vs), num2(ma)]),
      answer: res,
      unit: 'Ω',
      formula: Formula(r'R = \dfrac{V_s - V_f}{I}', const Quantity('R', 'Ω'),
          const [Quantity('V_s', 'V'), Quantity('V_f', 'V'), Quantity('I', 'mA')], (x) => (x[0] - x[1]) / (x[2] / 1000),
          example: [vs, vf, ma]),
      mistakes: [
        Mistake(vs / (ma / 1000), px(r'The LED uses $V_f$ of the supply. Only $V_s - V_f$ is left across the resistor.')),
        Mistake(vf / (ma / 1000), px(r"That is the LED's own voltage. The resistor gets what is **left over**: $V_s - V_f$.")),
      ],
      hint: px(r'First find the voltage left for the resistor, $V_s - V_f$. Then use $R = V/I$ with the current in amps.'),
      solution: steps([
        tex(r'V_R = V_s - V_f = #0 - #1 = #2\ \text{V}', [vs, vf, vs - vf]),
        tex(r'R = \dfrac{V_R}{I} = \dfrac{#0}{#1\ \text{A}} = #2\ \Omega', [vs - vf, ma / 1000, res]),
      ]),
    );
  }),
  PracticeTemplate('led.current', 'led', PracticeKind.calculation, (r) {
    final (name, vf) = _ledPick(r);
    final vs = r.pick([5.0, 9.0, 12.0]), res = r.pick([220.0, 330.0, 470.0, 680.0, 1000.0]);
    final ma = (vs - vf) / res * 1000;
    return numberQuestion(
      prompt: px('A {0} LED (V_f = {1} V) and a {2} Ω resistor are in series on a {3} V supply. What current flows, in mA?',
          [name, num2(vf), num2(res), num2(vs)]),
      answer: ma,
      unit: 'mA',
      formula: Formula(r'I = \dfrac{V_s - V_f}{R}', const Quantity('I', 'mA'),
          const [Quantity('V_s', 'V'), Quantity('V_f', 'V'), Quantity('R', 'Ω')], (x) => (x[0] - x[1]) / x[2] * 1000,
          example: [vs, vf, res]),
      mistakes: [
        Mistake(vs / res * 1000, px(r'The LED uses $V_f$ of the supply. Only $V_s - V_f$ is left across the resistor.')),
        Mistake(vf / res * 1000, px(r"That is the LED's own voltage. The resistor gets what is **left over**: $V_s - V_f$.")),
      ],
      solution: steps([
        tex(r'V_R = V_s - V_f = #0 - #1 = #2\ \text{V}', [vs, vf, vs - vf]),
        tex(r'I = \dfrac{V_R}{R} = \dfrac{#0}{#1} = #2\ \text{mA}', [vs - vf, res, ma]),
      ]),
    );
  }),
  PracticeTemplate(
      'led.polarity',
      'led',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px(
                'An LED and its resistor are wired the wrong way round: the long leg (anode) goes to GND and the short leg (cathode) towards +5 V. What happens?'),
            correct: Choice(px('It stays dark: no current flows'),
                why: px('A diode lets current through one way only, from the anode (+) to the cathode (−). Turn it round and it lights.')),
            wrong: [
              Choice(px('It lights, but more dimly'), why: px('A reversed diode blocks almost completely, so there is no glow at all.')),
              Choice(px('It burns out at once'),
                  why: px('Backwards, almost no current flows, so nothing heats up. It only breaks down at about 5 V or more reversed.')),
              Choice(px('It lights normally: LEDs work both ways'), why: px('That is true for a resistor or a lamp, but not for a diode.')),
            ],
            solution: px('A diode is a one-way valve for current: from the anode (long leg) to the cathode (short leg, flat side).'),
          )),
  PracticeTemplate(
      'led.whyResistor',
      'led',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px('Why does an LED on a 5 V supply need a resistor in series?'),
            correct: Choice(px('To limit the current'),
                why: px('Once the supply is above V_f, the LED itself hardly limits the current. Without a resistor it burns out.')),
            wrong: [
              Choice(px('To set the colour of the light'), why: px('The colour comes from the material inside the LED, not the resistor.')),
              Choice(px('To stop current flowing backwards'), why: px('That is what the diode does by itself. The resistor limits the forward current.')),
              Choice(px('Only on 12 V: at 5 V it is fine without one'),
                  why: px('Any supply above V_f pushes far too much current without a resistor, 5 V included.')),
            ],
            solution: px(r'$I = (V_s - V_f)/R$. With $R = 0$ nothing limits the current.'),
          )),

  // ───────────────────────────── Voltage divider ─────────────────────────────
  PracticeTemplate('divider.vout', 'voltage-divider', PracticeKind.calculation, (r) {
    final vin = r.pick([5.0, 9.0, 12.0]), r1 = r.pick([1000.0, 2200.0, 4700.0, 10000.0]), r2 = r.pick([1000.0, 3300.0, 4700.0, 10000.0]);
    final vout = vin * r2 / (r1 + r2);
    return numberQuestion(
      prompt: px('A divider has R₁ = {0} Ω on top and R₂ = {1} Ω at the bottom, fed from {2} V. What is V_out (across R₂)?',
          [num2(r1), num2(r2), num2(vin)]),
      answer: vout,
      unit: 'V',
      formula: Formula(r'V_\text{out} = V_\text{in}\dfrac{R_2}{R_1 + R_2}', const Quantity(r'V_\text{out}', 'V'),
          const [Quantity(r'V_\text{in}', 'V'), Quantity('R_1', 'Ω'), Quantity('R_2', 'Ω')], (x) => x[0] * x[2] / (x[1] + x[2]),
          example: [vin, r1, r2]),
      mistakes: [
        if (r1 != r2)
          Mistake(vin * r1 / (r1 + r2),
              px(r'That is the voltage across R₁. $V_\text{out}$ is across the **bottom** resistor: use $R_2$ on top of the fraction.')),
        Mistake(vin * r2 / r1, px(r'Divide by the **total** resistance: $V_\text{out} = V_\text{in}\,R_2/(R_1 + R_2)$.')),
      ],
      solution: steps([
        texBlock(r'V_\text{out} = V_\text{in}\dfrac{R_2}{R_1 + R_2}'),
        tex(r'V_\text{out} = #0 \times \dfrac{#1}{#2 + #1} = #3\ \text{V}', [vin, r2, r1, vout]),
      ]),
    );
  }),
  PracticeTemplate('divider.adc', 'voltage-divider', PracticeKind.calculation, (r) {
    final v = r.pick([0.5, 1.0, 1.5, 2.0, 2.5, 3.3, 4.0]), reading = (v / 5 * 1023).roundToDouble();
    return numberQuestion(
      prompt: px('An Arduino (5 V, 10-bit) reads a sensor at {0} V. What number does analogRead() return?', [num2(v)]),
      answer: reading,
      unit: '',
      formula: Formula(r'\text{reading} = \dfrac{V}{V_\text{ref}} \times 1023', const Quantity(r'\text{reading}'),
          const [Quantity('V', 'V'), Quantity(r'V_\text{ref}', 'V', 5)], (x) => (x[0] / x[1] * 1023).roundToDouble(),
          example: [v, 5]),
      relTolerance: 0.005,
      mistakes: [
        Mistake(v, px('analogRead() gives a number from 0 to 1023, not volts. Scale it: V ÷ 5 × 1023.')),
        Mistake(v / 5 * 255, px('255 is the range of analogWrite(). analogRead() is 10-bit: 0 to 1023.')),
        Mistake(v / 5 * 100, px('Not a percentage: the ADC counts from 0 to 1023.')),
      ],
      solution: steps([
        tex(r'\text{reading} = \dfrac{#0}{5} \times 1023 \approx #1', [v, reading])
      ]),
    );
  }),
  PracticeTemplate(
      'divider.load',
      'voltage-divider',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px('You connect a motor (a low-resistance load) across R₂ of a voltage divider. What happens to V_out?'),
            correct:
                Choice(px('It drops a lot'), why: px('The load is in parallel with R₂, so the bottom resistance falls and so does V_out.')),
            wrong: [
              Choice(px('It stays the same'), why: px('The formula assumes no current is taken from V_out. A load breaks that.')),
              Choice(px('It rises'), why: px('A parallel load can only lower the bottom resistance, never raise it.')),
              Choice(px('It becomes exactly zero'), why: px('Only a perfect short would do that; it falls, but not to zero.')),
            ],
            solution: px(
                'Dividers are for signals (e.g. into analogRead), not for powering things. Use a regulator or transistor to drive a load.'),
          )),

  // ───────────────────────────── RC circuit ─────────────────────────────
  PracticeTemplate('rc.tau', 'rc-circuit', PracticeKind.calculation, (r) {
    final res = r.pick([1000.0, 2200.0, 4700.0, 10000.0, 47000.0]), cuf = r.pick([1.0, 10.0, 22.0, 47.0, 100.0]);
    final tauMs = res * cuf * 1e-6 * 1000;
    return numberQuestion(
      prompt:
          px('What is the time constant τ of a {0} Ω resistor with a {1} μF capacitor? Answer in milliseconds.', [num2(res), num2(cuf)]),
      answer: tauMs,
      unit: 'ms',
      formula: Formula(
          r'\tau = R C', const Quantity(r'\tau', 'ms'), const [Quantity('R', 'Ω'), Quantity('C', 'μF')], (x) => x[0] * x[1] / 1000,
          example: [res, cuf]),
      mistakes: [
        Mistake(res / (cuf * 1e-6) * 1000, px(r"Multiply, don't divide: $\tau = RC$.")),
        Mistake(5 * tauMs, px(r'That is 5τ, the time to charge almost fully. The time constant itself is just $RC$.')),
      ],
      solution: steps([
        px('μ means millionths: 1 μF = 10⁻⁶ F.'),
        tex(r'\tau = RC = #0 \times #1\times10^{-6} = #2\ \text{s} = #3\ \text{ms}', [res, cuf, tauMs / 1000, tauMs]),
      ]),
    );
  }),
  PracticeTemplate('rc.oneTau', 'rc-circuit', PracticeKind.calculation, (r) {
    final v = r.pick([5.0, 9.0, 12.0]), n = r.pick([1.0, 2.0, 3.0]);
    final vc = v * (1 - math.exp(-n));
    return numberQuestion(
      prompt: px('An empty capacitor charges through a resistor from a {0} V supply. What is its voltage after {1} time constant(s)?',
          [num2(v), num2(n)]),
      answer: vc,
      unit: 'V',
      formula: Formula(r'V_C = V\,(1 - e^{-t/\tau})', const Quantity('V_C', 'V'), const [Quantity('V', 'V'), Quantity(r't/\tau')],
          (x) => x[0] * (1 - math.exp(-x[1])),
          example: [v, n]),
      mistakes: [
        Mistake(v * math.exp(-n), px(r'That is how much is **left to go**. The capacitor has $V(1 - e^{-t/\tau})$.')),
        Mistake(v * n / 5, px('Charging is not a straight line: it is fast at first and slows down (an exponential).')),
      ],
      solution: steps([
        tex(r'V_C = V\,(1 - e^{-t/\tau})'),
        tex(r'V_C = #0\,(1 - e^{-#1}) = #2\ \text{V}', [v, n, vc]),
        px('After 1τ: 63 %, 2τ: 86 %, 3τ: 95 %, 5τ: 99 %.'),
      ]),
    );
  }),
  PracticeTemplate(
      'rc.graph',
      'rc-circuit',
      PracticeKind.graph,
      (r) => graphChangeQuestion(
            r,
            prompt: px(
                'The graph shows a capacitor charging (voltage against time). Which graph shows the same circuit with **twice the resistance**?'),
            xLabel: px('time'),
            yLabel: 'V_C',
            before: Curve.fn((t) => 5 * (1 - math.exp(-t / 1)), 8),
            options: [
              (
                Curve.fn((t) => 5 * (1 - math.exp(-t / 2)), 8),
                px(r'$\tau = RC$ doubles, so it charges more slowly but still ends at the supply voltage.')
              ),
              (
                Curve.fn((t) => 5 * (1 - math.exp(-t / 0.5)), 8),
                px('That charges faster. More resistance lets **less** current in, so it is slower.')
              ),
              (
                Curve.fn((t) => 2.5 * (1 - math.exp(-t / 1)), 8),
                px('It still charges all the way to the supply voltage; only the speed changes.')
              ),
              (Curve.fn((t) => 5 * math.min(1, t / 4), 8), px('Charging is always a curve (exponential), never a straight ramp.')),
            ],
            solution: px(r'$V_C = V(1 - e^{-t/RC})$. Bigger $R$ → bigger $\tau$ → slower curve, same final voltage.'),
          )),

  // ───────────────────────────── Transistor ─────────────────────────────
  PracticeTemplate('bjt.ic', 'transistor', PracticeKind.calculation, (r) {
    final beta = r.pick([50.0, 100.0, 150.0, 200.0]), ibUa = r.pick([50.0, 100.0, 200.0, 300.0]);
    final icMa = beta * ibUa / 1000;
    return numberQuestion(
      prompt: px(
          'An NPN transistor with gain β = {0} has a base current of {1} μA, and it is not saturated. What is the collector current, in mA?',
          [num2(beta), num2(ibUa)]),
      answer: icMa,
      unit: 'mA',
      formula: Formula(
          r'I_C = \beta I_B', const Quantity('I_C', 'mA'), const [Quantity(r'\beta'), Quantity('I_B', 'μA')], (x) => x[0] * x[1] / 1000,
          example: [beta, ibUa]),
      mistakes: [
        Mistake(ibUa / beta / 1000, px(r'The transistor **amplifies**: $I_C = \beta I_B$, bigger than the base current.')),
        Mistake(beta * ibUa, px('Watch the units: μA × β gives μA. Divide by 1000 for mA.')),
      ],
      solution: steps([
        tex(r'I_C = \beta I_B = #0 \times #1\ \mu\text{A} = #2\ \text{mA}', [beta, ibUa, icMa])
      ]),
    );
  }),
  PracticeTemplate('bjt.rb', 'transistor', PracticeKind.calculation, (r) {
    final vin = r.pick([3.3, 5.0]), ibMa = r.pick([1.0, 2.0, 5.0]);
    final rb = (vin - 0.7) / (ibMa / 1000);
    return numberQuestion(
      prompt: px(
          'A {0} V Arduino pin drives the base of an NPN transistor. You want {1} mA of base current. What base resistor do you need? (V_BE = 0.7 V)',
          [num2(vin), num2(ibMa)]),
      answer: rb,
      unit: 'Ω',
      formula: Formula(r'R_B = \dfrac{V_\text{pin} - V_{BE}}{I_B}', const Quantity('R_B', 'Ω'),
          const [Quantity(r'V_\text{pin}', 'V'), Quantity('V_{BE}', 'V', 0.7), Quantity('I_B', 'mA')], (x) => (x[0] - x[1]) / (x[2] / 1000),
          example: [vin, 0.7, ibMa]),
      mistakes: [
        Mistake(vin / (ibMa / 1000), px('Subtract the 0.7 V the base–emitter junction uses before applying Ohm\'s law.')),
        Mistake((vin - 0.7) / ibMa, px('Convert mA to A first (÷ 1000).')),
      ],
      solution: steps([
        tex(r'R_B = \dfrac{V_\text{pin} - V_{BE}}{I_B} = \dfrac{#0 - 0.7}{#1\ \text{A}} = #2\ \Omega', [vin, ibMa / 1000, rb]),
      ]),
    );
  }),
  PracticeTemplate(
      'bjt.switch',
      'transistor',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px('To use a BJT as an on/off switch for a motor, which region should it be in when **on**?'),
            correct:
                Choice(px('Saturation'), why: px(r'Fully on: $V_{CE}$ is tiny (≈ 0.2 V), so little power is wasted in the transistor.')),
            wrong: [
              Choice(px('Active region'),
                  why: px('Half on: the transistor drops a lot of voltage while carrying current, so it gets hot.')),
              Choice(px('Cut-off'), why: px('Cut-off is **off**: no collector current.')),
              Choice(px('Breakdown'), why: px('Breakdown can destroy the transistor.')),
            ],
            solution: px(r'Power in the transistor is $P = V_{CE} I_C$. In saturation $V_{CE}$ is small, so it stays cool.'),
          )),

  // ───────────────────────────── PWM ─────────────────────────────
  PracticeTemplate('pwm.avg', 'pwm', PracticeKind.calculation, (r) {
    final value = r.pick([51.0, 64.0, 128.0, 191.0, 204.0]), vs = r.pick([5.0, 12.0]);
    final avg = value / 255 * vs;
    return numberQuestion(
      prompt: px('analogWrite(pin, {0}) switches a {1} V supply with PWM. What is the average voltage?', [num2(value), num2(vs)]),
      answer: avg,
      unit: 'V',
      formula: Formula(r'V_\text{avg} = \dfrac{\text{value}}{255}\, V_s', const Quantity(r'V_\text{avg}', 'V'),
          const [Quantity(r'\text{value}'), Quantity('V_s', 'V')], (x) => x[0] / 255 * x[1],
          example: [value, vs]),
      mistakes: [
        Mistake(value / 100 * vs, px('analogWrite() goes from 0 to 255, not 0 to 100. Duty cycle = value ÷ 255.')),
        Mistake(value / 255, px('That is the duty cycle (a fraction). Multiply by the supply voltage.')),
        Mistake(value / 1023 * vs, px('1023 is the analogRead() range. analogWrite() is 8-bit: 0 to 255.')),
      ],
      solution: steps([
        tex(r'D = \dfrac{#0}{255} = #1', [value, value / 255]),
        tex(r'V_\text{avg} = D \times V_s = #0 \times #1 = #2\ \text{V}', [value / 255, vs, avg]),
      ]),
    );
  }),
  PracticeTemplate(
      'pwm.graph',
      'pwm',
      PracticeKind.graph,
      (r) => graphChangeQuestion(
            r,
            prompt: px(
                'The graph shows the average output voltage against duty cycle for a 5 V supply. Which graph is right for a **12 V** supply?'),
            xLabel: px('duty cycle'),
            yLabel: 'V_avg',
            before: Curve.fn((d) => 5 * d, 1),
            options: [
              (Curve.fn((d) => 12 * d, 1), px(r'$V_\text{avg} = D\,V_s$: still a straight line from zero, now reaching 12 V at 100 %.')),
              (Curve.fn((d) => 5 * d + 7, 1), px('At 0 % duty the output is always off: 0 V, whatever the supply.')),
              (Curve.fn((d) => 5 * d, 1), px('The supply voltage sets the top of the line, so it must change.')),
              (Curve.fn((d) => 12 * d * d, 1), px('The average is proportional to the duty cycle: a straight line.')),
            ],
            solution: px(r'$V_\text{avg} = D \times V_s$: a straight line from 0 V at 0 % to $V_s$ at 100 %.'),
          )),
  PracticeTemplate(
      'pwm.dac',
      'pwm',
      PracticeKind.theory,
      (r) => choiceQuestion(
            r,
            prompt: px('PWM only switches between 0 V and 5 V. Why does it work like an analog output for a motor or an LED?'),
            correct: Choice(px('It switches so fast that the motor (or your eye) only feels the average'),
                why: px("A motor's inertia and our eyes smooth the pulses; adding an RC filter turns PWM into a real DC voltage.")),
            wrong: [
              Choice(px('The pin outputs voltages between 0 and 5 V'), why: px('A digital pin can only be fully on or fully off.')),
              Choice(px('The pulses get taller and shorter'), why: px('The height stays at the supply voltage; only the on-time changes.')),
              Choice(px('The frequency changes with the value'),
                  why: px("On Arduino the frequency is fixed (about 490 Hz); it's the duty cycle that changes.")),
            ],
            solution: px(
                'Average voltage = duty cycle × supply. Fast switching plus a slow load (or a filter) gives a digital-to-analog converter.'),
          )),

  // ───────────────────────────── Build a circuit ─────────────────────────────
  // The student picks real part values; any set that hits the target is right.
  PracticeTemplate('ohm.build', 'ohm', PracticeKind.build, (r) {
    final v = r.pick([5.0, 9.0, 12.0]), rTrue = r.pick([100.0, 150.0, 220.0, 330.0, 470.0, 1000.0]);
    final target = double.parse(num2(v / rTrue * 1000));
    return buildQuestion(
      prompt: px('**Build it:** make a circuit with a {0} V battery and one resistor that draws {1} mA.', [num2(v), num2(target)]),
      answer: BuildAnswer(
        layout: CircuitLayout.single,
        supply: v,
        parts: const [BuildPart('R', 'Ω', resistorKit)],
        resultLabel: 'I',
        unit: 'mA',
        measure: (p) => v / p[0] * 1000,
        target: target,
        tooHigh: px(r'Too much current: pick a **bigger** resistor ($I = V/R$).'),
        tooLow: px(r'Too little current: pick a **smaller** resistor ($I = V/R$).'),
        example: [rTrue],
      ),
      formula: Formula(
          r'R = \dfrac{V}{I}', const Quantity('R', 'Ω'), const [Quantity('V', 'V'), Quantity('I', 'mA')], (x) => x[0] / (x[1] / 1000),
          example: [v, target]),
      solution: steps([
        tex(r'R = \dfrac{V}{I} = \dfrac{#0}{#1\ \text{A}} \approx #2\ \Omega', [v, target / 1000, v / (target / 1000)]),
        px('One part that works: {0}.', ['R = ${num2(rTrue)} Ω']),
      ]),
    );
  }),
  PracticeTemplate('led.build', 'led', PracticeKind.build, (r) {
    final (name, vf) = _ledPick(r);
    final vs = r.pick([5.0, 9.0, 12.0]);
    // Only resistors that give a safe, visible current (5–25 mA).
    final fits = [
      for (final x in const [100.0, 150.0, 220.0, 330.0, 470.0, 680.0, 1000.0])
        if ((vs - vf) / x >= 0.005 && (vs - vf) / x <= 0.025) x
    ];
    final rTrue = r.pick(fits);
    final target = double.parse(num2((vs - vf) / rTrue * 1000));
    return buildQuestion(
      prompt: px('**Build it:** a {0} LED (V_f = {1} V) runs from a {2} V supply. Pick the resistor that gives it {3} mA.',
          [name, num2(vf), num2(vs), num2(target)]),
      answer: BuildAnswer(
        layout: CircuitLayout.led,
        supply: vs,
        parts: const [BuildPart('R', 'Ω', resistorKit)],
        resultLabel: 'I',
        unit: 'mA',
        measure: (p) => (vs - vf) / p[0] * 1000,
        target: target,
        tooHigh: px('Too much current: the LED could burn out. Pick a **bigger** resistor.'),
        tooLow: px('Too little current: the LED is dim. Pick a **smaller** resistor.'),
        diagnose: (p) => _near(vs / p[0] * 1000, target)
            ? px(r'Remember the LED uses $V_f$: only $V_s - V_f$ is left across the resistor.')
            : null,
        example: [rTrue],
      ),
      formula: Formula(r'R = \dfrac{V_s - V_f}{I}', const Quantity('R', 'Ω'),
          const [Quantity('V_s', 'V'), Quantity('V_f', 'V'), Quantity('I', 'mA')], (x) => (x[0] - x[1]) / (x[2] / 1000),
          example: [vs, vf, target]),
      solution: steps([
        tex(r'R = \dfrac{V_s - V_f}{I} = \dfrac{#0 - #1}{#2\ \text{A}} \approx #3\ \Omega', [vs, vf, target / 1000, (vs - vf) / (target / 1000)]),
        px('One part that works: {0}.', ['R = ${num2(rTrue)} Ω']),
      ]),
    );
  }),
  PracticeTemplate('sp.buildSeries', 'series-parallel', PracticeKind.build, (r) {
    final a = r.pick([100.0, 220.0, 330.0, 470.0, 680.0, 1000.0]), b = r.pick([100.0, 150.0, 220.0, 330.0, 1000.0, 2200.0]);
    final target = a + b;
    return buildQuestion(
      prompt: px('**Build it:** pick two resistors that give a total of {0} Ω when they are connected **in series**.', [num2(target, 4)]),
      answer: BuildAnswer(
        layout: CircuitLayout.series,
        supply: 9,
        parts: const [BuildPart('R₁', 'Ω', resistorKit), BuildPart('R₂', 'Ω', resistorKit)],
        resultLabel: 'R_total',
        unit: 'Ω',
        measure: (p) => p[0] + p[1],
        target: target,
        tooHigh: px(r'Too big: in series the total is $R_1 + R_2$, so pick smaller resistors.'),
        tooLow: px(r'Too small: in series the total is $R_1 + R_2$, so pick bigger resistors.'),
        diagnose: (p) => _near(p[0] * p[1] / (p[0] + p[1]), target) ? _worksForParallel() : null,
        example: [a, b],
      ),
      formula: Formula(r'R_\text{total} = R_1 + R_2', const Quantity(r'R_\text{total}', 'Ω'),
          const [Quantity('R_1', 'Ω'), Quantity('R_2', 'Ω')], (x) => x[0] + x[1],
          example: [a, b]),
      solution: steps([
        tex(r'R_\text{total} = R_1 + R_2 = #0 + #1 = #2\ \Omega', [a, b, target]),
        px('One pair that works: {0}. Other pairs that add up to the same total work too.', ['${num2(a)} Ω + ${num2(b)} Ω']),
      ]),
    );
  }),
  PracticeTemplate('sp.buildParallel', 'series-parallel', PracticeKind.build, (r) {
    final a = r.pick([100.0, 220.0, 330.0, 470.0, 1000.0]), b = r.pick([100.0, 150.0, 220.0, 470.0, 680.0, 1000.0]);
    final target = double.parse(num2(a * b / (a + b)));
    return buildQuestion(
      prompt: px('**Build it:** pick two resistors that give a total of {0} Ω when they are connected **in parallel**.', [num2(target)]),
      answer: BuildAnswer(
        layout: CircuitLayout.parallel,
        supply: 9,
        parts: const [BuildPart('R₁', 'Ω', resistorKit), BuildPart('R₂', 'Ω', resistorKit)],
        resultLabel: 'R_total',
        unit: 'Ω',
        measure: (p) => p[0] * p[1] / (p[0] + p[1]),
        target: target,
        tooHigh: px('Too big: pick smaller resistors. In parallel the total is always smaller than the smallest resistor.'),
        tooLow: px('Too small: pick bigger resistors. In parallel the total is always smaller than the smallest resistor.'),
        diagnose: (p) => _near(p[0] + p[1], target) ? _worksForSeries() : null,
        example: [a, b],
      ),
      formula: Formula(r'R_\text{total} = \dfrac{R_1 R_2}{R_1 + R_2}', const Quantity(r'R_\text{total}', 'Ω'),
          const [Quantity('R_1', 'Ω'), Quantity('R_2', 'Ω')], (x) => x[0] * x[1] / (x[0] + x[1]),
          example: [a, b]),
      solution: steps([
        tex(r'R_\text{total} = \dfrac{R_1 R_2}{R_1 + R_2} = \dfrac{#0 \times #1}{#0 + #1} = #2\ \Omega', [a, b, a * b / (a + b)]),
        px('One pair that works: {0}.', ['${num2(a)} Ω ∥ ${num2(b)} Ω']),
      ]),
    );
  }),
  PracticeTemplate('sp.buildCurrent', 'series-parallel', PracticeKind.build, (r) {
    final series = r.nextBool(), v = r.pick([5.0, 9.0, 12.0]);
    final a = r.pick([100.0, 220.0, 330.0, 470.0, 1000.0]), b = r.pick([100.0, 150.0, 220.0, 470.0, 1000.0]);
    double total(List<double> p, bool s) => s ? p[0] + p[1] : p[0] * p[1] / (p[0] + p[1]);
    final target = double.parse(num2(v / total([a, b], series) * 1000));
    return buildQuestion(
      prompt: series
          ? px('**Build it:** a {0} V battery feeds two resistors **in series**. Pick them so the battery supplies {1} mA.',
              [num2(v), num2(target)])
          : px('**Build it:** a {0} V battery feeds two resistors **in parallel**. Pick them so the battery supplies {1} mA.',
              [num2(v), num2(target)]),
      answer: BuildAnswer(
        layout: series ? CircuitLayout.series : CircuitLayout.parallel,
        supply: v,
        parts: const [BuildPart('R₁', 'Ω', resistorKit), BuildPart('R₂', 'Ω', resistorKit)],
        resultLabel: 'I',
        unit: 'mA',
        measure: (p) => v / total(p, series) * 1000,
        target: target,
        tooHigh: px('Too much current: the total resistance is too small. Pick bigger resistors.'),
        tooLow: px('Too little current: the total resistance is too big. Pick smaller resistors.'),
        diagnose: (p) => _near(v / total(p, !series) * 1000, target) ? (series ? _worksForParallel() : _worksForSeries()) : null,
        example: [a, b],
      ),
      formula: Formula(r'R_\text{total} = \dfrac{V}{I}', const Quantity(r'R_\text{total}', 'Ω'),
          const [Quantity('V', 'V'), Quantity('I', 'mA')], (x) => x[0] / (x[1] / 1000),
          example: [v, target]),
      solution: steps([
        px('First find the total resistance the battery must see:'),
        tex(r'R_\text{total} = \dfrac{V}{I} = \dfrac{#0}{#1\ \text{A}} \approx #2\ \Omega', [v, target / 1000, v / (target / 1000)]),
        series ? tex(r'\text{Series: } R_1 + R_2 = R_\text{total}') : tex(r'\text{Parallel: } \dfrac{R_1 R_2}{R_1 + R_2} = R_\text{total}'),
        px('One pair that works: {0}.', ['${num2(a)} Ω, ${num2(b)} Ω']),
      ]),
    );
  }),
  PracticeTemplate('divider.build', 'voltage-divider', PracticeKind.build, (r) {
    final vin = r.pick([5.0, 9.0, 12.0]);
    final r1 = r.pick([1000.0, 2200.0, 3300.0, 4700.0, 10000.0]), r2 = r.pick([1000.0, 2200.0, 4700.0, 10000.0]);
    final target = double.parse(num2(vin * r2 / (r1 + r2)));
    return buildQuestion(
      prompt: px('**Build it:** make a voltage divider that turns {0} V into V_out = {1} V. V_out is across R₂, the bottom resistor.',
          [num2(vin), num2(target)]),
      answer: BuildAnswer(
        layout: CircuitLayout.divider,
        supply: vin,
        parts: const [BuildPart('R₁', 'Ω', resistorKit), BuildPart('R₂', 'Ω', resistorKit)],
        resultLabel: 'V_out',
        unit: 'V',
        measure: (p) => vin * p[1] / (p[0] + p[1]),
        target: target,
        tooHigh: px('V_out is too high: make R₂ smaller or R₁ bigger.'),
        tooLow: px('V_out is too low: make R₂ bigger or R₁ smaller.'),
        diagnose: (p) => _near(vin * p[0] / (p[0] + p[1]), target)
            ? px('Swap them: that pair gives the target across R₁, but V_out is across the **bottom** resistor R₂.')
            : null,
        example: [r1, r2],
      ),
      formula: Formula(r'V_\text{out} = V_\text{in}\dfrac{R_2}{R_1 + R_2}', const Quantity(r'V_\text{out}', 'V'),
          const [Quantity(r'V_\text{in}', 'V'), Quantity('R_1', 'Ω'), Quantity('R_2', 'Ω')], (x) => x[0] * x[2] / (x[1] + x[2]),
          example: [vin, r1, r2]),
      solution: steps([
        tex(r'V_\text{out} = V_\text{in}\dfrac{R_2}{R_1 + R_2} = #0 \times \dfrac{#1}{#2 + #1} = #3\ \text{V}',
            [vin, r2, r1, vin * r2 / (r1 + r2)]),
        px('One pair that works: {0}.', ['R₁ = ${num2(r1)} Ω, R₂ = ${num2(r2)} Ω']),
      ]),
    );
  }),
  PracticeTemplate('rc.build', 'rc-circuit', PracticeKind.build, (r) {
    final res = r.pick([1000.0, 2200.0, 4700.0, 10000.0, 22000.0, 47000.0]), cuf = r.pick([1.0, 10.0, 22.0, 47.0, 100.0]);
    final target = double.parse(num2(res * cuf / 1000));
    return buildQuestion(
      prompt: px('**Build it:** pick a resistor and a capacitor so the time constant is τ = {0} ms.', [num2(target)]),
      answer: BuildAnswer(
        layout: CircuitLayout.rc,
        supply: 5,
        parts: const [BuildPart('R', 'Ω', resistorKit), BuildPart('C', 'μF', capacitorKit)],
        resultLabel: 'τ',
        unit: 'ms',
        measure: (p) => p[0] * p[1] / 1000,
        target: target,
        tooHigh: px(r'Too slow: $\tau = RC$, so make R or C smaller.'),
        tooLow: px(r'Too fast: $\tau = RC$, so make R or C bigger.'),
        example: [res, cuf],
      ),
      formula: Formula(
          r'\tau = R C', const Quantity(r'\tau', 'ms'), const [Quantity('R', 'Ω'), Quantity('C', 'μF')], (x) => x[0] * x[1] / 1000,
          example: [res, cuf]),
      solution: steps([
        tex(r'\tau = RC = #0 \times #1\times10^{-6} = #2\ \text{ms}', [res, cuf, res * cuf / 1000]),
        px('One pair that works: {0}. Many others give the same product RC.', ['R = ${num2(res)} Ω, C = ${num2(cuf)} μF']),
      ]),
    );
  }),
  PracticeTemplate('bjt.build', 'transistor', PracticeKind.build, (r) {
    final vpin = r.pick([3.3, 5.0]), beta = r.pick([100.0, 150.0, 200.0]), rb = r.pick([2200.0, 4700.0, 10000.0, 22000.0, 47000.0]);
    final target = double.parse(num2(beta * (vpin - 0.7) / rb * 1000));
    return buildQuestion(
      prompt: px(
          '**Build it:** a {0} V Arduino pin drives an NPN transistor (β = {1}, V_BE = 0.7 V) that switches a motor drawing {2} mA. Find the **largest** base resistor R_B that still gives just enough base current for {2} mA.',
          [num2(vpin), num2(beta), num2(target)]),
      answer: BuildAnswer(
        layout: CircuitLayout.transistor,
        supply: vpin,
        parts: const [BuildPart('R_B', 'Ω', resistorKit)],
        resultLabel: 'I_C',
        unit: 'mA',
        measure: (p) => beta * (vpin - 0.7) / p[0] * 1000,
        target: target,
        tooHigh: px('Too much collector current: a **bigger** R_B lets less base current in.'),
        tooLow: px('Too little collector current: a **smaller** R_B lets more base current in.'),
        diagnose: (p) => _near(beta * vpin / p[0] * 1000, target)
            ? px(r'Remember the 0.7 V the base–emitter junction uses: $I_B = (V_\text{pin} - 0.7)/R_B$.')
            : null,
        example: [rb],
      ),
      formula: Formula(
          r'R_B = \dfrac{\beta\,(V_\text{pin} - V_{BE})}{I_C}',
          const Quantity('R_B', 'Ω'),
          const [Quantity(r'\beta'), Quantity(r'V_\text{pin}', 'V'), Quantity('V_{BE}', 'V', 0.7), Quantity('I_C', 'mA')],
          (x) => x[0] * (x[1] - x[2]) / (x[3] / 1000),
          example: [beta, vpin, 0.7, target]),
      solution: steps([
        tex(r'I_B = \dfrac{I_C}{\beta} = \dfrac{#0\ \text{mA}}{#1} = #2\ \text{mA}', [target, beta, target / beta]),
        tex(r'R_B = \dfrac{V_\text{pin} - V_{BE}}{I_B} = \dfrac{#0 - 0.7}{#1\ \text{A}} \approx #2\ \Omega',
            [vpin, target / beta / 1000, rb]),
        px('This R_B only just turns the transistor on. A real switch should be fully on (saturated), so engineers pick an R_B about 5–10× smaller to give extra base current, e.g. {0} Ω or less. The diode D across the motor protects the transistor when it switches off.',
            [num2(rb / 10)]),
      ]),
    );
  }),
];

/// A common LED colour (its name, ready to show) and its forward voltage, as in the LED lab.
(String, double) _ledPick(math.Random r) => switch (r.nextInt(3)) {
      0 => (px('red'), 2.0),
      1 => (px('green'), 2.2),
      _ => (px('blue'), 3.0),
    };

/// True when [x] is within 3 % of [target] (the same tolerance as a build answer).
bool _near(double x, double target) => (x - target).abs() <= 0.03 * target.abs();

String _worksForParallel() => px(r'That pair works for **parallel**, but these resistors are in series: the total is $R_1 + R_2$.');
String _worksForSeries() => px(r'That pair works for **series**, but these resistors are in parallel: the total is $R_1R_2/(R_1+R_2)$.');
