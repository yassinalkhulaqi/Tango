import 'package:flutter/material.dart';

/// Last-resort widget shown in release builds when a widget throws during
/// build. The default [ErrorWidget] is a bare grey box; this keeps the screen
/// readable and on-brand.
///
/// It deliberately avoids theme, localization and provider lookups: the tree
/// that failed may be exactly the one that would provide them. Plain constants
/// are the only dependencies it can trust.
class AppErrorWidget extends StatelessWidget {
  const AppErrorWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        color: const Color(0xFF070A0F),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(24),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFF87171),
              size: 32,
            ),
            SizedBox(height: 12),
            Text(
              'Something went wrong',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFFF8FAFC),
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'This part of the screen could not be displayed.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF7C8BA1), fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
