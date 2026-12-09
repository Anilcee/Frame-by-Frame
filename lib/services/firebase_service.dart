import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import 'firebase_options_loader_stub.dart'
    if (dart.library.io) 'firebase_options_loader.dart' as options_loader;

class FirebaseService {
  FirebaseService._();

  static bool initialized = false;
  static int serverTimeOffsetMs = 0;
  static StreamSubscription<DatabaseEvent>? _offsetSubscription;

  static int get serverNowMs =>
      DateTime.now().millisecondsSinceEpoch + serverTimeOffsetMs;

  static Future<bool> initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        final options = await options_loader.loadFirebaseOptions();
        if (options == null) return false;
        await Firebase.initializeApp(options: options);
      }
      initialized = true;
      startServerTimeOffsetListener();
      return true;
    } on FirebaseException {
      return false;
    } catch (_) {
      return false;
    }
  }

  static void startServerTimeOffsetListener() {
    if (!initialized || _offsetSubscription != null) return;
    _offsetSubscription =
        database.ref('.info/serverTimeOffset').onValue.listen((event) {
      final offset = event.snapshot.value;
      if (offset is num) {
        serverTimeOffsetMs = offset.toInt();
      }
    });
  }

  static FirebaseAuth get auth => FirebaseAuth.instance;
  static FirebaseDatabase get database => FirebaseDatabase.instance;

  static Future<User?> signInAnonymously() async {
    if (!initialized) return null;
    final current = auth.currentUser;
    if (current != null) return current;
    return (await auth.signInAnonymously()).user;
  }
}
