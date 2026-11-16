import 'package:firebase_core/firebase_core.dart';
import '../../firebase_options.dart';

class FirebaseInitResult {
  final bool ok;
  final String? error;
  const FirebaseInitResult.success() : ok = true, error = null;
  const FirebaseInitResult.failure(this.error) : ok = false;
}


Future<FirebaseInitResult> initializeFirebase() async {
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    return const FirebaseInitResult.success();
  } catch (e) {
    return FirebaseInitResult.failure(e.toString());
  }
}
