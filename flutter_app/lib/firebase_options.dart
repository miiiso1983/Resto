import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

const bool kFirebaseConfigured = false;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform =>
      throw UnsupportedError('Configure a separate Resto Firebase project first.');
}
