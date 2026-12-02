import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  final CinemaDatabase cinemaDatabase = CinemaDatabase.instance;
  late Database database;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    database = await openDatabase(
      inMemoryDatabasePath,
      version: 1,
      onCreate: cinemaDatabase.createTables,
    );
    cinemaDatabase.setDatabase(database);
  });

  tearDown(() async {
    await cinemaDatabase.close();
  });

  test('inserts and reads bookings in descending booking number order',
      () async {
    final Booking olderBooking = Booking(
      bookingNumber: 0,
      summary: 'Earlier booking',
      total: 11.50,
      date: '01 Dec 2026 10:00',
    );
    final Booking newerBooking = Booking(
      bookingNumber: 1,
      summary: 'Later booking',
      total: 15.00,
      date: '01 Dec 2026 11:00',
    );

    expect(await cinemaDatabase.insertBooking(olderBooking), greaterThan(0));
    expect(await cinemaDatabase.insertBooking(newerBooking), greaterThan(0));

    final List<Booking> bookings = await cinemaDatabase.getAllBookings();
    expect(
      bookings.map((Booking booking) => booking.bookingNumber),
      <int>[1, 0],
    );
    expect(bookings.first.summary, 'Later booking');
  });

  test('returns the starting booking number and increments the maximum',
      () async {
    expect(await cinemaDatabase.getNextBookingNumber(), 0);

    await cinemaDatabase.insertBooking(
      Booking(
        bookingNumber: 0,
        summary: 'Existing booking',
        total: 11.50,
        date: '01 Dec 2026 10:00',
      ),
    );

    expect(await cinemaDatabase.getNextBookingNumber(), 1);
  });

  test('close closes the cached in-memory database', () async {
    await cinemaDatabase.close();

    expect(database.isOpen, isFalse);
  });
}
