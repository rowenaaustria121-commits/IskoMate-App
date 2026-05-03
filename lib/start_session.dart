import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'overlay_logo.dart';
import 'theme.dart';
import 'provision_screen.dart';
import 'solo_session_screen.dart';
import 'classroom_session_screen.dart';
import 'select_session_screen.dart';
import 'list_sessions_screen.dart';
import 'api_service.dart';
import 'video.dart';

enum SessionMode { solo, classroom }

class SessionSetupScreen extends StatefulWidget {
  final String? selectedDeviceName;

  const SessionSetupScreen({super.key, this.selectedDeviceName});

  @override
  State<SessionSetupScreen> createState() => _SessionSetupScreenState();
}

class _SessionSetupScreenState extends State<SessionSetupScreen> {
  SessionMode _selectedMode = SessionMode.solo;
  final TextEditingController _sessionNameController = TextEditingController();
  String? _selectedSessionName;
  int?    _selectedSessionId;
  bool    _isLoading    = false;
  bool    _serverOnline = false;
  Timer?  _connectionTimer;

  @override
  void initState() {
    super.initState();
    _setSystemUIOverlay();
    _sessionNameController.addListener(() => setState(() {}));
    _checkConnection();
    _connectionTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _checkConnection(),
    );
  }

  @override
  void dispose() {
    _sessionNameController.dispose();
    _connectionTimer?.cancel();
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

  Future<void> _checkConnection() async {
    final online = await ApiService.checkServerConnection();
    if (!mounted) return;
    setState(() => _serverOnline = online);
  }

  /// Opens the provision screen in re-provisioning mode (has a back button).
  /// If the user successfully re-provisions, the new device is saved and we
  /// stay in the app. If they cancel they just come back here.
  void _openWifiSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ProvisionScreen(isReprovisioning: true),
      ),
    );
  }

  /// Hard-reset: clears saved WiFi and goes back to the initial provision flow.
  Future<void> _disconnectDevice() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset WiFi'),
        content: const Text(
            'This will clear the saved WiFi connection. You will need to re-provision the Pi before using the app again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('selectedDeviceName');
    await prefs.remove('provisioned_ssid');
    await prefs.remove('provisioned_ip');
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const ProvisionScreen()),
      (route) => false,
    );
  }

  void _onSelectSessionPressed() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (context) => const SelectSessionScreen()),
    );
    if (result != null) {
      setState(() {
        _selectedSessionName = result['name'];
        _selectedSessionId   = result['id'];
      });
    }
  }

  Future<void> _onStartPressed() async {
    setState(() => _isLoading = true);

    // Mode is now sent directly in the session start request body.
    // The server no longer has a separate /mode endpoint.
    final modeString = _selectedMode == SessionMode.solo ? 'solo' : 'classroom';

    if (_selectedMode == SessionMode.solo) {
      final sessionName = _sessionNameController.text.trim().isEmpty
          ? 'Session ${DateTime.now().millisecondsSinceEpoch}'
          : _sessionNameController.text.trim();

      // Pass mode directly — server starts the correct AI pipeline immediately.
      final result = await ApiService.startSession(sessionName, modeString);
      setState(() => _isLoading = false);

      if (result == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'Could not connect to server. Is the laptop server running?')),
        );
        return;
      }

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SoloSessionScreen(
            sessionName: sessionName,
            sessionId:   result['session_id'],
          ),
        ),
      );
    } else {
      if (_selectedSessionName == null || _selectedSessionId == null) {
        setState(() => _isLoading = false);
        return;
      }

      // Pass mode directly — server clones students and starts classroom model.
      final result = await ApiService.startSessionFrom(
        _selectedSessionId!,
        _selectedSessionName!,
        modeString,
      );
      setState(() => _isLoading = false);

      if (result == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'Could not connect to server. Is the laptop server running?')),
        );
        return;
      }

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ClassroomSessionScreen(
            sessionName: _selectedSessionName!,
            sessionId:   result['session_id'],
          ),
        ),
      );
    }
  }

  bool get _canStart {
    if (_isLoading) return false;
    if (!_serverOnline) return false;
    if (_selectedMode == SessionMode.solo) {
      return _sessionNameController.text.trim().isNotEmpty;
    } else {
      return _selectedSessionName != null;
    }
  }

  Widget _buildToggle() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() {
              _selectedMode        = SessionMode.solo;
              _selectedSessionName = null;
              _selectedSessionId   = null;
            }),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: _selectedMode == SessionMode.solo
                    ? kAccentColor
                    : Colors.transparent,
                border: Border.all(color: kAccentColor, width: 2),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(8),
                  bottomLeft: Radius.circular(8),
                ),
              ),
              child: Center(
                child: Text(
                  'Solo',
                  style: TextStyle(
                    color: _selectedMode == SessionMode.solo
                        ? Colors.white
                        : kLightGreyColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() {
              _selectedMode        = SessionMode.classroom;
              _selectedSessionName = null;
              _selectedSessionId   = null;
            }),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: _selectedMode == SessionMode.classroom
                    ? kAccentColor
                    : Colors.transparent,
                border: Border.all(color: kAccentColor, width: 2),
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(8),
                  bottomRight: Radius.circular(8),
                ),
              ),
              child: Center(
                child: Text(
                  'Classroom',
                  style: TextStyle(
                    color: _selectedMode == SessionMode.classroom
                        ? Colors.white
                        : kLightGreyColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isClassroom     = _selectedMode == SessionMode.classroom;
    final isSoloNameEmpty = _selectedMode == SessionMode.solo &&
        _sessionNameController.text.trim().isEmpty;

    return Scaffold(
      backgroundColor: kBackgroundColor,
      body: SafeArea(
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 20.0, vertical: 12.0),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 6),
                    const Text(
                      'ISKOMATE',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        height: 1.2,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // ── Server connection status ───────────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 400),
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: _serverOnline
                                ? Colors.greenAccent
                                : Colors.redAccent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 400),
                          style: TextStyle(
                            color: _serverOnline
                                ? Colors.greenAccent
                                : Colors.redAccent,
                            fontSize: 13,
                          ),
                          child: Text(
                            _serverOnline
                                ? 'Server connected'
                                : 'Server unreachable',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ── Session input ──────────────────────────────────────
                    if (isClassroom) ...[
                      SizedBox(
                        height: 55,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                                color: kAccentColor, width: 2),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10.0),
                            ),
                            backgroundColor: Colors.transparent,
                          ),
                          onPressed: _onSelectSessionPressed,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _selectedSessionName ?? 'Select Session',
                                style: const TextStyle(
                                    color: kLightGreyColor, fontSize: 18),
                              ),
                              const Icon(Icons.chevron_right,
                                  color: kAccentColor),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ] else ...[
                      SizedBox(
                        height: 55,
                        child: TextField(
                          controller: _sessionNameController,
                          decoration: InputDecoration(
                            hintText: 'Session name',
                            hintStyle:
                                const TextStyle(color: kLightGreyColor),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10.0),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 15),
                          ),
                          style: const TextStyle(
                              color: Colors.black, fontSize: 18),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // ── START button ───────────────────────────────────────
                    SizedBox(
                      height: 70,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kAccentColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          textStyle: const TextStyle(
                              fontSize: 32, fontWeight: FontWeight.bold),
                        ),
                        onPressed: (isSoloNameEmpty ||
                                (isClassroom &&
                                    _selectedSessionName == null) ||
                                _isLoading ||
                                !_serverOnline)
                            ? null
                            : _onStartPressed,
                        child: _isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white)
                            : const Text('START'),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // ── SET MODE ───────────────────────────────────────────
                    const Text(
                      'SET MODE',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: kLightGreyColor,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 20),

                    SizedBox(height: 44, child: _buildToggle()),
                    const SizedBox(height: 24),

                    // ── Camera Preview ─────────────────────────────────────
                    SizedBox(
                      height: 44,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kAccentColor,
                          foregroundColor: Colors.white,
                          textStyle: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.camera_alt, size: 22),
                        label: const Text('Camera Preview'),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) => const VideoPreviewDialog(),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ── List of Sessions (classroom only) ──────────────────
                    if (isClassroom)
                      SizedBox(
                        height: 44,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kAccentColor,
                            foregroundColor: Colors.white,
                            textStyle: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) =>
                                      const ListSessionsScreen()),
                            );
                          },
                          child: const Text('List of Sessions'),
                        ),
                      ),

                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),

            // ── WiFi Settings button (bottom left) ─────────────────────────
            // Tap  → re-provision screen (has back button to cancel)
            // Hold → hard-reset saved WiFi and go to fresh provision flow
            Align(
              alignment: Alignment.bottomLeft,
              child: SafeArea(
                left: true,
                top: false,
                right: false,
                bottom: true,
                minimum: const EdgeInsets.all(12),
                child: Tooltip(
                  message: 'WiFi Settings  (Hold to reset)',
                  child: GestureDetector(
                    onLongPress: _disconnectDevice,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      splashRadius: 24,
                      icon: Icon(
                        _serverOnline ? Icons.wifi : Icons.wifi_off,
                        color: _serverOnline
                            ? Colors.greenAccent
                            : Colors.white54,
                        size: 28,
                      ),
                      onPressed: _openWifiSettings,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: const OverlayLogoButton(),
    );
  }
}