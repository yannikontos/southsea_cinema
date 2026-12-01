import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/booking.dart';

void main() {
  const Booking booking = Booking(
      bookingNumber: 0,
      summary: '{movie: the movie}',
      total: 11.50,
      date: '01/12/2026 15:54');

  test('new bookings omit db ids and provide expected matching values', () {
    expect(booking.id, isNull);
    expect(booking.toMap(), <String, Object?>{
      'booking_number': 0,
      'summary': '{movie: the movie}',
      'total': 11.50,
      'date': '01/12/2026 15:54'
    });
  });

  test('database entry re-converts into a booking entry', () {
    final Map<String, Object?> row = <String, Object?>{
      'id': 2,
      'booking_number': 100,
      'summary': 'The Odyssey (2026)',
      'total': 11.50,
      'date': '01/12/2026 10:00'
    };
    final Booking convertedBooking = Booking.fromMap(row);
    expect(convertedBooking.id, 2);
    expect(convertedBooking.bookingNumber, 100);
    expect(convertedBooking.summary, 'The Odyssey (2026)');
    expect(convertedBooking.total, 11.50);
    expect(convertedBooking.date, '01/12/2026 10:00');
    expect(convertedBooking.toMap(), row);
  });

  test('whole number SQLite total values properly convert to doubles', () {
    final Map<String, Object?> row = booking.toMap();
    row['total'] = 23.00;
    final Booking convertedBooking = Booking.fromMap(row);
    expect(convertedBooking.total, 23.00);
    expect(convertedBooking.total, isA<double>());
  });
}
