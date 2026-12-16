import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../config/secrets.dart';

class AiService {
  // The app tries these models in order if one is busy or unavailable
  static const List<String> models = [
    'gemini-3.6-flash',
    'gemini-2.5-flash',
    'gemini-3.5-flash-lite',
  ];

  // Text only
  static Future<String> ask(String prompt) {
    return _generate([
      {'text': prompt},
    ]);
  }

  // A photo or PDF plus a text instruction
  static Future<String> askWithFile({
    required String prompt,
    required Uint8List bytes,
    required String mimeType,
  }) {
    return _generate([
      {
        'inline_data': {'mime_type': mimeType, 'data': base64Encode(bytes)},
      },
      {'text': prompt},
    ]);
  }

  static Future<String> _generate(List<Map<String, dynamic>> parts) async {
    if (geminiApiKey.isEmpty || geminiApiKey == 'PASTE_YOUR_KEY_HERE') {
      throw Exception('Add your API key in lib/config/secrets.dart');
    }

    final body = jsonEncode({
      'contents': [
        {'parts': parts},
      ],
    });

    int lastStatus = 0;

    for (final model in models) {
      for (var attempt = 0; attempt < 2; attempt++) {
        final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
        );

        final http.Response response;
        try {
          response = await http
              .post(
                uri,
                headers: {
                  'Content-Type': 'application/json',
                  'x-goog-api-key': geminiApiKey,
                },
                body: body,
              )
              .timeout(const Duration(seconds: 120));
        } catch (_) {
          throw Exception(
            'Could not reach the AI. Check your internet connection and try again.',
          );
        }

        lastStatus = response.statusCode;

        if (response.statusCode == 200) {
          return _readText(response.body);
        }

        // Server busy or temporary problem: wait, retry once, then next model
        if (response.statusCode == 500 ||
            response.statusCode == 503 ||
            response.statusCode == 504) {
          if (attempt == 0) {
            await Future.delayed(const Duration(seconds: 2));
          }
          continue;
        }

        // Rate limit or model missing: go straight to the next model
        if (response.statusCode == 429 || response.statusCode == 404) {
          break;
        }

        // Any other error will not be fixed by retrying
        throw _errorFor(response.statusCode);
      }
    }

    throw _errorFor(lastStatus);
  }

  static String _readText(String responseBody) {
    final data = jsonDecode(responseBody) as Map<String, dynamic>;
    final candidates = data['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) {
      throw Exception('The AI returned no answer. Try again.');
    }

    final contentParts = candidates[0]['content']?['parts'] as List?;
    final text =
        contentParts?.map((p) => p['text'] ?? '').join('').trim() ?? '';
    if (text.isEmpty) {
      throw Exception('The AI returned an empty answer. Try again.');
    }
    return text;
  }

  static Exception _errorFor(int status) {
    switch (status) {
      case 429:
        return Exception('Too many requests. Wait a minute and try again.');
      case 404:
        return Exception(
          'No AI model is available. Check the model names in ai_service.dart.',
        );
      case 413:
        return Exception('The file is too large. Try a smaller photo or PDF.');
      case 400:
      case 403:
        return Exception(
          'The AI could not accept this request. Check your API key, or try a different file.',
        );
      case 500:
      case 503:
      case 504:
        return Exception(
          'The AI service is busy right now. Please try again in a minute.',
        );
      default:
        return Exception('AI error ($status). Please try again.');
    }
  }
}
