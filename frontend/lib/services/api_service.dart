import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

class AnalysisResult {
  final String diagnosis;
  final String report;
  final List<String> findings;
  final List<String> highlights;
  final String heatmapBase64;

  AnalysisResult({
    required this.diagnosis,
    required this.report,
    required this.findings,
    required this.highlights,
    required this.heatmapBase64,
  });

  factory AnalysisResult.fromJson(Map<String, dynamic> json) {
    return AnalysisResult(
      diagnosis: json['diagnosis']?.toString() ?? 'Unknown',
      report: json['report']?.toString() ?? '',
      findings: List<String>.from(json['findings'] ?? const []),
      highlights: List<String>.from(json['highlights'] ?? const []),
      heatmapBase64: json['heatmap']?.toString() ?? '',
    );
  }
}

class ApiService {
  /// Backend base URL.
  ///
  /// Default is for Android Emulator accessing a FastAPI server on the host machine.
  /// Override it when running the app:
  /// flutter run --dart-define=API_BASE_URL=https://your-ngrok-url.ngrok-free.app
  static const String _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  static String get baseUrl => _configuredBaseUrl.replaceAll(RegExp(r'/$'), '');


  static MediaType _getImageContentType(String path) {
    final lowerPath = path.toLowerCase();

    if (lowerPath.endsWith('.png')) {
      return MediaType('image', 'png');
    }

    if (lowerPath.endsWith('.jpg') || lowerPath.endsWith('.jpeg')) {
      return MediaType('image', 'jpeg');
    }

    return MediaType('image', 'jpeg');
  }

  static Future<AnalysisResult> analyzeImage(
    Uint8List imageBytes,
    String filename,
  ) async {
    final uri = Uri.parse('$baseUrl/analyze');

    final request = http.MultipartRequest('POST', uri);

    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        imageBytes,
        filename: filename,
        contentType: _getImageContentType(filename),
      ),
    );

    late final http.StreamedResponse streamedResponse;
    try {
      streamedResponse = await request.send().timeout(
        const Duration(seconds: 180),
      );
    } on http.ClientException catch (error) {
      throw Exception('Could not communicate with the AI backend: $error');
    } on FormatException catch (error) {
      throw Exception('Invalid backend address: $error');
    }

    final response = await http.Response.fromStream(streamedResponse);

    Map<String, dynamic>? data;

    try {
      data = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200 && data != null) {
      final result = AnalysisResult.fromJson(data);

      if (result.report.isEmpty && result.heatmapBase64.isEmpty) {
        throw Exception('Backend returned an empty report and heatmap.');
      }

      return result;
    }

    final backendMessage = data?['report'] ??
        data?['detail'] ??
        data?['highlights']?.toString() ??
        response.body;

    throw Exception(
      'Failed to analyze image. Status: ${response.statusCode}. $backendMessage',
    );
  }

  static Future<bool> healthCheck() async {
    try {
      final uri = Uri.parse('$baseUrl/health');

      final response = await http.get(uri).timeout(
        const Duration(seconds: 20),
      );

      if (response.statusCode != 200) return false;

      final health = jsonDecode(response.body);
      return health is Map<String, dynamic> && health['ready'] == true;
    } catch (_) {
      return false;
    }
  }
}