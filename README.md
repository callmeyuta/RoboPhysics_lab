# RoboPhysics Lab

**Interactive visual aids for learning physics, electronics, robot kinematics and robot dynamics.**

▶ **Try it in your browser, no install needed:** https://callmeyuta.github.io/RoboPhysics_lab/

## Why this exists

Many people learn best by *seeing*. A formula like `R = v₀²·sin 2θ / g` is just symbols on a page until you
watch the curve stretch as you raise the speed, or flatten as you lower the angle.

RoboPhysics Lab is a free, open-source tool for students and researchers who need a visual aid to learn
at the same pace as everyone else. Every formula comes with a picture you can change: move a slider and the
drawing, the graph and the numbers all update at once, so you can see *what each variable does*.

## What's inside

**26 topics in 4 tracks**, from junior high school to advanced university. Each topic has:

- **Key formulas**, written out in full.
- **An interactive lab**: sliders for every variable, with an animated drawing and live results.
- **"Try this" experiments** that guide you to the important insight.
- **What each variable means**, with its unit.
- **Why roboticists care**: a real-world robotics use.
- **Annotated code** (Arduino and Python): tap any line to see what it does, plus the inputs the code needs and practical tips.

### Levels

Every topic is tagged with a level (shown as ●○○○ dots). Use the level chips on the home page to filter:

| Dots | Level | Roughly |
|------|-------|---------|
| ●○○○ | Junior high | ages 12–15, no algebra beyond `a = b × c` |
| ●●○○ | High school | algebra, trigonometry, basic graphs |
| ●●●○ | University | vectors, matrices, simple differential equations |
| ●●●● | Advanced university | dynamics with matrices, control design |

### Link straight to one topic

Every topic has its own address, so a teacher can share a single lab:
`https://callmeyuta.github.io/RoboPhysics_lab/#/topic/<id>`, for example `#/topic/ohm` or `#/topic/projectile`.
The **id** column below lists them.

### Physics foundations

| Topic | Level | id | What you can see |
|-------|-------|----|------------------|
| Speed, distance & time (`d = v·t`) | ●○○○ | `speed` | Two runners racing, with a head start and a distance–time graph that marks the overtake |
| Torque & levers (`τ = rF sin φ`) | ●○○○ | `torque` | A lever arm with the force split into its useful and wasted parts |
| Motion with constant acceleration (`v = u + at`) | ●●○○ | `kinematics` | A car on a track with live position and velocity graphs; area under v–t shown as displacement |
| Newton's 2nd law & friction (`F = ma`) | ●●○○ | `newton` | A free-body diagram where friction holds the block until the push wins |
| Projectile motion | ●●○○ | `projectile` | The parabola changing with speed, angle, height and gravity (Earth, Moon, Mars, Jupiter) |
| Waves (`v = fλ`) | ●●○○ | `waves` | An animated wave with wavelength and amplitude marked; add a second wave for superposition |
| Simple pendulum (`T = 2π√(L/g)`) | ●●○○ | `pendulum` | A swinging pendulum and its θ(t) graph; proof that mass doesn't change the period |
| Energy conservation (`mgh = ½mv²`) | ●●○○ | `energy` | A cart rolling on a valley track with live kinetic/potential/heat bars; add friction to see energy lost |
| Spring–mass–damper | ●●●○ | `spring` | A bouncing mass and its x(t) graph: under-, critically and over-damped |

### Electronics

