import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl =
      'https://php-b6255.wasmer.app';

  static Map<String, dynamic> decode(
      http.Response response,
      ) {
    final data = jsonDecode(
      utf8.decode(response.bodyBytes),
    ) as Map<String, dynamic>;

    data['_status'] = response.statusCode;

    return data;
  }

  static Future<Map<String, dynamic>> get(
      String endpoint, {
        String? token,
      }) async {
    final response = await http.get(
      Uri.parse('$baseUrl/$endpoint'),
      headers: {
        if (token != null)
          'Authorization': 'Bearer $token',
      },
    ).timeout(const Duration(seconds: 30));

    return decode(response);
  }

  static Future<Map<String, dynamic>> post(
      String endpoint,
      Map<String, dynamic> data, {
        String? token,
      }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/$endpoint'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null)
          'Authorization': 'Bearer $token',
      },
      body: jsonEncode(data),
    ).timeout(const Duration(seconds: 30));

    return decode(response);
  }
}