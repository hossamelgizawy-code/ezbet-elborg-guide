// Generated from official Firebase SDK configs for project spring-memento-x4flp.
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
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDVnuM3j4JIPdnYx_NMAyMBM4UtgdD2g6A',
    appId: '1:675012859731:web:f89fc9ff78a5ba4dc733a6',
    messagingSenderId: '675012859731',
    projectId: 'spring-memento-x4flp',
    authDomain: 'spring-memento-x4flp.firebaseapp.com',
    storageBucket: 'spring-memento-x4flp.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyACZLWl3dwENBYHCi1LNbV6CiohvUILMoI',
    appId: '1:675012859731:android:d0c92272dc74cc3ec733a6',
    messagingSenderId: '675012859731',
    projectId: 'spring-memento-x4flp',
    storageBucket: 'spring-memento-x4flp.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCDQZs3SlmLq_GwbOyKdQoMdyNYeJQI-Yc',
    appId: '1:675012859731:ios:b40424fe596888b7c733a6',
    messagingSenderId: '675012859731',
    projectId: 'spring-memento-x4flp',
    storageBucket: 'spring-memento-x4flp.firebasestorage.app',
    iosBundleId: 'com.ezbetelborg.ezbetElborgGuide',
  );
}
