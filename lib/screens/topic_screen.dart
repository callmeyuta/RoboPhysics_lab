import 'package:flutter/material.dart';

import '../models/topic.dart';
import '../widgets/code_explainer.dart';
import '../widgets/controls.dart';

class TopicScreen extends StatelessWidget {
  const TopicScreen({super.key, required this.topic});
  final Topic topic;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(topic.title)),
      body: LayoutBuilder(builder: (context, box) {
        final lab = _Section(
          icon: Icons.science_outlined,
          title: 'Interactive lab',
          subtitle: 'Move the sliders and watch the picture and the numbers change.',
          child: LabDescription(
            description: 'Interactive drawing for ${topic.title}. ${topic.summary}',
            child: Builder(builder: topic.builder),
          ),
        );
        final side = <Widget>[
          _Section(
            icon: Icons.explore_outlined,
            title: 'Try this',
            child: Column(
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
            ),
          ),
          _Section(icon: Icons.functions, title: 'What each variable means', child: _VariableTable(topic.variables)),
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
              child: SelectableText(
                f,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
        ],
      ),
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
                  width: 64,
                  child: Text(v.symbol,
                      style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w800)),
                ),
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
