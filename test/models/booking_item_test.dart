import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/booking_item.dart';

void main() {
  const BookingItem item = BookingItem(
    movieTitle: 'The Odyssey',
    screeningTime: 'Thursday 8 Oct 2026 12:40',
    quantity: 2,
    unitPrice: 11,
    lineTotal: 22,
  );

  test('booking item maps include all purchase details', () {
    expect(item.toMap(), <String, Object?>{
      'movie_title': 'The Odyssey',
      'screening_time': 'Thursday 8 Oct 2026 12:40',
      'quantity': 2,
      'unit_price': 11,
      'line_total': 22,
    });
  });

  test('booking item restores purchase details from a database row', () {
    final BookingItem convertedItem = BookingItem.fromMap(<String, Object?>{
      'id': 8,
      'booking_id': 3,
      ...item.toMap(),
    });

    expect(convertedItem.movieTitle, item.movieTitle);
    expect(convertedItem.screeningTime, item.screeningTime);
    expect(convertedItem.quantity, item.quantity);
    expect(convertedItem.unitPrice, 11.0);
    expect(convertedItem.lineTotal, 22.0);
  });
}
