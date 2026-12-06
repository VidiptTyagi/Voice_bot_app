import 'package:flutter/material.dart';
import 'package:voice_bot_app/screen/chat_screen.dart';

void main() {
  runApp(const VoiceBotApp());
}

class VoiceBotApp extends StatelessWidget {
  const VoiceBotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "payment Assitant",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const ChatScreen(),
    );
  }
}
