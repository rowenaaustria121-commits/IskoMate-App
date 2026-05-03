import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';
import 'api_service.dart';
import 'session_summary_screen.dart';

const Color _highlyEngagedColor   = Color(0xFFB11212);
const Color _barelyEngagedColor   = Color(0xFF8B3A3A);
const Color _engagedColor         = Color(0xFFEBE0D2);
const Color _notEngagedColor      = Color(0xFFFFFFFF);
const Color _terminateButtonColor = Color(0xFFB11212);
const Color _darkTextColor        = Color(0xFF332C2B);

class ClassroomSessionScreen extends StatefulWidget {
  final String sessionName;
  final int    sessionId;

  const ClassroomSessionScreen({
    super.key,
    required this.sessionName,
    required this.sessionId,
  });

  @override
  State<ClassroomSessionScreen> createState() => _ClassroomSessionScreenState();
}

class _ClassroomSessionScreenState extends State<ClassroomSessionScreen> {
  Timer?    _clockTimer;
  Timer?    _pollTimer;
  Duration  _duration  = Duration.zero;
  DateTime? _startTime;

  String _highlyText  = '0%';
  String _engagedText = '0%';
  String _barelyText  = '0%';
  String _notText     = '0%';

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
    _pollTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      final data = await ApiService.getLiveResults();
      if (!mounted || data == null) return;
      final pct     = data['percentages'] as Map<String, dynamic>? ?? {};
      final highly  = (pct['highly_engaged'] ?? 0).toDouble();
      final engaged = (pct['engaged']         ?? 0).toDouble();
      final barely  = (pct['barely_engaged']  ?? 0).toDouble();
      final not_e   = (pct['not_engaged']     ?? 0).toDouble();
      setState(() {
        _highlyText  = '${highly.toStringAsFixed(0)}%';
        _engagedText = '${engaged.toStringAsFixed(0)}%';
        _barelyText  = '${barely.toStringAsFixed(0)}%';
        _notText     = '${not_e.toStringAsFixed(0)}%';
      });
    });
  }

  String _formatDuration(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  void _handleTerminate() async {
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

  Widget _buildPercentageTile(
      BuildContext context, String percentage, Color color, Color textColor) {
    return Expanded(
      child: Container(
        height: MediaQuery.of(context).size.width / 2 - 30,
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
          border: color == _engagedColor || color == _notEngagedColor
              ? Border.all(color: Colors.white10, width: 1.0)
              : null,
        ),
        child: Center(
          child: Text(
            percentage,
            style: TextStyle(
              color: textColor,
              fontSize: 50,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label, {bool hasBorder = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            border: hasBorder ? Border.all(color: Colors.white, width: 1.0) : null,
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 14)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget buildLegend() {
      return Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: IntrinsicWidth(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLegendItem(_highlyEngagedColor, 'HIGHLY ENGAGED'),
                        const SizedBox(height: 8),
                        _buildLegendItem(_engagedColor, 'ENGAGED', hasBorder: true),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: IntrinsicWidth(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLegendItem(_barelyEngagedColor, 'BARELY ENGAGED'),
                        const SizedBox(height: 8),
                        _buildLegendItem(_notEngagedColor, 'NOT ENGAGED',
                            hasBorder: true),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: kBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 40),
                Text(
                  widget.sessionName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 24),
                Column(
                  children: [
                    Row(
                      children: [
                        _buildPercentageTile(context, _highlyText,
                            _highlyEngagedColor, Colors.white),
                        _buildPercentageTile(context, _barelyText,
                            _barelyEngagedColor, Colors.white),
                      ],
                    ),
                    Row(
                      children: [
                        _buildPercentageTile(
                            context, _engagedText, _engagedColor, _darkTextColor),
                        _buildPercentageTile(
                            context, _notText, _notEngagedColor, _darkTextColor),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Duration: ${_formatDuration(_duration)}',
                  style: const TextStyle(color: Colors.white70, fontSize: 18),
                ),
                const SizedBox(height: 24),
                buildLegend(),
                const SizedBox(height: 32),
                Padding(
                  padding: const EdgeInsets.only(bottom: 20.0),
                  child: SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _terminateButtonColor,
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
                      onPressed: _handleTerminate,
                      child: const Text('TERMINATE SESSION'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}