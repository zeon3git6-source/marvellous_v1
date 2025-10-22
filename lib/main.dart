import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'screens/chat_screen.dart';
import 'screens/login_screen.dart';

void main() {
  runApp(const ProviderScope(child: AiLearningApp()));
}

class AiLearningApp extends StatelessWidget {
  const AiLearningApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Learning',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        textTheme: const TextTheme(
          titleLarge: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      home: const LoginScreen(),
      routes: {
        ChatScreen.routeName: (_) => const ChatScreen(),
      },
    );
  }
}
