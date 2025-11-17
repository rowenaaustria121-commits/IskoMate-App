import 'package:flutter/material.dart';
import 'theme.dart';

class ClassroomSessionScreen extends StatelessWidget {
  final String sessionName;
  const ClassroomSessionScreen({super.key, required this.sessionName});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      body: Center(
        child: Text(
          'CLASSROOM MODE\nSession: $sessionName',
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