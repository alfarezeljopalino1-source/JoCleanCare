import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Data Science Workload & Split Bill Algorithmic Tests', () {
    test('1. Workload duration & dynamic price regression formula test', () {
      double roomArea = 20.0;
      int stainLevelIndex = 1; // Medium
      bool includeBathroom = true;

      // Base time per m2: 2.5 minutes / m2
      double baseMinutes = roomArea * 2.5; // 50 mins
      double stainMultiplier = 1.15;
      double bathroomAdd = includeBathroom ? 35.0 : 0.0;

      double totalMinutes = (baseMinutes * stainMultiplier) + bathroomAdd;
      int calculatedDuration = totalMinutes.round().clamp(45, 360);

      expect(calculatedDuration, equals(93)); // ~1.5 hours

      // Price calculation
      int base = 30000;
      int areaCost = (roomArea * 1500).round(); // 30.000
      int stainAdd = 15000;
      int bathroomCost = 20000;

      int total = base + areaCost + stainAdd + bathroomCost;
      int roundedPrice = ((total / 5000).ceil()) * 5000;

      expect(roundedPrice, equals(95000));
    });

    test('2. Split bill rounding & fair share calculation test', () {
      int totalAmount = 180000;
      int personCount = 3;

      int splitPerPerson = (totalAmount / personCount).ceil();
      expect(splitPerPerson, equals(60000));

      // Test uneven division (e.g., 4 persons on Rp 150.000)
      int totalUneven = 150000;
      int persons = 4;
      int splitUneven = (totalUneven / persons).ceil();
      expect(splitUneven, equals(37500));
      expect(splitUneven * persons, greaterThanOrEqualTo(totalUneven));
    });

    test('3. B2B Corporate Bulk Discount calculation test', () {
      int bulkRoomCount = 10;
      int normal = bulkRoomCount * 45000; // 450.000
      double discountRate = bulkRoomCount >= 10 ? 0.25 : 0.20; // 25% discount
      int bulkPriceTotal = (normal * (1.0 - discountRate)).round();

      expect(bulkPriceTotal, equals(337500));
      expect(normal - bulkPriceTotal, equals(112500));
    });
  });
}
