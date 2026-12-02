import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/views/home_view.dart';

void main() {
  testWidgets('shows an error when the movie asset cannot be loaded', (
    WidgetTester tester,
  ) async {
    final TestDefaultBinaryMessenger messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMessageHandler(
      'flutter/assets',
      (ByteData? message) async => ByteData.sublistView(
        Uint8List.fromList(utf8.encode('{invalid')),
      ),
    );

    try {
      await tester.pumpWidget(const MaterialApp(home: HomeView()));
      for (int attempt = 0;
          attempt < 20 &&
              find.textContaining('Failed to load movies:').evaluate().isEmpty;
          attempt++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.textContaining('Failed to load movies:'), findsOneWidget);
    } finally {
      messenger.setMockMessageHandler('flutter/assets', null);
      rootBundle.evict('assets/data/movies.json');
    }
  });
}
