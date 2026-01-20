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
    apiKey: 'AIzaSyC9pBFYKSjKjuKt83XX_GbJviGNNwLDfnA',
    appId: '1:274931319393:web:812c27d72056334801e020',
    messagingSenderId: '274931319393',
    projectId: 'apirabota',
    authDomain: 'apirabota.firebaseapp.com',
    storageBucket: 'apirabota.firebasestorage.app',
    measurementId: 'G-NF721GCW82',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyC9pBFYKSjKjuKt83XX_GbJviGNNwLDfnA',
    appId: '1:274931319393:web:812c27d72056334801e020',
    messagingSenderId: '274931319393',
    projectId: 'apirabota',
    storageBucket: 'apirabota.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyC9pBFYKSjKjuKt83XX_GbJviGNNwLDfnA',
    appId: '1:274931319393:web:812c27d72056334801e020',
    messagingSenderId: '274931319393',
    projectId: 'apirabota',
    storageBucket: 'apirabota.firebasestorage.app',
    iosBundleId: 'com.example.employeeApp',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyC9pBFYKSjKjuKt83XX_GbJviGNNwLDfnA',
    appId: '1:274931319393:web:812c27d72056334801e020',
    messagingSenderId: '274931319393',
    projectId: 'apirabota',
    storageBucket: 'apirabota.firebasestorage.app',
    iosBundleId: 'com.example.employeeApp',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyC9pBFYKSjKjuKt83XX_GbJviGNNwLDfnA',
    appId: '1:274931319393:web:812c27d72056334801e020',
    messagingSenderId: '274931319393',
    projectId: 'apirabota',
    storageBucket: 'apirabota.firebasestorage.app',
  );
}
