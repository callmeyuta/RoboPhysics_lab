import 'package:flutter/material.dart';

import '../audio/sound.dart';
import '../l10n/app_language.dart';
import '../l10n/lessons.dart';
import '../models/topic.dart';
import '../widgets/code_explainer.dart';
import '../widgets/controls.dart';
import '../widgets/language_picker.dart';
import '../widgets/tex.dart';

class TopicScreen extends StatelessWidget {
  const TopicScreen({super.key, required this.topic});

  /// The topic in English, as defined in lib/data; it is shown in the reader's language.
  final Topic topic;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final topic = localizeTopic(this.topic, lang);
    return Scaffold(
      appBar: AppBar(
        title: Text(topic.title),
        actions: [if (soundSupported) const _SoundButton(), const LanguageButton(), const SizedBox(width: 4)],
      ),
      body: LayoutBuilder(builder: (context, box) {
        final labWidget = LabDescription(
          description: context.tr('topic.labDescription', {'title': topic.title, 'summary': topic.summary}),
          // A new language rebuilds the lab from scratch, so every label and drawing switches.
          child: KeyedSubtree(key: ValueKey(lang), child: Builder(builder: topic.builder)),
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
              PhoneTab(context.tr('tab.formulas'), Icons.functions, [_Header(topic), _FormulaCard(topic.formulas)]),
              PhoneTab(context.tr('tab.tryThis'), Icons.explore_outlined, [tryList]),
              PhoneTab(context.tr('tab.variables'), Icons.list_alt, [_VariableTable(topic.variables)]),
              if (topic.assumptions.isNotEmpty)
                PhoneTab(context.tr('tab.assumptions'), Icons.rule, [_Assumptions(topic.assumptions)]),
              if (topic.realWorld != null)
                PhoneTab(context.tr('tab.whyItMatters'), Icons.precision_manufacturing_outlined, [Text(topic.realWorld!)]),
              if (topic.code != null) PhoneTab(context.tr('tab.code'), Icons.code, [CodeExplainer(code: topic.code!)]),
            ],
            child: labWidget,
          );
        }

        final lab = _Section(
          icon: Icons.science_outlined,
          title: context.tr('topic.lab'),
          subtitle: context.tr('topic.labHint'),
          child: labWidget,
        );
        final side = <Widget>[
          _Section(icon: Icons.explore_outlined, title: context.tr('topic.tryThis'), child: tryList),
          _Section(icon: Icons.functions, title: context.tr('topic.variables'), child: _VariableTable(topic.variables)),
          if (topic.assumptions.isNotEmpty)
            _Section(icon: Icons.rule, title: context.tr('topic.assumptions'), child: _Assumptions(topic.assumptions)),
          if (topic.realWorld != null)
            _Section(icon: Icons.precision_manufacturing_outlined, title: context.tr('topic.whyCare'), child: Text(topic.realWorld!)),
          if (topic.code != null)
            _Section(icon: Icons.code, title: context.tr('topic.code'), child: CodeExplainer(code: topic.code!)),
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
                onPressed: toggleSound, icon: const Icon(Icons.volume_up), label: Text(context.tr('sound.on')))
            : OutlinedButton.icon(
                onPressed: toggleSound, icon: const Icon(Icons.volume_off), label: Text(context.tr('sound.off'))),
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
            Chip(avatar: Icon(topic.track.icon, size: 16), label: Text(context.tr('track.${topic.track.name}.title')), visualDensity: VisualDensity.compact),
            Chip(label: Text(context.tr('level.${topic.level}')), visualDensity: VisualDensity.compact),
          ]),
          const SizedBox(height: 6),
          Text(topic.summary, style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          if (!isTranslated(topic, context.lang)) ...[
            const SizedBox(height: 8),
            Row(children: [
              Icon(Icons.translate, size: 16, color: theme.colorScheme.tertiary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(context.tr('language.untranslated'),
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.tertiary)),
              ),
            ]),
          ],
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
          Text(context.tr('topic.keyFormulas'), style: theme.textTheme.labelSmall?.copyWith(letterSpacing: 1.4, fontWeight: FontWeight.w800)),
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
        Text(context.tr('topic.assumptionsLead'),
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
