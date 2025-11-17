import 'package:flutter/material.dart';
import 'theme.dart';

class OnlineSessionScreen extends StatelessWidget {
  final String sessionName;
  const OnlineSessionScreen({super.key, required this.sessionName});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      body: Center(
        child: Text(
          'ONLINE MODE\nSession: $sessionName',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}