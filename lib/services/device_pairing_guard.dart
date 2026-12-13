import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'device_user_service.dart';

class DevicePairingGuard {
  DevicePairingGuard._();

  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Returns the paired `deviceId` if paired with [DeviceUserService.deviceId],
  /// or `null` (and notifies the user) if unpaired. Call this at the top of every
  /// scan, capture, replay, emulate, or transmit handler.
  static Future<String?> ensurePaired(
    BuildContext context, {
    String actionLabel = 'perform this action',
    VoidCallback? onOpenPairing,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      if (context.mounted) {
        _showUnpairedSnackBar(
          context,
          'Please sign in and pair a CyberPulse device to $actionLabel.',
          onOpenPairing: onOpenPairing,
        );
      }
      return null;
    }

    try {
      final pairedDeviceId =
          await DeviceUserService.getPairedDeviceId(uid: user.uid);

      if (pairedDeviceId == null ||
          pairedDeviceId != DeviceUserService.deviceId) {
        if (context.mounted) {
          _showUnpairedSnackBar(
            context,
            'Device is unpaired. Pair CyberPulse to $actionLabel.',
            onOpenPairing: onOpenPairing,
          );
        }
        return null;
      }

      return pairedDeviceId;
    } catch (e) {
      debugPrint('Pairing guard check failed: $e');
      if (context.mounted) {
        _showUnpairedSnackBar(
          context,
          'Could not verify device pairing. Pair CyberPulse to $actionLabel.',
          onOpenPairing: onOpenPairing,
        );
      }
      return null;
    }
  }

  static void _showUnpairedSnackBar(
    BuildContext context,
    String message, {
    VoidCallback? onOpenPairing,
  }) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          action: onOpenPairing != null
              ? SnackBarAction(
                  label: 'Pair',
                  onPressed: onOpenPairing,
                )
              : null,
        ),
      );
  }
}