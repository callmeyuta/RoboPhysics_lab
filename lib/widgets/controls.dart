import 'package:flutter/material.dart';

import '../l10n/app_language.dart';

import '../visualizers/common.dart';
import '../audio/sound.dart';
import 'tex.dart';

/// A labelled slider for one variable of a formula.
class ParamSlider extends StatelessWidget {
  const ParamSlider({
    super.key,
    required this.symbol,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.unit = '',
    this.decimals = 1,
    this.color,
  });

  final String symbol;
  final String label;
  final double value;
  final double min;
  final double max;
  final String unit;
  final int decimals;
  final Color? color;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = color ?? theme.colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 34),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                alignment: Alignment.center,
                child: TexText(symbolToTex(symbol), style: TextStyle(fontSize: 15, color: accent)),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(label, style: theme.textTheme.bodyMedium, overflow: TextOverflow.ellipsis)),
              Text(
                '${fmt(value, decimals)} $unit',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: accent,
              thumbColor: accent,
              overlayColor: accent.withValues(alpha: 0.12),
              trackHeight: 4,
            ),
            // Screen readers announce e.g. "Battery voltage, V: 6.0 V" and the new value while sliding.
            child: MergeSemantics(child: Semantics(
              label: '$label, $symbol',
              child: Slider(
                value: value.clamp(min, max),
                min: min,
                max: max,
                onChanged: onChanged,
                semanticFormatterCallback: (v) => '${fmt(v, decimals)} $unit'.trim(),
              ),
            )),
          ),
        ],
      ),
    );
  }
}

/// One computed result shown under a visualizer.
class Readout {
  const Readout(this.label, this.value, {this.unit = '', this.color});
  final String label;
  final String value;
  final String unit;
  final Color? color;
}

class ReadoutBar extends StatelessWidget {
  const ReadoutBar({super.key, required this.items, this.oneRow = false});
  final List<Readout> items;

  /// All results in a single row (used on phones inside a sideways scroller).
  final bool oneRow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final children = [
        for (final r in items)
          // Read each result as one phrase: "Current: 60 mA".
          MergeSemantics(child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
              border: r.color == null ? null : Border(left: BorderSide(color: r.color!, width: 3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(r.label, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                const SizedBox(height: 2),
                Text.rich(
                  TextSpan(children: [
                    TextSpan(
                      text: r.value,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: r.color,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (r.unit.isNotEmpty) TextSpan(text: ' ${r.unit}', style: theme.textTheme.bodySmall),
                  ]),
                ),
              ],
            ),
          )),
    ];
    if (oneRow) {
      return Row(children: [
        for (final (i, c) in children.indexed) ...[if (i > 0) const SizedBox(width: 8), c],
      ]);
    }
    return Wrap(spacing: 8, runSpacing: 8, children: children);
  }
}

/// Rounded canvas box that hosts a [CustomPainter].
class CanvasBox extends StatelessWidget {
  const CanvasBox({super.key, required this.painter, this.aspectRatio = 16 / 10, this.semanticLabel});
  final CustomPainter painter;
  final double aspectRatio;

  /// What the drawing shows, for screen readers. Defaults to the topic's description (see [LabDescription]).
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final label = semanticLabel ?? LabDescription.of(context) ?? context.tr('drawing.fallback');
    return Semantics(
      image: true,
      label: '$label The numbers next to the sliders and in the results describe what the drawing shows.',
      child: ExcludeSemantics(child: _box(context)),
    );
  }

  Widget _box(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: ColoredBox(
          color: VizColors.of(context).background,
          child: CustomPaint(painter: painter, child: const SizedBox.expand()),
        ),
      ),
    );
  }
}

/// Gives every drawing inside a lab a default screen-reader description.
class LabDescription extends InheritedWidget {
  const LabDescription({super.key, required this.description, required super.child});
  final String description;

  static String? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LabDescription>()?.description;

  @override
  bool updateShouldNotify(LabDescription oldWidget) => description != oldWidget.description;
}

