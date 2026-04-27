import 'dart:convert';
import 'package:http/http.dart' as http;

class GeminiService {
  // ⚠️ Replace with your NEW API key (do not share publicly)
  static const String apiKey = "AIzaSyCHUq3ugs9hGY3RLqrctN9ktMpLxNZ_BIs";

  static Future<String> askAI(String question) async {
    try {
      final url = Uri.parse(
        "https://generativelanguage.googleapis.com/v1beta/models/gemini-pro:generateContent?key=$apiKey",
      );

      final response = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "contents": [
            {
              "role": "user",
              "parts": [
                {"text": question}
              ]
            }
          ]
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final text = data["candidates"]?[0]?["content"]?["parts"]?[0]?["text"];

        return text ?? "No response from Gemini";
      } else {
        return "API Error: ${response.statusCode}\n${response.body}";
      }
    } catch (e) {
      return "Exception: $e";
    }
  }
}