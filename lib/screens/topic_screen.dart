import 'package:flutter/material.dart';

import '../audio/sound.dart';
import '../models/topic.dart';
import '../widgets/code_explainer.dart';
import '../widgets/controls.dart';
import '../widgets/tex.dart';

class TopicScreen extends StatelessWidget {
  const TopicScreen({super.key, required this.topic});
  final Topic topic;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(topic.title), actions: [if (soundSupported) const _SoundButton()]),
      body: LayoutBuilder(builder: (context, box) {
        final labWidget = LabDescription(
          description: 'Interactive drawing for ${topic.title}. ${topic.summary}',
          child: Builder(builder: topic.builder),
        );
        final tryList = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, t) in topic.tryThis.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  CircleAvatar(radius: 11, child: Text('${i + 1}', style: const TextStyle(fontSize: 11))),
                  const SizedBox(width: 10),
                  Expanded(child: Text(t)),
                ]),
              ),
          ],
        );

        // Phones: drawing pinned on top, everything else in tabs (see LabLayout).
        if (box.maxWidth < 700) {
          return PhoneTabs(
            tabs: [
              PhoneTab('Formulas', Icons.functions, [_Header(topic), _FormulaCard(topic.formulas)]),
              PhoneTab('Try this', Icons.explore_outlined, [tryList]),
              PhoneTab('Variables', Icons.list_alt, [_VariableTable(topic.variables)]),
              if (topic.assumptions.isNotEmpty)
                PhoneTab('Assumptions', Icons.rule, [_Assumptions(topic.assumptions)]),
              if (topic.realWorld != null)
                PhoneTab('Why it matters', Icons.precision_manufacturing_outlined, [Text(topic.realWorld!)]),
              if (topic.code != null) PhoneTab('Code', Icons.code, [CodeExplainer(code: topic.code!)]),
            ],
            child: labWidget,
          );
        }

        final lab = _Section(
          icon: Icons.science_outlined,
          title: 'Interactive lab',
          subtitle: 'Move the sliders and watch the picture and the numbers change.',
          child: labWidget,
        );
        final side = <Widget>[
          _Section(icon: Icons.explore_outlined, title: 'Try this', child: tryList),
          _Section(icon: Icons.functions, title: 'What each variable means', child: _VariableTable(topic.variables)),
          if (topic.assumptions.isNotEmpty)
            _Section(icon: Icons.rule, title: 'Assumptions & approximations', child: _Assumptions(topic.assumptions)),
          if (topic.realWorld != null)
            _Section(icon: Icons.precision_manufacturing_outlined, title: 'Why roboticists care', child: Text(topic.realWorld!)),
          if (topic.code != null)
            _Section(icon: Icons.code, title: 'Code it', child: CodeExplainer(code: topic.code!)),
        ];

        if (box.maxWidth >= 1050) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 10, 32), children: [
                  _Header(topic),
                  _FormulaCard(topic.formulas),
                  lab,
                ]),
              ),
              Expanded(
                flex: 2,
                child: ListView(padding: const EdgeInsets.fromLTRB(10, 12, 20, 32), children: side),
              ),
            ],
          );
        }
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [_Header(topic), _FormulaCard(topic.formulas), lab, ...side],
            ),
          ),
        );
      }),
    );
  }
}

/// Turns the lab sound effects on and off (shared by every topic).
class _SoundButton extends StatelessWidget {
  const _SoundButton();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: soundOn,
      builder: (context, on, _) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: on
            ? FilledButton.tonalIcon(
                onPressed: toggleSound, icon: const Icon(Icons.volume_up), label: const Text('Sound on'))
            : OutlinedButton.icon(
                onPressed: toggleSound, icon: const Icon(Icons.volume_off), label: const Text('Sound')),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.topic);
  final Topic topic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(spacing: 8, children: [
            Chip(avatar: Icon(topic.track.icon, size: 16), label: Text(topic.track.title), visualDensity: VisualDensity.compact),
            Chip(label: Text(levelLabel(topic.level)), visualDensity: VisualDensity.compact),
          ]),
          const SizedBox(height: 6),
          Text(topic.summary, style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _FormulaCard extends StatelessWidget {
  const _FormulaCard(this.formulas);
  final List<String> formulas;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(colors: [
          theme.colorScheme.primaryContainer,
          theme.colorScheme.tertiaryContainer.withValues(alpha: 0.7),
        ]),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('KEY FORMULAS', style: theme.textTheme.labelSmall?.copyWith(letterSpacing: 1.4, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final f in formulas)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: TexLine(
                f,
                style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.onPrimaryContainer),
              ),
            ),
        ],
      ),
    );
  }
}

/// Where the model stops being true: approximations, idealisations and what was left out.
class _Assumptions extends StatelessWidget {
  const _Assumptions(this.items);
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Every formula is a model. This one assumes:',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 8),
        for (final a in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(Icons.info_outline, size: 18, color: theme.colorScheme.tertiary),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(a)),
            ]),
          ),
      ],
    );
  }
}

class _VariableTable extends StatelessWidget {
  const _VariableTable(this.vars);
  final List<Variable> vars;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        for (final v in vars)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 72,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: TexText(symbolToTex(v.symbol),
                        style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text.rich(TextSpan(children: [
                      TextSpan(text: v.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      if (v.unit != '—') TextSpan(text: '   [${v.unit}]', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
                    ])),
                    Text(v.meaning, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  ]),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, required this.child, this.subtitle});
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800))),
            ]),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle!, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ],
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
