// Minimal placeholder Firebase options for compilation.
// Replace with real values via FlutterFire when available.
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return const FirebaseOptions(
          apiKey: 'noop',
          appId: '1:000000000000:web:noop',
          messagingSenderId: '000000000000',
          projectId: 'noop-project',
        );
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return const FirebaseOptions(
          apiKey: 'noop',
          appId: '1:000000000000:web:noop',
          messagingSenderId: '000000000000',
          projectId: 'noop-project',
        );
      case TargetPlatform.fuchsia:
        return const FirebaseOptions(
          apiKey: 'noop',
          appId: '1:000000000000:web:noop',
          messagingSenderId: '000000000000',
          projectId: 'noop-project',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyC49tuQriwSQjBz-Y2JLFJvtbdmS7VHah4',
    appId: '1:58075955129:web:b70c27a51349ce95cd4068',
    messagingSenderId: '58075955129',
    projectId: 'whalebooking-e3ea2',
    authDomain: 'whalebooking-e3ea2.firebaseapp.com',
    storageBucket: 'whalebooking-e3ea2.firebasestorage.app',
  );
}
