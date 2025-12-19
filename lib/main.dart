import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:tewo_tdk/core/services/export_service.dart';
import 'package:tewo_tdk/core/services/project_service.dart';
import 'package:tewo_tdk/core/utils/app_logger.dart';
import 'package:tewo_tdk/ui/main_interface.dart';
import 'package:window_manager/window_manager.dart';

void main() async {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    AppLogger.info("App starting...");

    try {
      await windowManager.ensureInitialized();
      WindowOptions windowOptions = const WindowOptions(
        size: Size(1280, 720),
        center: true,
        backgroundColor: Colors.transparent,
        skipTaskbar: false,
        titleBarStyle: TitleBarStyle.normal,
      );
      await windowManager.waitUntilReadyToShow(windowOptions, () async {
        await windowManager.show();
        await windowManager.focus();
      });
      AppLogger.info("Window initialized");
    } catch (e, stack) {
      AppLogger.error("Failed to initialize window manager", e, stack);
    }

    runApp(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ProjectService()),
          Provider(create: (_) => ExportService()),
        ],
        child: const MyApp(),
      ),
    );
  }, (error, stack) {
    AppLogger.error("Unhandled error in main zone", error, stack);
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    ErrorWidget.builder = (FlutterErrorDetails details) {
      return Material(
        color: Colors.deepPurple.shade900,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline,
                      color: Colors.redAccent, size: 48),
                  const SizedBox(height: 16),
                  const Text('Application Error',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(details.exceptionAsString(),
                      style: const TextStyle(color: Colors.white70),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      // Attempt to recover by reloading or resetting state could go here.
                      // For now, we just print to console.
                      debugPrint("User acknowledged crash.");
                    },
                    child: const Text("Dismiss"),
                  )
                ],
              ),
            ),
          ),
        ),
      );
    };

    return MaterialApp(
      title: 'TeWo TDK',
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6200EA),
          brightness: Brightness.dark,
        ),
        textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
        useMaterial3: true,
      ),
      home: const MainInterface(),
    );
  }
}
