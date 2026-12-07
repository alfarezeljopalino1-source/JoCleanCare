// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jocleancare/main.dart';
import 'package:jocleancare/models/customer_models.dart';
import 'package:jocleancare/presentation/widgets/service_item_card.dart';

void main() {
  testWidgets('App initializes smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const JoCleanCareApp());
    expect(find.byType(JoCleanCareApp), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('ServiceItemCard wraps long inclusions without overflow on narrow screens', (WidgetTester tester) async {
    const item = CleaningServiceItem(
      id: 'cat_ac',
      title: 'Cuci AC & Alat Elektronik Rumah',
      category: 'Perawatan Elektronik',
      durationLabel: '1 - 2 Jam',
      basePrice: 65000,
      shortDesc: 'Cuci evaporator & outdoor AC, bersihkan bagian dalam kulkas atau mesin cuci.',
      inclusionList: [
        'Layanan Cuci AC & Alat Elektronik Rumah standar JoCleanCare',
        'Pembersihan kerak porselen dengan chemical standar industri',
      ],
      icon: Icons.ac_unit_outlined,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 320,
              child: ServiceItemCard(
                service: item,
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Cuci AC & Alat Elektronik Rumah'), findsOneWidget);
  });
}
