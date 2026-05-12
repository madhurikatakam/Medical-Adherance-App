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
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyC8MEmAz6CUJzsHuh4AKHvEDQgHhNAAtN8',
    appId: '1:757377478064:web:18a9ab638ed2ecb182fa75',
    messagingSenderId: '757377478064',
    projectId: 'software-project-dcb89',
    authDomain: 'software-project-dcb89.firebaseapp.com',
    storageBucket: 'software-project-dcb89.firebasestorage.app',
    measurementId: 'G-DS61X8EL60',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCpL1VsBzOg4zIVKAszZlSKBpoJzBb3jOI',
    appId: '1:757377478064:android:e0b4b54f782ceede82fa75',
    messagingSenderId: '757377478064',
    projectId: 'software-project-dcb89',
    storageBucket: 'software-project-dcb89.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAI6jMOI8RP2Qi-ekZuyJdgD1zxEJadtEQ',
    appId: '1:757377478064:ios:18a11f26d64d1c8882fa75',
    messagingSenderId: '757377478064',
    projectId: 'software-project-dcb89',
    storageBucket: 'software-project-dcb89.firebasestorage.app',
    iosBundleId: 'com.example.medApp',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyAI6jMOI8RP2Qi-ekZuyJdgD1zxEJadtEQ',
    appId: '1:757377478064:ios:18a11f26d64d1c8882fa75',
    messagingSenderId: '757377478064',
    projectId: 'software-project-dcb89',
    storageBucket: 'software-project-dcb89.firebasestorage.app',
    iosBundleId: 'com.example.medApp',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyC8MEmAz6CUJzsHuh4AKHvEDQgHhNAAtN8',
    appId: '1:757377478064:web:40a3bd194030695282fa75',
    messagingSenderId: '757377478064',
    projectId: 'software-project-dcb89',
    authDomain: 'software-project-dcb89.firebaseapp.com',
    storageBucket: 'software-project-dcb89.firebasestorage.app',
    measurementId: 'G-C0VPDTZ718',
  );

}