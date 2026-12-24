import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'models.dart';
import 'repo.dart';

/// Status login dan profil pengguna yang sedang masuk. Halaman membaca peran dari sini.
class Session extends ChangeNotifier {
  User? user;
  UserProfile? profile;
  bool loading = true;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<UserProfile?>? _profileSub;

  Session() {
    _authSub = Repo.auth.authStateChanges().listen((u) {
      user = u;
      _profileSub?.cancel();
      profile = null;
      if (u == null) {
        loading = false;
        notifyListeners();
        return;
      }
      loading = true;
      notifyListeners();
      _profileSub = Repo.profil(u.uid).listen(
        (p) {
          profile = p;
          loading = false;
          notifyListeners();
        },
        onError: (_) {
          loading = false;
          notifyListeners();
        },
      );
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}
