// Generated from the registered Android Firebase app.
// These identifiers are configuration values, not server credentials.
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('Web Firebase configuration has not been added yet.');
    }
    return android;
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBPVteuWCDalZTzSnlCTvFio9OSu6vNDqA',
    appId: '1:899672106758:android:f0d16b83a275cb342ea087',
    messagingSenderId: '899672106758',
    projectId: 'tiktok-live-f71dd',
    storageBucket: 'tiktok-live-f71dd.firebasestorage.app',
  );
}
