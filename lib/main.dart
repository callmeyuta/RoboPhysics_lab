import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'data/topics.dart';
import 'screens/home_screen.dart';
import 'screens/topic_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Flutter's web version hides the page from screen readers until a hidden
  // "Enable accessibility" button is pressed. Turn it on from the start.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  runApp(const RoboPhysicsLabApp());
}

class RoboPhysicsLabApp extends StatelessWidget {
  const RoboPhysicsLabApp({super.key});

  static ThemeData _theme(Brightness brightness) => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2563EB), brightness: brightness),
      );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RoboPhysics Lab',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      // Every topic has its own address, e.g. https://…/#/topic/ohm, so teachers
      // can link students straight to one lab.
      onGenerateRoute: (settings) => _topicRoute(settings.name) ?? _homeRoute(),
      // Opening a topic link directly still puts Home underneath, so "back" works.
      onGenerateInitialRoutes: (initial) {
        final topic = _topicRoute(initial);
        return [_homeRoute(), if (topic != null) topic];
      },
    );
  }

  static Route<void> _homeRoute() =>
      MaterialPageRoute(settings: const RouteSettings(name: '/'), builder: (_) => const HomeScreen());

  static Route<void>? _topicRoute(String? name) {
    if (name == null || !name.startsWith('/topic/')) return null;
    final id = name.substring('/topic/'.length);
    for (final t in topics) {
      if (t.id == id) return MaterialPageRoute(settings: RouteSettings(name: name), builder: (_) => TopicScreen(topic: t));
    }
    return null;
  }
}
