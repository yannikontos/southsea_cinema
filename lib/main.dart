import 'package:flutter/material.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/views/account_settings.dart';
import 'package:southsea_cinema/views/home_view.dart';
import 'package:southsea_cinema/views/movie_basket.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

ThemeData _buildCinemaTheme(Brightness brightness) {
  final bool isDark = brightness == Brightness.dark;
  final Color textColor = isDark ? cinemaFontWhite : const Color(0xFF20232D);
  final Color mutedTextColor =
      isDark ? cinemaFontMuted : const Color(0xFF5F6672);
  final Color surfaceColor = isDark ? cinemaSurface : Colors.white;
  final ColorScheme colorScheme = ColorScheme.fromSeed(
    seedColor: cinemaBrand,
    brightness: brightness,
  ).copyWith(
    primary: isDark ? cinemaBrand : cinemaBrandDark,
    onPrimary: Colors.white,
    surface: surfaceColor,
    onSurface: textColor,
    onSurfaceVariant: mutedTextColor,
  );

  return ThemeData(
    brightness: brightness,
    colorScheme: colorScheme,
    scaffoldBackgroundColor:
        isDark ? cinemaBackground : const Color(0xFFF2F4F7),
    appBarTheme: AppBarTheme(
      backgroundColor: surfaceColor,
      foregroundColor: textColor,
      iconTheme: IconThemeData(color: colorScheme.primary),
      titleTextStyle: cinemaHeaderStyle.copyWith(color: textColor),
      elevation: 0,
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: isDark ? cinemaBackground : Colors.white,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surfaceColor,
    ),
  );
}

class SouthseaCinemaApp extends StatefulWidget {
  const SouthseaCinemaApp({super.key});

  @override
  State<SouthseaCinemaApp> createState() => _SouthseaCinemaAppState();
}

class _SouthseaCinemaAppState extends State<SouthseaCinemaApp> {
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();
  ThemeMode _themeMode = ThemeMode.dark;
  String? _themePreferenceError;

  @override
  void initState() {
    super.initState();
    _loadThemeMode();
  }

  Future<void> _loadThemeMode() async {
    try {
      final String? savedMode = await _preferences.getString(prefThemeMode);
      if (!mounted) {
        return;
      }
      setState(() {
        _themeMode = savedMode == 'light' ? ThemeMode.light : ThemeMode.dark;
        _themePreferenceError = null;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _themePreferenceError = 'Could not load theme preference: $error';
      });
    }
  }

  void _updateThemeMode(ThemeMode themeMode) {
    setState(() {
      _themeMode = themeMode;
      _themePreferenceError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Southsea Cinema & Arts Centre",
      debugShowCheckedModeBanner: false,
      theme: _buildCinemaTheme(Brightness.light),
      darkTheme: _buildCinemaTheme(Brightness.dark),
      themeMode: _themeMode,
      builder: (BuildContext context, Widget? child) {
        final String? errorMessage = _themePreferenceError;
        final Widget appChild = child ?? const SizedBox.shrink();
        if (errorMessage == null) {
          return appChild;
        }
        return Column(
          children: [
            MaterialBanner(
              content: Text(errorMessage),
              actions: [
                TextButton(
                  onPressed: () {
                    setState(() {
                      _themePreferenceError = null;
                    });
                  },
                  child: const Text('DISMISS'),
                ),
              ],
            ),
            Expanded(child: appChild),
          ],
        );
      },
      initialRoute: '/',
      routes: {
        '/': (context) => const HomeView(),
        '/basket': (context) => MovieBasket(),
        '/settings': (context) => AccountSettings(
              onThemeModeChanged: _updateThemeMode,
            ),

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
