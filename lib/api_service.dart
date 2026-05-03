import 'dart:convert';
import 'package:http/http.dart' as http;

// ── CHANGE THIS TO YOUR LAPTOP'S LOCAL IP ───────────────────────────────────
const String kLaptopIp = '100.105.15.120'; // always change this based on the wifi network
const String kBaseUrl  = 'http://$kLaptopIp:8080';
// ────────────────────────────────────────────────────────────────────────────

class ApiService {
  // ── CONNECTION CHECK ───────────────────────────────────────────────────────

  static Future<bool> checkServerConnection() async {
    try {
      final response = await http
          .get(Uri.parse('$kBaseUrl/'))
          .timeout(const Duration(seconds: 3));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // ── SESSION ────────────────────────────────────────────────────────────────

  /// [mode] must be either 'solo' or 'classroom'.
  /// The server uses this to determine which AI model to load for the session.
  static Future<Map<String, dynamic>?> startSession(
      String name, String mode) async {
    try {
      final response = await http.post(
        Uri.parse('$kBaseUrl/session/start'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'name': name, 'mode': mode}),
      );
      if (response.statusCode == 200) return jsonDecode(response.body);
    } catch (e) {
      print('[API] startSession error: $e');
    }
    return null;
  }

  /// Start a new session copying students from an existing session.
  /// Used in classroom mode when selecting an existing session.
  /// [mode] must be either 'solo' or 'classroom'.
  static Future<Map<String, dynamic>?> startSessionFrom(
      int sourceSessionId, String name, String mode) async {
    try {
      final response = await http.post(
        Uri.parse('$kBaseUrl/session/start_from/$sourceSessionId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'name': name, 'mode': mode}),
      );
      if (response.statusCode == 200) return jsonDecode(response.body);
    } catch (e) {
      print('[API] startSessionFrom error: $e');
    }
    return null;
  }

  static Future<Map<String, dynamic>?> endSession() async {
    try {
      final response = await http.post(Uri.parse('$kBaseUrl/session/end'));
      if (response.statusCode == 200) return jsonDecode(response.body);
    } catch (e) {
      print('[API] endSession error: $e');
    }
    return null;
  }

  static Future<List<dynamic>> getSessions() async {
    try {
      final response = await http.get(Uri.parse('$kBaseUrl/sessions'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body)['sessions'] ?? [];
      }
    } catch (e) {
      print('[API] getSessions error: $e');
    }
    return [];
  }

  static Future<Map<String, dynamic>?> deleteSession(int sessionId) async {
    try {
      final response =
          await http.delete(Uri.parse('$kBaseUrl/session/$sessionId'));
      if (response.statusCode == 200) return jsonDecode(response.body);
    } catch (e) {
      print('[API] deleteSession error: $e');
    }
    return null;
  }

  static Future<Map<String, dynamic>?> renameSession(
      int sessionId, String name) async {
    try {
      final response = await http.patch(
        Uri.parse('$kBaseUrl/session/$sessionId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'name': name}),
      );
      if (response.statusCode == 200) return jsonDecode(response.body);
    } catch (e) {
      print('[API] renameSession error: $e');
    }
    return null;
  }

  // ── STUDENTS ───────────────────────────────────────────────────────────────

  static Future<List<dynamic>> getStudents(int sessionId) async {
    try {
      final response =
          await http.get(Uri.parse('$kBaseUrl/session/$sessionId/students'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body)['students'] ?? [];
      }
    } catch (e) {
      print('[API] getStudents error: $e');
    }
    return [];
  }

  static Future<Map<String, dynamic>?> saveStudents(
      int sessionId, List<Map<String, String>> students) async {
    try {
      final response = await http.post(
        Uri.parse('$kBaseUrl/session/$sessionId/students'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'students': students}),
      );
      if (response.statusCode == 200) return jsonDecode(response.body);
    } catch (e) {
      print('[API] saveStudents error: $e');
    }
    return null;
  }

  // ── RESULTS (real-time) ────────────────────────────────────────────────────

  static Future<Map<String, dynamic>?> getLiveResults() async {
    try {
      final response = await http.get(Uri.parse('$kBaseUrl/results'));
      if (response.statusCode == 200) return jsonDecode(response.body);
    } catch (e) {
      print('[API] getLiveResults error: $e');
    }
    return null;
  }

  // ── HISTORY (graph data) ───────────────────────────────────────────────────

  static Future<List<dynamic>> getHistory({int? sessionId}) async {
    try {
      final url = sessionId != null
          ? '$kBaseUrl/history?session_id=$sessionId'
          : '$kBaseUrl/history';
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        return jsonDecode(response.body)['snapshots'] ?? [];
      }
    } catch (e) {
      print('[API] getHistory error: $e');
    }
    return [];
  }

  // ── CAMERA PREVIEW ─────────────────────────────────────────────────────────

  static String getCameraPreviewUrl() => '$kBaseUrl/camera/preview';
}