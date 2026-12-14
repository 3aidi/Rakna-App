import 'package:material_ui/material_ui.dart';

/// Observable auth state driving go_router redirects (audit B7).
///
/// The router's synchronous `redirect` reads [value] and
/// `refreshListenable` re-evaluates it whenever the value changes, so no
/// redirect ever awaits Firestore (the async check happens in the app
/// shell / login flow, which then flips this gate).
class AuthGate extends ChangeNotifier {
  AuthGate(this._value);

  bool _value;

  bool get value => _value;

  set value(bool next) {
    if (next == _value) return;
    _value = next;
    notifyListeners();
  }
}
