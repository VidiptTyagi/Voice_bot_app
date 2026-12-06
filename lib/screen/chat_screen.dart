import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../model/chat_message.dart';
import '../service/chat_api.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _api = ChatApi();
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];

  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  bool _speechAvailable = false;
  bool _isListening = false;
  bool _voiceReplies = true;
  String _language = 'hi-IN';

  bool _isLoading = false;
  String _sessionId = 'user1';

  @override
  void initState() {
    super.initState();
    _initVoice();
  }

  Future<void> _initVoice() async {
    _speechAvailable = await _speech.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          setState(() => _isListening = false);
        }
      },
      onError: (error) {
        setState(() => _isListening = false);
        debugPrint('STT error: ${error.errorMsg}');
      },
    );

    await _tts.setLanguage(_language);
    await _tts.setSpeechRate(0.5);
    await _tts.setPitch(1.0);

    setState(() {});
  }

  Future<void> _startListening() async {
    if (!_speechAvailable || _isLoading) return;

    await _tts.stop();

    setState(() => _isListening = true);
    await _speech.listen(
      localeId: _language.replaceAll('-', '_'),
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      onResult: (result) {
        setState(() => _controller.text = result.recognizedWords);

        if (result.finalResult && result.recognizedWords.trim().isNotEmpty) {
          setState(() => _isListening = false);
          _send();
        }
      },
    );
  }

  Future<void> _stopListening() async {
    await _speech.stop();
    setState(() => _isListening = false);
  }

  Future<void> _speak(String text) async {
    if (!_voiceReplies) return;
    await _tts.stop();
    final hasHindi = RegExp(r'[\u0900-\u097F]').hasMatch(text);
    await _tts.setLanguage(hasHindi ? 'hi-IN' : 'en-IN');
    await _tts.speak(text);
  }

  Future<void> _changeLanguage(String lang) async {
    await _tts.setLanguage(lang);
    setState(() => _language = lang);
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isLoading) return;

    setState(() {
      _messages.add(ChatMessage(text: text, isUser: true));
      _isLoading = true;
    });
    _controller.clear();
    _scrollToBottom();

    try {
      final reply = await _api.sendMessage(_sessionId, text, _language);
      setState(() => _messages.add(ChatMessage(text: reply, isUser: false)));
      _speak(reply);
    } catch (e) {
      setState(
        () => _messages.add(
          ChatMessage(
            text: '⚠️ Backend se connect nahi ho paaya: $e',
            isUser: false,
          ),
        ),
      );
    } finally {
      setState(() => _isLoading = false);
      _scrollToBottom();
    }
  }

  Future<void> _switchCustomer(String newSession) async {
    await _tts.stop();
    await _api.reset(newSession);
    setState(() {
      _sessionId = newSession;
      _messages.clear();
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment Assistant'),
        actions: [
          TextButton(
            onPressed: () =>
                _changeLanguage(_language == 'hi-IN' ? 'en-IN' : 'hi-IN'),
            child: Text(_language == 'hi-IN' ? 'हिं' : 'EN'),
          ),
          IconButton(
            icon: Icon(_voiceReplies ? Icons.volume_up : Icons.volume_off),
            onPressed: () {
              if (_voiceReplies) _tts.stop();
              setState(() => _voiceReplies = !_voiceReplies);
            },
          ),
          DropdownButton<String>(
            value: _sessionId,
            underline: const SizedBox(),
            items: const [
              DropdownMenuItem(value: 'user1', child: Text('Rahul')),
              DropdownMenuItem(value: 'user2', child: Text('Priya')),
            ],
            onChanged: (v) => v != null ? _switchCustomer(v) : null,
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (_, i) => _MessageBubble(message: _messages[i]),
            ),
          ),
          if (_isListening)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                '🎤 Sun raha hoon...',
                style: TextStyle(color: Colors.red),
              ),
            )
          else if (_isLoading)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Bot soch raha hai...',
                style: TextStyle(color: Colors.grey),
              ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Bolo ya likho...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      _isListening ? Icons.stop_circle : Icons.mic,
                      color: _isListening ? Colors.red : null,
                    ),
                    onPressed: !_speechAvailable || _isLoading
                        ? null
                        : (_isListening ? _stopListening : _startListening),
                  ),
                  IconButton(
                    icon: const Icon(Icons.send),
                    onPressed: _isLoading ? null : _send,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _speech.stop();
    _tts.stop();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isUser ? Colors.indigo : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          message.text,
          style: TextStyle(color: isUser ? Colors.white : Colors.black87),
        ),
      ),
    );
  }
}
