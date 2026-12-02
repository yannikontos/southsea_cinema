import 'package:flutter/material.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/views/account_settings.dart';
import 'package:southsea_cinema/views/home_view.dart';
import 'package:southsea_cinema/views/movie_basket.dart';
import 'package:sqflite/sqflite.dart';
// import 'package:southsea_cinema/views/movie_listing.dart';
// import 'package:southsea_cinema/models/movie.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;

bool isSupportedPlatform() {
  if (kIsWeb) {
    return false;
  }
  if (defaultTargetPlatform == TargetPlatform.android) {
    return true;
  }
  return false;
}

void main() {
  if (isSupportedPlatform()) {
    if (databaseFactoryOrNull == null) {
      databaseFactory = databaseFactorySqflitePlugin;
    }
    runApp(const SouthseaCinemaApp());
  } else {
    runApp(const UnsupportedPlatformApp());
  }
}

class SouthseaCinemaApp extends StatelessWidget {
  const SouthseaCinemaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Southsea Cinema & Arts Centre",
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: cinemaBackground,
        colorScheme: ColorScheme.fromSeed(
          seedColor: cinemaBrand,
          primary: cinemaBrand,
          surface: cinemaSurface,
        ),
        appBarTheme: const AppBarTheme(
            backgroundColor: cinemaSurface,
            iconTheme: IconThemeData(color: cinemaBrand),
            titleTextStyle: cinemaHeaderStyle,
            elevation: 0),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const HomeView(),
        '/basket': (context) => MovieBasket(),
        '/settings': (context) => AccountSettings(),

        // '/listing': (context) => MovieListing(
        //     movie: Movie(
        //         id: 'odyssey2026',
        //         title: "The Odyssey",
        //         ageRating: "(15)",
        //         description: "a dummy text...",
        //         imagePath: "assets/images/odyssey.jpg",
        //         screeningTime: ["7:00 PM", "9:30 PM"]),
        //     screeningTime: "7:00 PM"),
      },
    );
  }
}

class UnsupportedPlatformApp extends StatelessWidget {
  const UnsupportedPlatformApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'This app saves orders with SQLite and is set up to run on '
              'Android only. Stop the app and run it on an Android emulator '
              'or device instead.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
