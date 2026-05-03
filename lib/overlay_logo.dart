import 'package:flutter/material.dart';
import 'about_us.dart';

class OverlayLogoButton extends StatelessWidget {
  const OverlayLogoButton({super.key});

  @override
  Widget build(BuildContext context) {
    // if we're already inside the AboutUsScreen, disable navigation
    final bool isOnAbout = context.findAncestorWidgetOfExactType<AboutUsScreen>() != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0, right: 16.0),
      child: IconButton(
        iconSize: 28,
        padding: EdgeInsets.zero,
        splashRadius: 24,
        icon: const Icon(Icons.info_outline, color: Colors.white),
        onPressed: isOnAbout
            ? null
            : () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AboutUsScreen()),
                );
              },
      ),
    );
  }
}