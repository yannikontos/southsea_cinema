import 'package:southsea_cinema/models/booking_item.dart';

class Booking {
  final int? id;
  final int bookingNumber;
  final String summary;
  final double total;
  final String date;
  final List<BookingItem> items;

  const Booking({
    this.id,
    required this.bookingNumber,
    required this.summary,
    required this.total,
    required this.date,
    this.items = const <BookingItem>[],
  });

  Map<String, Object?> toMap() {
    final Map<String, Object?> bookingData = <String, Object?>{
      'booking_number': bookingNumber,
      'summary': summary,
      'total': total,
      'date': date
    };
    if (id != null) {
      bookingData['id'] = id;
    }
    return bookingData;
  }

  factory Booking.fromMap(
    Map<String, Object?> map, {
    List<BookingItem> items = const <BookingItem>[],
  }) {
    final int bookingNumber = map['booking_number'] as int;
    final String summary = map['summary'] as String;
    final double total = (map['total'] as num).toDouble();
    final String date = map['date'] as String;

    return Booking(
      id: map['id'] as int?,
      bookingNumber: bookingNumber,
      summary: summary,
      total: total,
      date: date,
      items: items,
    );
  }
}
