import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jocleancare/ml/joclean_ml_engine.dart';
import 'package:jocleancare/services/ai_service.dart';

void main() {
  group('JoCleanMlEngine Machine Learning Models', () {
    test('Multiple Linear Regression OLS fits historical data with high R^2', () {
      final ml = JoCleanMlEngine.instance;
      expect(ml.trainingSampleCount, greaterThanOrEqualTo(32));
      expect(ml.linearRegressionWeights.length, equals(6));
      expect(ml.linearRegressionRSquared, greaterThan(0.95));
      expect(ml.linearRegressionMae, lessThan(10.0));

      final smallKos = ml.predictDuration(
        areaM2: 12,
        propertyTypeIndex: 0,
        stainLevelIndex: 0,
        furnishingIndex: 0,
        includeBathroom: false,
      );
      final bigHouse = ml.predictDuration(
        areaM2: 80,
        propertyTypeIndex: 3,
        stainLevelIndex: 2,
        furnishingIndex: 2,
        includeBathroom: true,
      );
      expect(bigHouse.predictedMinutes, greaterThan(smallKos.predictedMinutes));
    });

    test('Logistic Regression distinguishes urgent risky order from planned order', () {
      final ml = JoCleanMlEngine.instance;
      expect(ml.logisticRegressionAccuracy, greaterThanOrEqualTo(0.85));

      final lowRisk = ml.predictCancelRisk(
        leadTimeHours: 48,
        priceIdr: 55000,
        stainLevelIndex: 0,
        isWeekend: false,
      );
      final highRisk = ml.predictCancelRisk(
        leadTimeHours: 1.5,
        priceIdr: 220000,
        stainLevelIndex: 2,
        isWeekend: true,
      );
      expect(highRisk.probability, greaterThan(lowRisk.probability));
      expect(highRisk.label, equals('Tinggi'));
      expect(lowRisk.label, equals('Rendah'));
    });

    test('Multinomial Naive Bayes classifies support messages accurately', () {
      final ml = JoCleanMlEngine.instance;

      final payRes = ml.classifyMessage('Pembayaran QRIS Xendit gagal dan belum refund');
      expect(payRes.category, equals('Pembayaran'));
      expect(payRes.confidence, greaterThan(0.6));

      final schedRes = ml.classifyMessage('Apakah bisa ubah jadwal reschedule besok pagi');
      expect(schedRes.category, equals('Jadwal'));

      final complaintRes = ml.classifyMessage('Hasil kurang bersih mau klaim garansi reclean komplain');
      expect(complaintRes.category, equals('Keluhan'));
    });
  });

  group('AiService API Client', () {
    test('Parses live AI API clean_scan and voice_extract JSON cleanly', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.path, endsWith('/api/ai'));
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (body['mode'] == 'clean_scan') {
          return http.Response(
            jsonEncode({
              'ok': true,
              'provider': 'gemini (gemini-2.5-flash)',
              'data': {
                'detectedProblem': 'Kerak kapur pada lantai kamar mandi',
                'recommendedPackage': 'Deep Cleaning Ekstra Higienis',
                'price': 120000,
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'ok': false,
            'error': 'AI API key belum dikonfigurasi',
          }),
          503,
        );
      });

      final okRes = await AiService().analyzeRoomCondition(
        description: 'Kamar mandi berkerak parah',
        client: mockClient,
      );
      expect(okRes.ok, isTrue);
      expect(okRes.provider, contains('gemini'));
      expect(okRes.data['price'], equals(120000));

      final missingKeyRes = await AiService().extractBookingFromText(
        transcript: 'Besok bersihkan kamar kos',
        client: mockClient,
      );
      expect(missingKeyRes.ok, isFalse);
      expect(missingKeyRes.error, contains('AI API key'));
    });
  });
}