| Topic | Level | id | What you can see | Code |
|-------|-------|----|------------------|------|
| Ohm's law (`V = I·R`) | ●○○○ | `ohm` | A lamp circuit with moving current dots and an I–V graph | |
| Series & parallel circuits | ●○○○ | `series-parallel` | Two resistors switched between series and parallel; current and voltage on each | |
| Switches & logic (AND / OR) | ●○○○ | `switch-logic` | Flip two switches; the LED and a truth table show AND vs OR | Arduino |
| Voltage divider | ●●○○ | `voltage-divider` | Two resistors, a V_out gauge, an optional load, and the matching `analogRead` value | Arduino |
| Capacitors & RC circuits (`τ = RC`) | ●●○○ | `rc-circuit` | A capacitor filling up and draining, with the charge curve and the 63 % time constant | Arduino |
| Transistor as a switch | ●●●○ | `transistor` | An NPN driving a motor; watch it move through cutoff, active and saturation | Arduino |
| PWM: controlling motor speed | ●●●○ | `pwm` | A PWM waveform, its average voltage, a dimming LED and a spinning motor | Arduino |

### Robot kinematics

| Topic | Level | id | What you can see | Code |
|-------|-------|----|------------------|------|
| 2D rotation & coordinate frames | ●●●○ | `transforms` | A moving frame with a live transform matrix | Python / NumPy |
| Forward kinematics (2-link arm) | ●●●○ | `forward-kinematics` | Joint sliders, the arm's reachable workspace, a trail of the gripper | Python |
| Inverse kinematics (2-link arm) | ●●●○ | `inverse-kinematics` | Drag a target; the arm solves its own angles (elbow up / down, out of reach) | Python |
| Differential drive | ●●●○ | `diff-drive` | A two-wheeled robot driving arcs, with its turning centre | Python odometry |

### Robot dynamics & control

| Topic | Level | id | What you can see | Code |
|-------|-------|----|------------------|------|
| Gears & gear ratios | ●○○○ | `gears` | Two meshing gears trading speed for torque | |
| Wheels, traction & slopes | ●●○○ | `traction` | A robot on a slope: wheel force, grip limit and gravity, and whether it climbs, slips or rolls back | |
| DC motor torque–speed curve | ●●●○ | `motor-curve` | The motor line, a gearbox and a load; find the operating point or stall | Python |
| Joint torque & servo sizing | ●●●○ | `joint-torque` | An arm holding a load; torque needed vs angle, compared with a servo's rating | Python |
| PID control | ●●●○ | `pid` | Step response with a sudden load; tune Kp, Ki, Kd | Arduino C++ |
| Robot arm dynamics & gravity compensation | ●●●● | `arm-dynamics` | A simulated 2-link arm (`M(q)q̈ + C(q,q̇)q̇ + G(q) = τ`); see PD control sag, then fix it with gravity compensation | Python |

## Run it yourself

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.27 or newer).

```bash
git clone https://github.com/callmeyuta/RoboPhysics_lab.git
cd RoboPhysics_lab
flutter pub get
flutter run -d chrome     # or: -d edge, -d windows, -d macos, or a connected phone
```

Run the tests (every lab is rendered at desktop and phone sizes):

```bash
flutter test
```

**VS Code:** open the folder, install the *Flutter* extension, pick a device in the status bar, press **F5**.

## Project layout

```
lib/
  main.dart                    app + light/dark theme
  data/topics.dart             ALL lesson content: formulas, explanations, code examples
  models/topic.dart            Topic, Variable, CodeExample data classes, tracks and levels
  screens/home_screen.dart     searchable learning path
  screens/topic_screen.dart    formula card, lab, variables, code
  widgets/controls.dart        sliders, readouts, play/pause, canvas box
  widgets/code_explainer.dart  tap-a-line code viewer
  data/more_topics.dart        electronics, dynamics and extra physics topics
  visualizers/common.dart      drawing toolkit: grid, arrows, graphs, simulation clock
  visualizers/circuit.dart     circuit-drawing toolkit: wires, resistors, capacitors, transistors, current dots
  visualizers/*_lab(s).dart    the interactive labs
```

No third-party packages are used: every visual is drawn with Flutter's `CustomPainter`.

## Contributing

New topics, corrections, translations and accessibility improvements are very welcome.
See [CONTRIBUTING.md](CONTRIBUTING.md) for how to add a topic in two steps.

## License

[MIT](LICENSE): free to use, copy, modify and share, including in classes, courses and research.
