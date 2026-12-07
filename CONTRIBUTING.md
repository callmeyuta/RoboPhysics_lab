# Contributing to RoboPhysics Lab

Thank you for helping make physics and robotics easier to *see*. Every kind of help counts:

- **Found a mistake** in a formula, explanation or code example? Open an issue and say which topic.
- **Have an idea for a topic?** Open an issue describing the formula and what the visual should show.
- **Accessibility improvements** (contrast, screen reader labels, larger text, colour-blind-safe palettes) are especially welcome.
- **Translations** of the lesson text in `lib/data/topics.dart`.

## Adding a new topic

1. **Write the lab.** Create `lib/visualizers/my_topic_lab.dart`: a widget with sliders and a `CustomPainter`.
   - Static picture: copy `torque_lab.dart`.
   - Animated picture: copy `pendulum_lab.dart` (it uses `SimClock` for time).
   - Helpers in `common.dart`: `Graph` for time plots, `WorldView` for metre-based drawings, `drawArrow`, `drawText`, `drawDashedLine`.
2. **Add the lesson.** Add a `Topic(...)` entry to `lib/data/topics.dart` with:
   - `formulas`: the key equations.
   - `variables`: symbol, name, unit and a one-line meaning for each.
   - `tryThis`: 2–4 short experiments that lead to the main insight.
   - `realWorld`: why roboticists care (optional).
   - `code`: a `CodeExample` with a plain-English note on each important line (optional).

## Before opening a pull request

```bash
flutter analyze   # must print "No issues found!"
flutter test      # every topic is rendered automatically at desktop and phone sizes
```

Keep explanations short and concrete, and write for a first-year student.
