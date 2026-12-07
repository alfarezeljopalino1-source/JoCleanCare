// File konfigurasi Firebase Options.
// File ini akan digenerate secara resmi via FlutterFire CLI (`flutterfire configure`),
// atau diisi dengan credentials dari Firebase Console Anda.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not configured for this platform.',
        );
    }
  }

  // Konfigurasi Web Firebase JoCleanCare
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAxM6XqY72XdWJiZ4mWYQOVbZqdcl13DFQ',
    appId: '1:1026641099095:web:c7e299ae90d88eb6aa6612',
    messagingSenderId: '1026641099095',
    projectId: 'jocleancare-47bc1',
    authDomain: 'jocleancare-47bc1.firebaseapp.com',
    storageBucket: 'jocleancare-47bc1.firebasestorage.app',
    measurementId: 'G-Z5W9MNYCSW',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSy_YOUR_ANDROID_API_KEY_HERE',
    appId: '1:1234567890:android:abcdef123456',
    messagingSenderId: '1234567890',
    projectId: 'jocleancare',
    storageBucket: 'jocleancare.appspot.com',
  );
}
