import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_parking/data/repositories/auth_repository.dart';
import 'package:smart_parking/features/authentication/screens/forgot_password_screen.dart';
import 'package:smart_parking/features/authentication/screens/login_screen.dart';
import 'package:smart_parking/features/authentication/screens/register_screen.dart';
import 'package:smart_parking/features/authentication/widgets/auth_primary_button.dart';
import 'package:smart_parking/features/authentication/widgets/auth_text_field.dart';

class _FakeAuthRepository implements AuthRepository {
  Completer<void>? pendingAction;
  String? signedInEmail;
  String? registeredName;
  String? registeredEmail;
  String? resetEmail;

  @override
  Future<void> signIn({required String email, required String password}) async {
    signedInEmail = email;
    if (pendingAction != null) {
      await pendingAction!.future;
    }
  }

  @override
  Future<void> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    registeredName = name;
    registeredEmail = email;
    if (pendingAction != null) {
      await pendingAction!.future;
    }
  }

  @override
  Future<void> sendPasswordReset({required String email}) async {
    resetEmail = email;
    if (pendingAction != null) {
      await pendingAction!.future;
    }
  }
}

void main() {
  testWidgets(
    'LoginScreen renders AuthTextField and AuthPrimaryButton, validates, toggles obscure, and shows loading',
    (tester) async {
      final completer = Completer<void>();
      final repo = _FakeAuthRepository()..pendingAction = completer;
      var succeeded = false;

      await tester.pumpWidget(
        MaterialApp(
          home: LoginScreen(
            authRepository: repo,
            onSuccess: () => succeeded = true,
          ),
        ),
      );

      expect(find.byType(AuthTextField), findsNWidgets(2));
      expect(find.byType(AuthPrimaryButton), findsOneWidget);

      // Submitting empty fields shows validation messages.
      await tester.tap(find.text('Sign In'));
      await tester.pump();
      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);

      // Visibility toggle switches icon state.
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pump();
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

      // Valid submission shows loading spinner and invokes onSuccess once completed.
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email address'),
        'driver@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'secret123',
      );
      await tester.tap(find.text('Sign In'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(repo.signedInEmail, 'driver@example.com');

      completer.complete();
      await tester.pumpAndSettle();
      expect(succeeded, isTrue);
    },
  );

  testWidgets(
    'RegisterScreen renders AuthTextField and AuthPrimaryButton and checks password match',
    (tester) async {
      final repo = _FakeAuthRepository();
      var succeeded = false;

      await tester.pumpWidget(
        MaterialApp(
          home: RegisterScreen(
            authRepository: repo,
            onSuccess: () => succeeded = true,
          ),
        ),
      );

      expect(find.byType(AuthTextField), findsNWidgets(4));
      expect(find.byType(AuthPrimaryButton), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full name'),
        'Mahmoud',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email address'),
        'mahmoud@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'secret123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm password'),
        'different',
      );

      await tester.tap(find.byType(AuthPrimaryButton));
      await tester.pump();
      expect(find.text('Passwords do not match'), findsOneWidget);
      expect(succeeded, isFalse);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm password'),
        'secret123',
      );
      await tester.tap(find.byType(AuthPrimaryButton));
      await tester.pumpAndSettle();

      expect(repo.registeredName, 'Mahmoud');
      expect(repo.registeredEmail, 'mahmoud@example.com');
      expect(succeeded, isTrue);
    },
  );

  testWidgets(
    'ForgotPasswordScreen renders AuthTextField and AuthPrimaryButton and shows success state',
    (tester) async {
      final repo = _FakeAuthRepository();
      var returnedToSignIn = false;

      await tester.pumpWidget(
        MaterialApp(
          home: ForgotPasswordScreen(
            authRepository: repo,
            onBackToSignIn: () => returnedToSignIn = true,
          ),
        ),
      );

      expect(find.byType(AuthTextField), findsOneWidget);
      expect(find.byType(AuthPrimaryButton), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email address'),
        'driver@example.com',
      );
      await tester.tap(find.text('Send Reset Link'));
      await tester.pumpAndSettle();

      expect(repo.resetEmail, 'driver@example.com');
      expect(find.text('Check your email'), findsOneWidget);
      expect(find.byType(AuthPrimaryButton), findsOneWidget);

      await tester.tap(find.text('Back to Sign In'));
      await tester.pump();
      expect(returnedToSignIn, isTrue);
    },
  );
}
