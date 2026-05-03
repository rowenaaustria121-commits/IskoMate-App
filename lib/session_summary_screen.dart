import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme.dart';
import 'start_session.dart';

class SessionSummaryScreen extends StatelessWidget {
  final String sessionName;
  final int sessionId;
  final String duration;
  final Map<String, double> percentages;

  const SessionSummaryScreen({
    super.key,
    required this.sessionName,
    required this.sessionId,
    required this.duration,
    required this.percentages,
  });

  Color _colorForLabel(String label) {
    switch (label) {
      case 'highly_engaged':
        return const Color(0xFFB11212);
      case 'engaged':
        return const Color(0xFFEBE0D2);
      case 'barely_engaged':
        return const Color(0xFF8B3A3A);
      case 'not_engaged':
        return Colors.white;
      default:
        return Colors.grey;
    }
  }

  Color _textColorForLabel(String label) {
    switch (label) {
      case 'engaged':
      case 'not_engaged':
        return const Color(0xFF332C2B);
      default:
        return Colors.white;
    }
  }

  String _displayLabel(String label) {
    switch (label) {
      case 'highly_engaged':
        return 'Highly Engaged';
      case 'engaged':
        return 'Engaged';
      case 'barely_engaged':
        return 'Barely Engaged';
      case 'not_engaged':
        return 'Not Engaged';
      default:
        return label;
    }
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: kBackgroundColor,
      systemNavigationBarIconBrightness: Brightness.light,
    ));

    final labels = ['highly_engaged', 'engaged', 'barely_engaged', 'not_engaged'];

    // Find dominant engagement level
    String dominant = labels.reduce((a, b) =>
        (percentages[a] ?? 0) >= (percentages[b] ?? 0) ? a : b);

    return Scaffold(
      backgroundColor: kBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),

              // ── Header ─────────────────────────────────────────────────
              const Text(
                'SESSION ENDED',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: kAccentColor,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                sessionName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Duration: $duration',
                style: const TextStyle(
                  color: kLightGreyColor,
                  fontSize: 16,
                ),
              ),

              const SizedBox(height: 32),

              // ── Dominant engagement badge ──────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                decoration: BoxDecoration(
                  color: _colorForLabel(dominant),
                  borderRadius: BorderRadius.circular(10),
                  border: dominant == 'engaged' || dominant == 'not_engaged'
                      ? Border.all(color: Colors.white24, width: 1)
                      : null,
                ),
                child: Column(
                  children: [
                    Text(
                      'Overall',
                      style: TextStyle(
                        color: _textColorForLabel(dominant).withOpacity(0.7),
                        fontSize: 13,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _displayLabel(dominant),
                      style: TextStyle(
                        color: _textColorForLabel(dominant),
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      '${(percentages[dominant] ?? 0).toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: _textColorForLabel(dominant),
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ── All four percentages ───────────────────────────────────
              ...labels.where((l) => l != dominant).map((label) {
                final pct = percentages[label] ?? 0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        vertical: 14, horizontal: 20),
                    decoration: BoxDecoration(
                      color: _colorForLabel(label),
                      borderRadius: BorderRadius.circular(8),
                      border: label == 'engaged' || label == 'not_engaged'
                          ? Border.all(color: Colors.white24, width: 1)
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _displayLabel(label),
                          style: TextStyle(
                            color: _textColorForLabel(label),
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${pct.toStringAsFixed(1)}%',
                          style: TextStyle(
                            color: _textColorForLabel(label),
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),

              const Spacer(),

              // ── Done button ────────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kAccentColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      letterSpacing: 1.0,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const SessionSetupScreen()),
                      (route) => false,
                    );
                  },
                  child: const Text('DONE'),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}