# Contributing to RoboPhysics Lab

Thank you for helping make physics and robotics easier to *see*. Every kind of help counts:

- **Found a mistake** in a formula, explanation or code example? Open an issue and say which topic.
- **Have an idea for a topic?** Open an issue describing the formula and what the visual should show.
- **Accessibility improvements** (contrast, screen reader labels, larger text, colour-blind-safe palettes) are especially welcome.
- **Translations** of the lesson text in `lib/data/topics.dart` and `lib/data/more_topics.dart`.

## Adding a new topic

1. **Write the lab.** Create a widget with sliders and a `CustomPainter` in `lib/visualizers/`.
   - Static picture: copy `torque_lab.dart`.
   - Animated picture: copy `pendulum_lab.dart` (it uses `SimClock` for time).
   - Circuit: copy a lab from `circuit_basics_labs.dart`.
   - Helpers in `common.dart`: `Graph` for time plots, `WorldView` for metre-based drawings, `drawArrow`, `drawText`, `drawDashedLine`.
   - Helpers in `circuit.dart`: `drawWire`, `drawCurrentDots`, `drawResistor`, `drawBattery`, `drawCapacitor`, `drawSwitch`,
     `drawLamp`, `drawLed`, `drawMotor`, `drawNpn`, `drawGround`, `drawMeter`.
   - Use `ParamSlider`, `ReadoutBar` and `CanvasBox` from `widgets/controls.dart`. They make the lab readable by screen readers
     automatically. If your lab draws its own canvas (not `CanvasBox`), wrap it in `Semantics(image: true, label: ...)`
     and make sure every value you can drag on the canvas also has a slider.
2. **Add the lesson.** Add a `Topic(...)` entry to the right list:
   - `lib/data/topics.dart`: the original physics, kinematics and PID topics.
   - `lib/data/more_topics.dart`: `extraPhysicsTopics`, `electronicsTopics` and `dynamicsTopics`.

   Each entry needs:
   - `track`: `Track.physics`, `Track.electronics`, `Track.robotics` or `Track.dynamics`.
   - `level`: 1 junior high, 2 high school, 3 university, 4 advanced university. Topics are sorted by track, then level.
   - `id`: a short lowercase name. It becomes the topic's link, e.g. `#/topic/my-topic`.
   - `formulas`: the key equations.
   - `variables`: symbol, name, unit and a one-line meaning for each.
   - `tryThis`: 2–4 short experiments that lead to the main insight.
   - `realWorld`: why roboticists care (optional).
   - `code`: a `CodeExample` with a plain-English note on each important line (optional).
3. **Test the physics.** If the lab has a model class (like `NpnState` or `EnergyRun`), add a check to
   `test/widget_test.dart` that it gives the textbook answer.

## Before opening a pull request

```bash
flutter analyze   # must print "No issues found!"
flutter test      # every topic is rendered automatically at desktop and phone sizes
```

Keep explanations short and concrete, and write for the level you tagged the topic with.
