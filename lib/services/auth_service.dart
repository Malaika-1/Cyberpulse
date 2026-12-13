import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'device_user_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  User? get currentUser => _auth.currentUser;

  Future<void> _initializeUserWorkspace(String uid) async {
    final workspaceRef = _database.ref('users/$uid');

    await workspaceRef.update({
      'workspaceInitialized': true,
    });
  }

  // ============================================================
  // SIGN UP
  // ============================================================

  Future<String?> signUp({
    required String name,
    required String email,
    required String password,
    required String role,
    String institution = '',
    String researchPurpose = '',
    required bool termsAccepted,
  }) async {
    User? user;

    try {
      // ----------------------------------------------------------
      // BASIC VALIDATION
      // ----------------------------------------------------------

      if (!termsAccepted) {
        return 'Please accept the authorized-use agreement.';
      }

      final cleanName = name.trim();
      final cleanEmail = email.trim().toLowerCase();
      final cleanRole = role.trim();

      if (cleanName.isEmpty) {
        return 'Please enter your name.';
      }

      if (cleanEmail.isEmpty) {
        return 'Please enter your email address.';
      }

      if (password.isEmpty) {
        return 'Please enter a password.';
      }

      if (cleanRole != 'common_user' &&
          cleanRole != 'student_researcher') {
        return 'Invalid account role selected.';
      }

      // ----------------------------------------------------------
      // CREATE FIREBASE AUTH ACCOUNT
      // ----------------------------------------------------------

      final credential =
          await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      user = credential.user;

      if (user == null) {
        return 'Unable to create your account.';
      }

      final uid = user.uid;

      // ----------------------------------------------------------
      // UPDATE FIREBASE AUTH DISPLAY NAME
      // ----------------------------------------------------------

      await user.updateDisplayName(cleanName);

      // Reload so Firebase Auth has the latest user information.
      await user.reload();

      user = _auth.currentUser;

      if (user == null) {
        return 'Unable to load your account.';
      }

      // ----------------------------------------------------------
      // CREATE USER PROFILE IN RTDB
      // ----------------------------------------------------------

      final userRef = _database.ref('users/$uid');

      final userProfile = <String, dynamic>{
        'name': cleanName,
        'email': cleanEmail,

        'role': cleanRole,
        'roleStatus': 'active',

        'institution': institution.trim(),
        'researchPurpose': researchPurpose.trim(),

        'emailVerified': user.emailVerified,

        'termsAccepted': true,
        'termsVersion': '1.0',
        'termsAcceptedAt': ServerValue.timestamp,

        'createdAt': ServerValue.timestamp,
        'lastLoginAt': null,
      };

      await userRef.set(userProfile);

      // Initialize user's workspace
      await _initializeUserWorkspace(uid);

      // ----------------------------------------------------------
      // VERIFY PROFILE WAS SAVED
      // ----------------------------------------------------------

      final savedProfile = await userRef.get();

      if (!savedProfile.exists) {
        print(
          'ERROR: Firebase Auth user created, '
          'but RTDB profile was not created.',
        );

        return 'Account created, but your profile could not be saved. '
            'Please try again.';
      }

      final savedRole =
          savedProfile.child('role').value?.toString();

      print('==========================================');
      print('CYBERPULSE SIGN UP');
      print('UID  : $uid');
      print('Email: $cleanEmail');
      print('Role : $savedRole');
      print('==========================================');

      // ----------------------------------------------------------
      // SEND EMAIL VERIFICATION
      // ----------------------------------------------------------

      await user.sendEmailVerification();

      return null;
    } on FirebaseAuthException catch (e) {
      print(
        'Firebase Auth signup error: ${e.code}',
      );

      return _authError(e.code);
    } on FirebaseException catch (e) {
      print(
        'Firebase Database signup error: '
        '${e.code} - ${e.message}',
      );

      return 'Account was created, but your profile could not be saved. '
          'Please check your internet connection and try again.';
    } catch (e) {
      print(
        'Signup unexpected error: $e',
      );

      return 'Unable to create your account. Please try again.';
    }
  }

  // ============================================================
  // LOGIN
  // ============================================================

  Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      final cleanEmail = email.trim().toLowerCase();

      if (cleanEmail.isEmpty) {
        return 'Please enter your email address.';
      }

      if (password.isEmpty) {
        return 'Please enter your password.';
      }

      // ----------------------------------------------------------
      // FIREBASE AUTH LOGIN
      // ----------------------------------------------------------

      final credential =
          await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      User? user = credential.user;

      if (user == null) {
        return 'Unable to sign in.';
      }

      // ----------------------------------------------------------
      // REFRESH FIREBASE AUTH USER
      // ----------------------------------------------------------

      await user.reload();

      user = _auth.currentUser;

      if (user == null) {
        return 'Unable to load your account.';
      }

      // ----------------------------------------------------------
      // EMAIL VERIFICATION
      // ----------------------------------------------------------

      if (!user.emailVerified) {
        await _auth.signOut();

        return 'Please verify your email before signing in.';
      }

      // ----------------------------------------------------------
      // USER PROFILE REFERENCE
      //
      // IMPORTANT:
      // The RTDB key MUST be Firebase Auth UID.
      // ----------------------------------------------------------

      final userRef =
          _database.ref('users/${user.uid}');

      DataSnapshot? snapshot;

      // ----------------------------------------------------------
      // RETRY PROFILE READ
      //
      // A temporary network/database delay should NOT be treated
      // as "profile missing".
      // ----------------------------------------------------------

      for (int attempt = 1; attempt <= 3; attempt++) {
        try {
          print(
            'Reading user profile '
            '(attempt $attempt/3)...',
          );

          snapshot = await userRef.get();

          if (snapshot.exists) {
            print(
              'User profile found on attempt $attempt.',
            );

            break;
          }

          print(
            'Profile not found on attempt $attempt.',
          );
        } on FirebaseException catch (e) {
          print(
            'Profile read error on attempt '
            '$attempt: ${e.code} - ${e.message}',
          );
        } catch (e) {
          print(
            'Profile read unexpected error '
            'on attempt $attempt: $e',
          );
        }

        if (attempt < 3) {
          await Future.delayed(
            const Duration(milliseconds: 700),
          );
        }
      }

      // ----------------------------------------------------------
      // PROFILE STILL NOT FOUND
      // ----------------------------------------------------------

      if (snapshot == null || !snapshot.exists) {
        print('==========================================');
        print('CYBERPULSE LOGIN - PROFILE NOT FOUND');
        print('UID  : ${user.uid}');
        print('Email: ${user.email}');
        print('==========================================');

        await _auth.signOut();

        return 'Your account profile is missing. '
            'Please contact support or complete profile setup.';
      }

      // ----------------------------------------------------------
      // READ ROLE
      // ----------------------------------------------------------

      final role =
          snapshot.child('role').value?.toString();

      print(
        'Profile found. Role: $role',
      );

      if (role != 'common_user' &&
          role != 'student_researcher') {
        await _auth.signOut();

        return 'Your account role is invalid. '
            'Please contact support.';
      }

      // ----------------------------------------------------------
      // UPDATE LOGIN INFORMATION
      //
      // update() changes ONLY these fields.
      // It does NOT overwrite the complete profile.
      // ----------------------------------------------------------

      try {
        await userRef.update({
          'emailVerified': true,
          'lastLoginAt': ServerValue.timestamp,
        });
      } catch (e) {
        // Do not fail an otherwise successful login merely
        // because lastLoginAt could not be updated.
        print(
          'WARNING: Could not update lastLoginAt: $e',
        );
      }

      try {
        await DeviceUserService.setActiveUser();
      } catch (e) {
        print('WARNING: Could not set active device user on login: $e');
      }

      // ----------------------------------------------------------
      // SUCCESS
      // ----------------------------------------------------------

      print('==========================================');
      print('CYBERPULSE LOGIN SUCCESS');
      print('UID  : ${user.uid}');
      print('Email: ${user.email}');
      print('Role : $role');
      print('==========================================');

      return null;
    } on FirebaseAuthException catch (e) {
      print(
        'Firebase Auth login error: ${e.code}',
      );

      return _authError(e.code);
    } on FirebaseException catch (e) {
      print(
        'Firebase Database login error: '
        '${e.code} - ${e.message}',
      );

      return 'Unable to load your profile. '
          'Please try again.';
    } catch (e) {
      print(
        'Login unexpected error: $e',
      );

      return 'Unable to sign in. Please try again.';
    }
  }

  // ============================================================
  // GOOGLE SIGN IN
  // ============================================================

  Future<String?> signInWithGoogle() async {
    try {
      // ----------------------------------------------------------
      // GOOGLE ACCOUNT
      // ----------------------------------------------------------

      final googleUser =
          await GoogleSignIn().signIn();

      if (googleUser == null) {
        return 'Google sign in cancelled.';
      }

      // ----------------------------------------------------------
      // GOOGLE AUTHENTICATION
      // ----------------------------------------------------------

      final googleAuth =
          await googleUser.authentication;

      final credential =
          GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // ----------------------------------------------------------
      // FIREBASE AUTH
      // ----------------------------------------------------------

      final result =
          await _auth.signInWithCredential(
        credential,
      );

      User? user = result.user;

      if (user == null) {
        return 'Unable to sign in with Google.';
      }

      await user.reload();

      user = _auth.currentUser;

      if (user == null) {
        return 'Unable to load your Google account.';
      }

      // ----------------------------------------------------------
      // CHECK PROFILE
      // ----------------------------------------------------------

      final userRef =
          _database.ref('users/${user.uid}');

      DataSnapshot? snapshot;

      for (int attempt = 1; attempt <= 3; attempt++) {
        try {
          print(
            'Google profile read '
            '(attempt $attempt/3)...',
          );

          snapshot = await userRef.get();

          if (snapshot.exists) {
            break;
          }
        } on FirebaseException catch (e) {
          print(
            'Google profile read error: '
            '${e.code} - ${e.message}',
          );
        } catch (e) {
          print(
            'Google profile read unexpected error: $e',
          );
        }

        if (attempt < 3) {
          await Future.delayed(
            const Duration(milliseconds: 700),
          );
        }
      }

      // ----------------------------------------------------------
      // PROFILE DOES NOT EXIST
      //
      // This is different from email/password login:
      // Google users can legitimately require profile setup.
      // ----------------------------------------------------------

      if (snapshot == null || !snapshot.exists) {
        print('==========================================');
        print('GOOGLE LOGIN - PROFILE SETUP REQUIRED');
        print('UID  : ${user.uid}');
        print('Email: ${user.email}');
        print('==========================================');

        await _auth.signOut();

        return 'PROFILE_SETUP_REQUIRED';
      }

      // ----------------------------------------------------------
      // CHECK ROLE
      // ----------------------------------------------------------

      final role =
          snapshot.child('role').value?.toString();

      if (role != 'common_user' &&
          role != 'student_researcher') {
        await _auth.signOut();

        return 'Your account role is invalid. '
            'Please complete profile setup.';
      }

      // ----------------------------------------------------------
      // UPDATE LOGIN INFORMATION
      // ----------------------------------------------------------

      try {
        await userRef.update({
          'emailVerified': user.emailVerified,
          'lastLoginAt': ServerValue.timestamp,
        });
      } catch (e) {
        print(
          'WARNING: Could not update Google lastLoginAt: $e',
        );
      }

      try {
        await DeviceUserService.setActiveUser();
      } catch (e) {
        print('WARNING: Could not set active device user on login: $e');
      }

      print('==========================================');
      print('CYBERPULSE GOOGLE LOGIN SUCCESS');
      print('UID  : ${user.uid}');
      print('Email: ${user.email}');
      print('Role : $role');
      print('==========================================');

      return null;
    } on FirebaseAuthException catch (e) {
      print(
        'Google Firebase Auth error: ${e.code}',
      );

      return _authError(e.code);
    } on FirebaseException catch (e) {
      print(
        'Google database error: '
        '${e.code} - ${e.message}',
      );

      return 'Unable to load your profile. '
          'Please try again.';
    } catch (e) {
      print(
        'Google sign in error: $e',
      );

      return 'Google sign in failed. Please try again.';
    }
  }

  // ============================================================
  // LOGOUT
  // ============================================================

  Future<void> logout() async {
    try {
      await _database.ref('devices/esp32_CP_DEVICE/activeUid').set('');
    } catch (e) {
      print('Clear activeUid error: $e');
    }

    try {
      await _auth.signOut();
    } catch (e) {
      print('Firebase logout error: $e');
    }

    try {
      await GoogleSignIn().signOut();
    } catch (e) {
      print('Google logout error: $e');
    }
  }

  // ============================================================
  // RESET PASSWORD
  // ============================================================

  Future<String?> resetPassword(
    String email,
  ) async {
    try {
      final cleanEmail =
          email.trim().toLowerCase();

      if (cleanEmail.isEmpty) {
        return 'Please enter your email address.';
      }

      await _auth.sendPasswordResetEmail(
        email: cleanEmail,
      );

      return null;
    } on FirebaseAuthException catch (e) {
      return _authError(e.code);
    } catch (e) {
      print(
        'Password reset error: $e',
      );

      return 'Unable to send password reset email.';
    }
  }

  // ============================================================
  // CHANGE PASSWORD
  // ============================================================

  Future<String?> changePassword({
    required String newPassword,
  }) async {
    try {
      final user = _auth.currentUser;

      if (user == null) {
        return 'You are not signed in.';
      }

      if (newPassword.isEmpty) {
        return 'Please enter a new password.';
      }

      await user.updatePassword(newPassword);

      return null;
    } on FirebaseAuthException catch (e) {
      return _authError(e.code);
    } catch (e) {
      print(
        'Change password error: $e',
      );

      return 'Unable to change password.';
    }
  }

  // ============================================================
  // RESEND EMAIL VERIFICATION
  // ============================================================

  Future<String?> resendVerificationEmail() async {
    try {
      final user = _auth.currentUser;

      if (user == null) {
        return 'No account is currently signed in.';
      }

      // Reload latest Firebase Auth state.
      await user.reload();

      final refreshedUser = _auth.currentUser;

      if (refreshedUser == null) {
        return 'Unable to load your account.';
      }

      if (refreshedUser.emailVerified) {
        return 'Your email is already verified.';
      }

      await refreshedUser.sendEmailVerification();

      return null;
    } on FirebaseAuthException catch (e) {
      return _authError(e.code);
    } catch (e) {
      print(
        'Verification email error: $e',
      );

      return 'Unable to send verification email.';
    }
  }

  // ============================================================
  // AUTH ERROR HANDLING
  // ============================================================

  String _authError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email is already registered.';

      case 'invalid-email':
        return 'Please enter a valid email address.';

      case 'weak-password':
        return 'Please choose a stronger password.';

      case 'user-not-found':
        return 'Incorrect email or password.';

      case 'wrong-password':
        return 'Incorrect email or password.';

      case 'invalid-credential':
        return 'Incorrect email or password.';

      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';

      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';

      case 'operation-not-allowed':
        return 'This sign-in method is currently unavailable.';

      case 'user-disabled':
        return 'This account has been disabled.';

      case 'requires-recent-login':
        return 'Please sign in again before changing your password.';

      default:
        return 'Authentication failed. Please try again.';
    }
  }
}