/// Play / pause / restart buttons for animated labs.
class PlaybackBar extends StatelessWidget {
  const PlaybackBar({super.key, required this.clock});
  final SimClock clock;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: clock,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton.filledTonal(
            tooltip: clock.running ? context.tr('pause') : context.tr('play'),
            onPressed: clock.toggle,
            icon: Icon(clock.running ? Icons.pause_rounded : Icons.play_arrow_rounded),
          ),
          const SizedBox(width: 4),
          IconButton(tooltip: context.tr('restart'), onPressed: clock.reset, icon: const Icon(Icons.replay_rounded)),
        ],
      ),
    );
  }
}

/// Single-choice segmented control.
class ChoiceRow<T> extends StatelessWidget {
  const ChoiceRow({super.key, required this.label, required this.value, required this.options, required this.onChanged});
  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<T>(
              showSelectedIcon: false,
              segments: [
                for (final e in options.entries) ButtonSegment<T>(value: e.key, label: Text(e.value)),
              ],
              selected: {value},
              onSelectionChanged: (s) => onChanged(s.first),
            ),
          ),
        ],
      ),
    );
  }
}

class ToggleRow extends StatelessWidget {
  const ToggleRow({super.key, required this.label, required this.value, required this.onChanged, this.subtitle});
  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(label),
      subtitle: subtitle == null ? null : Text(subtitle!),
      value: value,
      onChanged: onChanged,
    );
  }
}

/// Standard arrangement: canvas, toolbar, live results, then controls.
class LabLayout extends StatelessWidget {
  const LabLayout({super.key, required this.canvas, this.toolbar, this.readouts = const [], this.controls = const [], this.sounds = const []});
  final Widget canvas;

  /// Live sound effects (played only when the student turns sound on).
  final List<SoundSpec> sounds;
  final Widget? toolbar;
  final List<Readout> readouts;
  final List<Widget> controls;

  @override
  Widget build(BuildContext context) {
    final body = _body(context);
    return sounds.isEmpty ? body : SoundDriver(specs: sounds, child: body);
  }

  Widget _body(BuildContext context) {
    final phone = PhoneTabs.of(context);
    if (phone != null) return _phone(context, phone);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        canvas,
        if (toolbar != null) ...[const SizedBox(height: 8), toolbar!],
        if (readouts.isNotEmpty) ...[const SizedBox(height: 12), ReadoutBar(items: readouts)],
        const SizedBox(height: 8),
        ...controls,
      ],
    );
  }

  /// Phone layout: the drawing and results stay pinned on top; controls and lesson text live in tabs below,
  /// so students can watch the picture while they move a slider instead of scrolling up and down.
  Widget _phone(BuildContext context, PhoneTabs phone) {
    final theme = Theme.of(context);
    final height = MediaQuery.sizeOf(context).height;
    final tabs = [
      PhoneTab(context.tr('tab.controls'), Icons.tune, [...controls]),
      ...phone.tabs,
    ];
    return DefaultTabController(
      length: tabs.length,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              // Keep the drawing to at most ~42% of the screen so the tabs always have room.
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: height * 0.42),
                child: Align(heightFactor: 1, child: canvas),
              ),
              if (toolbar != null) ...[const SizedBox(height: 4), toolbar!],
              if (readouts.isNotEmpty) ...[
                const SizedBox(height: 8),
                SingleChildScrollView(scrollDirection: Axis.horizontal, child: ReadoutBar(items: readouts, oneRow: true)),
              ],
            ]),
          ),
          Material(
            color: theme.colorScheme.surface,
            child: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [for (final t in tabs) Tab(height: 44, icon: null, child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(t.icon, size: 18), const SizedBox(width: 6), Text(t.label)]))],
            ),
          ),
          Expanded(
            child: TabBarView(children: [
              for (final t in tabs)
                ListView(padding: const EdgeInsets.fromLTRB(14, 10, 14, 32), children: t.children),
            ]),
          ),
        ],
      ),
    );
  }
}

/// One tab under the drawing on phones.
class PhoneTab {
  const PhoneTab(this.label, this.icon, this.children);
  final String label;
  final IconData icon;
  final List<Widget> children;
}

/// Provided by the topic screen on narrow screens: the lesson tabs [LabLayout] shows after "Controls".
class PhoneTabs extends InheritedWidget {
  const PhoneTabs({super.key, required this.tabs, required super.child});
  final List<PhoneTab> tabs;

  static PhoneTabs? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<PhoneTabs>();

  @override
  bool updateShouldNotify(PhoneTabs oldWidget) => tabs != oldWidget.tabs;
}
