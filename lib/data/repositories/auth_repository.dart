/// Exception thrown by [AuthRepository] with a user-friendly error message.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Repository contract for shared authentication operations.
abstract class AuthRepository {
  /// Registers a new user with [email] and [password], then sets their
  /// display name to [name].
  Future<void> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  });

  /// Signs in an existing user with [email] and [password].
  Future<void> signIn({required String email, required String password});

  /// Sends a password reset email to [email].
  Future<void> sendPasswordReset({required String email});
}
