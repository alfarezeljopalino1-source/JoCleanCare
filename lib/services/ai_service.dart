import 'dart:convert';
import 'package:http/http.dart' as http;
import 'admin_repository.dart';

class AiApiResult {
  final bool ok;
  final String? provider;
  final Map<String, dynamic> data;
  final String? error;

  const AiApiResult({
    required this.ok,
    this.provider,
    this.data = const {},
    this.error,
  });
}

class AiService {
  AiService._internal();
  static final AiService _instance = AiService._internal();
  factory AiService() => _instance;

  String get _baseUrl => AdminRepository.resolveDefaultSyncUrl().replaceAll(RegExp(r'/+$'), '');

  Future<AiApiResult> callAiEndpoint({
    required String mode,
    required String prompt,
    String location = '',
    http.Client? client,
  }) async {
    final httpClient = client ?? http.Client();
    try {
      final res = await httpClient
          .post(
            Uri.parse('$_baseUrl/api/ai'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'mode': mode,
              'prompt': prompt,
              'location': location,
            }),
          )
          .timeout(const Duration(seconds: 25));

      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) {
        if (res.statusCode == 200 && decoded['ok'] == true) {
          final payload = decoded['data'];
          return AiApiResult(
            ok: true,
            provider: decoded['provider']?.toString(),
            data: payload is Map<String, dynamic> ? payload : <String, dynamic>{},
          );
        }
        return AiApiResult(
          ok: false,
          error: decoded['error']?.toString() ?? 'Layanan AI mengembalikan status ${res.statusCode}.',
        );
      }
      return AiApiResult(ok: false, error: 'Respons AI API tidak valid.');
    } catch (e) {
      return AiApiResult(ok: false, error: 'Gagal menghubungi AI API: $e');
    } finally {
      if (client == null) {
        httpClient.close();
      }
    }
  }

  Future<AiApiResult> analyzeRoomCondition({
    required String description,
    String location = 'DI Yogyakarta',
    http.Client? client,
  }) {
    return callAiEndpoint(
      mode: 'clean_scan',
      prompt: description,
      location: location,
      client: client,
    );
  }

  Future<AiApiResult> extractBookingFromText({
    required String transcript,
    http.Client? client,
  }) {
    return callAiEndpoint(
      mode: 'voice_extract',
      prompt: transcript,
      client: client,
    );
  }
}
