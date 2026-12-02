import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/movie.dart';
import 'package:southsea_cinema/repositories/cart_repository.dart';
import 'package:southsea_cinema/views/movie_listing.dart';

const Movie _testMovie = Movie(
  id: 'test-movie',
  title: 'The Odyssey',
  ageRating: '15',
  description: 'A test movie.',
  ticketPrice: 11,
  imagePath: '#',
  screeningTime: <String>['Thursday 8 Oct 2026 12:40'],
);

void main() {
  setUp(() {
    CartRepository.instance.clear();
  });

  tearDown(() {
    CartRepository.instance.clear();
  });

  testWidgets('requires at least one ticket before adding to the basket', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MovieListing(
          movie: _testMovie,
          screeningTime: 'Thursday 8 Oct 2026 12:40',
        ),
      ),
    );

    await tester.tap(find.text('ADD TO ORDER'));
    await tester.pumpAndSettle();

    expect(find.text('No tickets selected'), findsOneWidget);
    expect(
      find.text(
          'Please select at least one ticket before adding to your order.'),
      findsOneWidget,
    );
    expect(CartRepository.instance.getItems(), isEmpty);
  });

  testWidgets('adds the selected quantity and calculates its total', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MovieListing(
          movie: _testMovie,
          screeningTime: 'Thursday 8 Oct 2026 12:40',
        ),
      ),
    );

    await tester.tap(find.byType(DropdownMenu<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('ADD TO ORDER'));
    await tester.pumpAndSettle();

    expect(
      find.text('Added 2 adult tickets to your order.\nTotal: £22.00'),
      findsOneWidget,
    );
    expect(CartRepository.instance.getItems(), hasLength(1));
    expect(CartRepository.instance.getItems().single.quantity, 2);
    expect(
      CartRepository.instance.getItems().single.screeningTime,
      'Thursday 8 Oct 2026 12:40',
    );
  });

  testWidgets('adapts the listing layout to phone, tablet, and wide screens', (
    WidgetTester tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final double width in <double>[540, 800, 1500]) {
      tester.view.physicalSize = Size(width, 1200);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(
        const MaterialApp(
          home: MovieListing(
            movie: _testMovie,
            screeningTime: 'Thursday 8 Oct 2026 12:40',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Southsea Cinema Room'), findsOneWidget);
      expect(find.text('ADD TO ORDER'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
