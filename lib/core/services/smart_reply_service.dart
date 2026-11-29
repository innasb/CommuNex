import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

class SmartReplyService {
  GenerativeModel? _model;

  SmartReplyService() {
    final apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
    if (apiKey.isNotEmpty && apiKey != 'your_gemini_api_key_here') {
      _model = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: apiKey,
      );
    }
  }

  bool get isConfigured => _model != null;

  /// Generate up to 3 short smart-reply suggestions for a received message
  Future<List<String>> suggestReplies(String incomingMessage) async {
    if (_model == null || incomingMessage.trim().isEmpty) {
      return const [];
    }

    try {
      final prompt = '''
Given this chat message: "$incomingMessage"
Suggest 3 short, natural, friendly replies (max 8 words each).
Return ONLY a JSON array of 3 strings, nothing else.
''';

      final response = await _model!.generateContent([Content.text(prompt)]);
      final raw = response.text?.trim() ?? '';
      if (raw.isEmpty) return const [];

      // Strip optional markdown code fences
      final cleaned = raw
          .replaceAll(RegExp(r'^```json\s*'), '')
          .replaceAll(RegExp(r'^```\s*'), '')
          .replaceAll(RegExp(r'\s*```$'), '')
          .trim();

      final decoded = jsonDecode(cleaned);
      if (decoded is List) {
        return decoded
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .take(3)
            .toList();
      }
    } catch (e) {
      debugPrint('SmartReplyService error: $e');
    }
    return const [];
  }
}
