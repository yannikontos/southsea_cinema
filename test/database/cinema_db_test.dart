import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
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
      version: 2,
      onConfigure: (Database db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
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

  test('opens a new database and inserts its sample bookings', () async {
    final Directory temporaryDirectory =
        await Directory.systemTemp.createTemp('cinema_database_test_');
    final String originalDatabasePath =
        await databaseFactory.getDatabasesPath();

    try {
      await cinemaDatabase.close();
      await databaseFactory.setDatabasesPath(temporaryDirectory.path);

      final Database openedDatabase = await cinemaDatabase.database;
      final List<Booking> bookings = await cinemaDatabase.getAllBookings();

      expect(await cinemaDatabase.database, same(openedDatabase));
      expect(
        bookings.map((Booking booking) => booking.bookingNumber),
        <int>[2, 1, 0],
      );
      expect(
          bookings.every((Booking booking) => booking.items.isEmpty), isTrue);
    } finally {
      await cinemaDatabase.close();
      await databaseFactory.setDatabasesPath(originalDatabasePath);
      await temporaryDirectory.delete(recursive: true);
    }
  });

  test('inserts and reads booking items linked to their booking', () async {
    final Booking booking = Booking(
      bookingNumber: 5,
      summary: '2 x The Odyssey',
      total: 23.50,
      date: '01 Dec 2026 10:00',
      items: const <BookingItem>[
        BookingItem(
          movieTitle: 'The Odyssey',
          screeningTime: 'Thursday 8 Oct 2026 12:40',
          quantity: 2,
          unitPrice: 11,
          lineTotal: 22,
        ),
      ],
    );

    final int bookingId = await cinemaDatabase.insertBooking(booking);
    final List<Booking> bookings = await cinemaDatabase.getAllBookings();

    expect(bookings.single.id, bookingId);
    expect(bookings.single.items.single.movieTitle, 'The Odyssey');
    expect(
      bookings.single.items.single.screeningTime,
      'Thursday 8 Oct 2026 12:40',
    );
    expect(bookings.single.items.single.quantity, 2);
    expect(bookings.single.items.single.unitPrice, 11);
    expect(bookings.single.items.single.lineTotal, 22);
  });

  test('rolls back a booking when one of its items fails to insert', () async {
    await database.execute('''
      CREATE TRIGGER reject_booking_item
      BEFORE INSERT ON booking_items
      WHEN NEW.movie_title = 'Dune: Part Two'
      BEGIN
        SELECT RAISE(ABORT, 'Booking item insert failed');
      END
    ''');

    final Booking booking = Booking(
      bookingNumber: 0,
      summary: '1 x The Odyssey',
      total: 12.50,
      date: '01 Dec 2026 10:00',
      items: const <BookingItem>[
        BookingItem(
          movieTitle: 'The Odyssey',
          screeningTime: 'Thursday 8 Oct 2026 12:40',
          quantity: 1,
          unitPrice: 11,
          lineTotal: 11,
        ),
        BookingItem(
          movieTitle: 'Dune: Part Two',
          screeningTime: 'Friday 9 Oct 2026 18:00',
          quantity: 1,
          unitPrice: 12,
          lineTotal: 12,
        ),
      ],
    );

    await expectLater(
      cinemaDatabase.insertBooking(booking),
      throwsA(isA<Exception>()),
    );

    expect(await cinemaDatabase.getAllBookings(), isEmpty);
    expect(await database.query('booking_items'), isEmpty);
    expect(await cinemaDatabase.getNextBookingNumber(), 0);
  });

  test('upgrades a version 1 database without losing its bookings', () async {
    final Directory temporaryDirectory =
        await Directory.systemTemp.createTemp('cinema_migration_test_');
    final String filePath = join(temporaryDirectory.path, 'cinema.db');

    try {
      final Database legacyDatabase = await openDatabase(
        filePath,
        version: 1,
        onCreate: (Database db, int version) async {
          await db.execute('''
            CREATE TABLE bookings (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              booking_number INTEGER NOT NULL,
              summary TEXT NOT NULL,
              total REAL NOT NULL,
              date TEXT NOT NULL
            )
          ''');
        },
      );
      await legacyDatabase.insert('bookings', <String, Object?>{
        'booking_number': 3,
        'summary': 'A booking made before the upgrade',
        'total': 14.50,
        'date': '01 Dec 2026 10:00',
      });
      await legacyDatabase.close();

      final Database upgradedDatabase = await openDatabase(
        filePath,
        version: 2,
        onConfigure: (Database db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: cinemaDatabase.createTables,
        onUpgrade: (
          Database db,
          int oldVersion,
          int newVersion,
        ) =>
            cinemaDatabase.createTables(db, newVersion),
      );
      cinemaDatabase.setDatabase(upgradedDatabase);

      final List<Booking> bookings = await cinemaDatabase.getAllBookings();
      expect(bookings, hasLength(1));
      expect(bookings.single.bookingNumber, 3);
      expect(bookings.single.summary, 'A booking made before the upgrade');
      expect(bookings.single.items, isEmpty);
      expect(await upgradedDatabase.query('booking_items'), isEmpty);
    } finally {
      await cinemaDatabase.close();
      await temporaryDirectory.delete(recursive: true);
    }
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
    expect(await cinemaDatabase.database, same(database));
    await cinemaDatabase.close();

    expect(database.isOpen, isFalse);
  });
}
