import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';
import 'api_service.dart';
import 'session_summary_screen.dart';

class SoloSessionScreen extends StatefulWidget {
  final String sessionName;
  final int    sessionId;

  const SoloSessionScreen({
    super.key,
    required this.sessionName,
    required this.sessionId,
  });

  @override
  State<SoloSessionScreen> createState() => _SoloSessionScreenState();
}

class _SoloSessionScreenState extends State<SoloSessionScreen> {
  Timer?    _clockTimer;
  Timer?    _pollTimer;
  Duration  _duration  = Duration.zero;
  DateTime? _startTime;

  @override
  void initState() {
    super.initState();
    _setSystemUIOverlay();
    _startTime = DateTime.now();
    _startClock();
    _startPolling();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }

  void _setSystemUIOverlay() {
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: kBackgroundColor,
      systemNavigationBarIconBrightness: Brightness.light,
    ));
  }

  void _startClock() {
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _duration = DateTime.now().difference(_startTime!));
    });
  }

  void _startPolling() {
    // Poll silently in background — only used to keep the server's
    // snapshot_buffer warm; the summary reads from /history instead.
    _pollTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      await ApiService.getLiveResults();
    });
  }

  String _formatDuration(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  void _terminateSession() async {
    _clockTimer?.cancel();
    _pollTimer?.cancel();

    await ApiService.endSession();

    if (!mounted) return;

    // Fetch full session history and average across all snapshots
    final snapshots = await ApiService.getHistory(sessionId: widget.sessionId);
    Map<String, double> averaged = {
      'highly_engaged': 0,
      'engaged':        0,
      'barely_engaged': 0,
      'not_engaged':    0,
    };
    if (snapshots.isNotEmpty) {
      for (final snap in snapshots) {
        averaged['highly_engaged'] = averaged['highly_engaged']! + (snap['highly_engaged'] as num).toDouble();
        averaged['engaged']        = averaged['engaged']!        + (snap['engaged']        as num).toDouble();
        averaged['barely_engaged'] = averaged['barely_engaged']! + (snap['barely_engaged'] as num).toDouble();
        averaged['not_engaged']    = averaged['not_engaged']!    + (snap['not_engaged']    as num).toDouble();
      }
      averaged.updateAll((key, val) => val / snapshots.length);
    }

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => SessionSummaryScreen(
          sessionName: widget.sessionName,
          sessionId:   widget.sessionId,
          duration:    _formatDuration(_duration),
          percentages: averaged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 60),
              Text(
                widget.sessionName.toUpperCase(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                ),
              ),
              const Spacer(),
              const Text(
                'Duration:',
                style: TextStyle(
                  color: kLightGreyColor,
                  fontSize: 48,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _formatDuration(_duration),
                style: const TextStyle(
                  color: kLightGreyColor,
                  fontSize: 80,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 2.0,
                ),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 40.0),
                child: SizedBox(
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
                    onPressed: _terminateSession,
                    child: const Text('TERMINATE SESSION'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}