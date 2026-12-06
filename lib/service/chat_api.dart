import 'dart:convert';

import 'package:http/http.dart' as http;

class ChatApi {
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );

  Future<String> sendMessage(
    String sessionId,
    String message,
    String language,
  ) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/chat'),
          headers: {'content-Type': 'application/json'},
          body: jsonEncode({
            'sessionId': sessionId,
            'message': message,
            'language': language,
          }),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('server error: ${response.statusCode}');
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    return data['reply'] as String;
  }

  Future<void> reset(String sessionId) async {
    await http.delete(Uri.parse('$baseUrl/api/chat/$sessionId'));
  }
}
