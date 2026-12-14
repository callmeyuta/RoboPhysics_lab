import 'bank/electronics.dart';
import 'bank/physics.dart';
import 'bank/robotics.dart';
import 'question.dart';

/// Every practice question pattern, for all 30 lessons.
final List<PracticeTemplate> practiceBank = [
  ...physicsQuestions,
  ...electronicsQuestions,
  ...roboticsQuestions,
  ...dynamicsQuestions,
];
