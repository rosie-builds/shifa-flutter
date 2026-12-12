import 'dart:io';

import 'package:flutter/services.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:shifa/data/db.dart';
import 'package:shifa/data/repo.dart';
import 'package:shifa/state/app_state.dart';

/// Loads the bundled Arabic fonts so widget tests and screenshots render
/// exactly like the shipped app.
Future<void> loadAppFonts() async {
  final messiri = FontLoader('ElMessiri')
    ..addFont(rootBundle.load('assets/fonts/ElMessiri[wght].ttf'));
  await messiri.load();

  // Material icons live in the SDK cache, not in the app bundle.
  final sdkIcons = File('${_flutterRoot()}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (sdkIcons.existsSync()) {
    final bytes = sdkIcons.readAsBytesSync();
    final icons = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await icons.load();
  }

  final plex = FontLoader('PlexArabic')
    ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Medium.ttf'))
    ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-SemiBold.ttf'));
  await plex.load();
}

/// Opens a fresh in-memory database with the demo seed.
///
/// The no-isolate factory is used so the futures complete inside the widget
/// test zone (an isolate would never be scheduled there).
Future<Repo> freshRepo() async {
  final db = await openAppDb(factory: databaseFactoryFfiNoIsolate, path: inMemoryDatabasePath);
  return Repo(db);
}

Future<AppState> freshState() async {
  final state = AppState(await freshRepo());
  await state.load();
  return state;
}

String _flutterRoot() {
  final env = Platform.environment['FLUTTER_ROOT'];
  if (env != null && env.isNotEmpty) return env;
  // .../bin/cache/dart-sdk/bin/dart -> .../ (flutter root)
  final exe = Platform.resolvedExecutable;
  final marker = exe.indexOf('/bin/cache/dart-sdk');
  if (marker > 0) return exe.substring(0, marker);
  return exe;
}

void initSqlite() {
  sqfliteFfiInit();
}
