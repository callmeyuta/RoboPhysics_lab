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

  // ───────────────────────────── Voltage divider ─────────────────────────────
  PracticeTemplate('divider.vout', 'voltage-divider', PracticeKind.calculation, (r) {
    final vin = r.pick([5.0, 9.0, 12.0]), r1 = r.pick([1000.0, 2200.0, 4700.0, 10000.0]), r2 = r.pick([1000.0, 3300.0, 4700.0, 10000.0]);
    final vout = vin * r2 / (r1 + r2);
    return numberQuestion(
      prompt: px('A divider has R₁ = {0} Ω on top and R₂ = {1} Ω at the bottom, fed from {2} V. What is V_out (across R₂)?',
          [num2(r1), num2(r2), num2(vin)]),
      answer: vout,
      unit: 'V',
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
];
