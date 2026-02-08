import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl =
      "http://192.168.100.101/pawsome_care/pawsome_php/";

  /// Simple POST returning decoded JSON
  static Future<dynamic> post(
      String endpoint, Map<String, String> data) async {
    final url = Uri.parse("$baseUrl$endpoint");
    final res = await http.post(url, body: data);
    return jsonDecode(res.body);
  }

  /// Simple GET returning decoded JSON
  static Future<dynamic> getJson(String endpoint) async {
    final url = Uri.parse("$baseUrl$endpoint");
    final res = await http.get(url);
    return jsonDecode(res.body);
  }
}
