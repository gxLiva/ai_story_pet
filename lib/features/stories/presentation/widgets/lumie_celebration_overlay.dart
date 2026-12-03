import 'dart:math';

import 'package:flutter/material.dart';

class LumieCelebration {
  const LumieCelebration({required this.imagePath, required this.message});

  final String imagePath;
  final String message;
}

LumieCelebration pickRandomCelebration(List<LumieCelebration> celebrations) {
  return celebrations[Random().nextInt(celebrations.length)];
}

Future<bool?> showLumieCelebrationOverlay({
  required BuildContext context,
  required LumieCelebration celebration,
  required String dismissLabel,
  required Key overlayKey,
  required Key imageKey,
  required Key messageKey,
  String? primaryActionLabel,
  Key? primaryActionKey,
  String? secondaryActionLabel,
  Key? secondaryActionKey,
}) {
  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.68),
    transitionDuration: const Duration(milliseconds: 300),
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      );
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: curved, child: child),
      );
    },
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return _LumieCelebrationOverlay(
        celebration: celebration,
        dismissLabel: dismissLabel,
        overlayKey: overlayKey,
        imageKey: imageKey,
        messageKey: messageKey,
        primaryActionLabel: primaryActionLabel,
        primaryActionKey: primaryActionKey,
        secondaryActionLabel: secondaryActionLabel,
        secondaryActionKey: secondaryActionKey,
        onDismiss: () => Navigator.of(dialogContext).pop(false),
        onPrimaryAction: () => Navigator.of(dialogContext).pop(true),
      );
    },
  );
}

class _LumieCelebrationOverlay extends StatelessWidget {
  const _LumieCelebrationOverlay({
    required this.celebration,
    required this.dismissLabel,
    required this.overlayKey,
    required this.imageKey,
    required this.messageKey,
    required this.primaryActionLabel,
    required this.primaryActionKey,
    required this.secondaryActionLabel,
    required this.secondaryActionKey,
    required this.onDismiss,
    required this.onPrimaryAction,
  });

  final LumieCelebration celebration;
  final String dismissLabel;
  final Key overlayKey;
  final Key imageKey;
  final Key messageKey;
  final String? primaryActionLabel;
  final Key? primaryActionKey;
  final String? secondaryActionLabel;
  final Key? secondaryActionKey;
  final VoidCallback onDismiss;
  final VoidCallback onPrimaryAction;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Semantics(
        liveRegion: true,
        label: '${celebration.message} $dismissLabel.',
        child: InkWell(
          key: overlayKey,
          onTap: primaryActionLabel == null ? onDismiss : null,
          splashColor: Colors.white.withValues(alpha: 0.08),
          highlightColor: Colors.transparent,
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      celebration.imagePath,
                      key: imageKey,
                      width: 310,
                      height: 310,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      celebration.message,
                      key: messageKey,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                        shadows: [
                          Shadow(
                            color: Colors.black38,
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      dismissLabel,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                    if (primaryActionLabel != null) ...[
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: primaryActionKey,
                          onPressed: onPrimaryAction,
                          icon: const Icon(Icons.extension_rounded),
                          label: Text(primaryActionLabel!),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF7561E8),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 17),
                            textStyle: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (secondaryActionLabel != null) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        key: secondaryActionKey,
                        onPressed: onDismiss,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        child: Text(secondaryActionLabel!),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
