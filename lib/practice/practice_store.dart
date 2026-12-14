import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'bank.dart';
import 'question.dart';

/// How a student has done on one question pattern.
class TemplateStats {
  TemplateStats({this.tries = 0, this.firstTryRight = 0, this.streak = 0, this.lastRight = false, this.lastSeen = 0});

  /// Questions of this pattern finished.
  int tries;

  /// Finished right on the first try.
  int firstTryRight;

  /// Right first time in a row, most recent first. 0 after a mistake.
  int streak;
  bool lastRight;

  /// [PracticeStore] tick when last finished, so recent ones aren't repeated straight away.
  int lastSeen;

  bool get mastered => streak >= 2;
}

/// The student's practice history for this visit, and the choice of what to practise next:
/// patterns they got wrong come back soonest, new ones next, mastered ones rarely.
/// Nothing is saved: closing or reloading the site starts afresh, so a shared computer keeps no one's results.
class PracticeStore extends ChangeNotifier {
  PracticeStore({List<PracticeTemplate>? bank, math.Random? random})
      : bank = bank ?? practiceBank,
        _random = random ?? math.Random();

  final List<PracticeTemplate> bank;
  final math.Random _random;
  final _stats = <String, TemplateStats>{};
  int _tick = 0;

  TemplateStats? statsOf(String templateId) => _stats[templateId];

  List<PracticeTemplate> templatesOf(String topicId) => [
        for (final t in bank)
          if (t.topicId == topicId) t
      ];

  /// Kinds a lesson has questions for, in the order graph, calculation, theory.
  List<PracticeKind> kindsOf(String topicId) => [
        for (final k in PracticeKind.values)
          if (bank.any((t) => t.topicId == topicId && t.kind == k)) k
      ];

  /// Patterns of a lesson answered right first time twice in a row.
  int masteredIn(String topicId) => templatesOf(topicId).where((t) => _stats[t.id]?.mastered ?? false).length;

  /// 0..1: how well a lesson's question patterns are known (unseen ones count as 0).
  double mastery(String topicId) {
    final ts = templatesOf(topicId);
    if (ts.isEmpty) return 0;
    var sum = 0.0;
    for (final t in ts) {
      final s = _stats[t.id];
      if (s == null) continue;
      sum += s.mastered ? 1 : (s.lastRight ? 0.6 : 0.15);
    }
    return sum / ts.length;
  }

  bool triedTopic(String topicId) => templatesOf(topicId).any((t) => _stats.containsKey(t.id));

  /// Lessons with a question pattern the student last got wrong, weakest first.
  /// (A lesson only just started isn't "weak": being right once is not a weak spot.)
  List<String> weakTopics() {
    final ids = {
      for (final t in bank)
        if (_stats[t.id] != null && !_stats[t.id]!.lastRight) t.topicId
    };
    return ids.toList()..sort((a, b) => mastery(a).compareTo(mastery(b)));
  }

  int get totalTries => _stats.values.fold(0, (s, e) => s + e.tries);
  int get totalFirstTryRight => _stats.values.fold(0, (s, e) => s + e.firstTryRight);

  double _weight(PracticeTemplate t, {required bool personalised}) {
    final s = _stats[t.id];
    var w = s == null
        ? 3.0 // new
        : (!s.lastRight ? 6.0 : (s.mastered ? 0.4 : 2.0 / (1 + s.streak)));
    if (s != null && _tick - s.lastSeen < 3) w *= 0.15; // just done: wait a little
    if (personalised && triedTopic(t.topicId)) w *= 1 + 3 * (1 - mastery(t.topicId));
    return w;
  }

  /// Picks the next pattern. Limit to a lesson with [topicId], to [topics], or to one [kind].
  /// [avoid] (the current pattern) isn't picked again unless it's the only one.
  PracticeTemplate? next({String? topicId, Set<String>? topics, PracticeKind? kind, String? avoid}) {
    var pool = [
      for (final t in bank)
        if ((topicId == null || t.topicId == topicId) && (topics == null || topics.contains(t.topicId)) && (kind == null || t.kind == kind))
          t,
    ];
    if (pool.isEmpty) return null;
    if (pool.length > 1) pool = pool.where((t) => t.id != avoid).toList();
    final weights = [for (final t in pool) _weight(t, personalised: topicId == null)];
    var roll = _random.nextDouble() * weights.fold(0.0, (a, b) => a + b);
    for (var i = 0; i < pool.length; i++) {
      roll -= weights[i];
      if (roll <= 0) return pool[i];
    }
    return pool.last;
  }

  /// Records a finished question: [rightFirstTry] if no wrong tries and no peeking at the solution.
  void record(String templateId, {required bool rightFirstTry}) {
    _tick++;
    final s = _stats.putIfAbsent(templateId, TemplateStats.new);
    s.tries++;
    s.lastSeen = _tick;
    s.lastRight = rightFirstTry;
    if (rightFirstTry) {
      s.firstTryRight++;
      s.streak++;
    } else {
      s.streak = 0;
    }
    notifyListeners();
  }

  void reset() {
    _stats.clear();
    _tick = 0;
    notifyListeners();
  }
}

/// Puts the [PracticeStore] above the app.
class PracticeScope extends InheritedNotifier<PracticeStore> {
  const PracticeScope({super.key, required PracticeStore store, required super.child}) : super(notifier: store);

  static PracticeStore? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<PracticeScope>()?.notifier;
}
