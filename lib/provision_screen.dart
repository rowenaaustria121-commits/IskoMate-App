// provision_screen.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'theme.dart';
import 'start_session.dart';

const String piHotspotIp = '10.42.0.1:4000';

// SharedPrefs keys
const String kPrefProvisionedSsid = 'provisioned_ssid';
const String kPrefProvisionedIp   = 'provisioned_ip';

/// Call this from splash or wherever you want to decide:
/// if already provisioned → go straight to SessionSetupScreen
/// if not              → show ProvisionScreen
Future<Widget> resolveStartScreen() async {
  final prefs = await SharedPreferences.getInstance();
  final savedIp = prefs.getString(kPrefProvisionedIp);
  if (savedIp != null && savedIp.isNotEmpty) {
    final savedSsid = prefs.getString(kPrefProvisionedSsid) ?? '';
    return SessionSetupScreen(selectedDeviceName: '$savedSsid@$savedIp');
  }
  return const ProvisionScreen();
}

class ProvisionScreen extends StatefulWidget {
  /// When true, we came here from the main screen manually (re-provision).
  /// Shows a back button so the user can cancel and go back.
  final bool isReprovisioning;

  const ProvisionScreen({super.key, this.isReprovisioning = false});

  @override
  _ProvisionScreenState createState() => _ProvisionScreenState();
}

enum ProvisionState {
  instructions,
  scanning,
  showNetworks,
  connecting,
  success,
  error,
}

class _ProvisionScreenState extends State<ProvisionScreen> {
  ProvisionState _currentState = ProvisionState.instructions;
  List<dynamic> _networks      = [];
  String _errorMessage         = '';
  String _selectedSsid         = '';
  String _finalIp              = '';
  final TextEditingController _passwordController = TextEditingController();

  // ── API CALLS ──────────────────────────────────────────────────────────────

  Future<void> _scanForNetworks() async {
    setState(() => _currentState = ProvisionState.scanning);
    try {
      final response = await http
          .get(Uri.parse('http://$piHotspotIp/scan'))
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'success') {
          setState(() {
            _networks     = data['networks'];
            _currentState = ProvisionState.showNetworks;
          });
        } else {
          _setError(data['message']);
        }
      } else {
        _setError('Failed to contact device. Status: ${response.statusCode}');
      }
    } catch (e) {
      _setError(
        'Error scanning. Are you connected to the "IskoMate" WiFi?\n\n$e',
      );
    }
  }

  Future<void> _connectToNetwork() async {
    final password = _passwordController.text;
    if (password.isEmpty) return;

    Navigator.of(context).pop(); // close password dialog
    setState(() => _currentState = ProvisionState.connecting);

    try {
      final response = await http
          .post(
            Uri.parse('http://$piHotspotIp/connect'),
            headers: {'Content-Type': 'application/json'},
            body: json.encode({'ssid': _selectedSsid, 'password': password}),
          )
          .timeout(const Duration(seconds: 45));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'success') {
          _finalIp = data['new_ip'] ?? '';
          await _saveProvisionedDevice(_selectedSsid, _finalIp);
          await Future.delayed(const Duration(seconds: 3));
          if (!mounted) return;
          _navigateToSession();
          return;
        } else {
          _setError(data['message'] ?? 'Connection failed. Check password.');
          return;
        }
      } else {
        _setError('Device responded with status ${response.statusCode}.');
        return;
      }
    } catch (e) {
      // Timeout likely means the Pi disconnected its hotspot after joining —
      // treat as assumed success.
      await _saveProvisionedDevice(_selectedSsid, _finalIp);
      await Future.delayed(const Duration(seconds: 3));
      if (!mounted) return;
      _navigateToSession();
    }
  }

  Future<void> _saveProvisionedDevice(String ssid, String ip) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kPrefProvisionedSsid, ssid);
    await prefs.setString(kPrefProvisionedIp, ip);
    // Keep legacy key for compatibility with start_session.dart
    await prefs.setString('selectedDeviceName', '$ssid@$ip');
  }

  void _navigateToSession() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => SessionSetupScreen(
          selectedDeviceName: '$_selectedSsid@$_finalIp',
        ),
      ),
    );
  }

  void _setError(String message) {
    setState(() {
      _errorMessage = message;
      _currentState = ProvisionState.error;
    });
  }

  // ── DIALOGS ────────────────────────────────────────────────────────────────

  void _showPasswordDialog(String ssid) {
    _selectedSsid = ssid;
    _passwordController.clear();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF333333),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        title: Text(
          'Enter Password for\n$ssid',
          style: const TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: _passwordController,
          obscureText: true,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'Password',
            labelStyle: TextStyle(color: Colors.white70),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.white54),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: kAccentColor),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          TextButton(
            onPressed: _connectToNetwork,
            child: const Text(
              'Connect',
              style: TextStyle(color: kAccentColor, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // ── BUILD ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: widget.isReprovisioning
          ? AppBar(
              backgroundColor: kBackgroundColor,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: const Text(
                'WIFI SETUP',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              centerTitle: true,
            )
          : null,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: _buildCurrentStateWidget(),
        ),
      ),
    );
  }

  Widget _buildCurrentStateWidget() {
    switch (_currentState) {
      case ProvisionState.instructions:
        return _buildInstructionsWidget();
      case ProvisionState.scanning:
        return _buildLoadingWidget('Scanning for networks...');
      case ProvisionState.showNetworks:
        return _buildNetworksList();
      case ProvisionState.connecting:
        return _buildLoadingWidget('Connecting to $_selectedSsid...\n\nThis may take a moment.');
      case ProvisionState.success:
        return _buildSuccessWidget();
      case ProvisionState.error:
        return _buildErrorWidget();
    }
  }

  Widget _buildLoadingWidget(String message) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(kAccentColor),
        ),
        const SizedBox(height: 20),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildInstructionsWidget() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Icon
        const Icon(Icons.wifi_tethering, color: kAccentColor, size: 64),
        const SizedBox(height: 24),

        const Text(
          'IskoMate WiFi Setup',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Connect your Raspberry Pi to your local network so it can communicate with this app.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white60, fontSize: 14, height: 1.5),
        ),
        const SizedBox(height: 32),

        // Step card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.white12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Text(
            '1. Go to your phone\'s WiFi Settings.\n'
            '2. Find and connect to the hidden network:\n'
            '      SSID: IskoMate\n'
            '      Password: qwerty123\n'
            '3. Return here and tap "Scan for Networks".',
            style: TextStyle(color: Colors.white70, fontSize: 15, height: 1.7),
          ),
        ),
        const SizedBox(height: 28),

        _primaryButton(label: 'Scan for Networks', onPressed: _scanForNetworks),

        // Skip/cancel only when re-provisioning
        if (widget.isReprovisioning) ...[
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.white54, fontSize: 16),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildNetworksList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Select Your Network',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Tap your home or school WiFi to connect the Pi.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white54, fontSize: 13),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: ListView.separated(
              itemCount: _networks.length,
              separatorBuilder: (_, __) =>
                  const Divider(color: Colors.white12, height: 1),
              itemBuilder: (context, index) {
                final network = _networks[index];
                final int signal = network['signal'] ?? 0;
                final IconData wifiIcon = signal > 66
                    ? Icons.wifi
                    : signal > 33
                        ? Icons.wifi_2_bar
                        : Icons.wifi_1_bar;
                return ListTile(
                  title: Text(
                    network['ssid'],
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                  leading: Icon(wifiIcon, color: kAccentColor),
                  trailing: Text(
                    '$signal%',
                    style: const TextStyle(color: Colors.white54),
                  ),
                  onTap: () => _showPasswordDialog(network['ssid']),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: _scanForNetworks,
          child: const Text(
            'Scan again',
            style: TextStyle(color: Colors.white54),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessWidget() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.check_circle_outline, color: Colors.greenAccent, size: 64),
        const SizedBox(height: 20),
        const Text(
          'Connected!',
          textAlign: TextAlign.center,
          style: TextStyle(
              color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          _finalIp.isNotEmpty ? 'Device IP: $_finalIp' : 'Waiting for IP...',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white60, fontSize: 15),
        ),
        const SizedBox(height: 32),
        _primaryButton(
          label: 'Continue',
          onPressed: _navigateToSession,
        ),
      ],
    );
  }

  Widget _buildErrorWidget() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.error_outline, color: kAccentColor, size: 60),
        const SizedBox(height: 20),
        const Text(
          'Something went wrong',
          textAlign: TextAlign.center,
          style: TextStyle(
              color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Text(
          _errorMessage,
          textAlign: TextAlign.center,
          style: const TextStyle(
              color: Colors.white70, fontSize: 15, height: 1.5),
        ),
        const SizedBox(height: 32),
        _primaryButton(
          label: 'Try Again',
          onPressed: () =>
              setState(() => _currentState = ProvisionState.instructions),
        ),
      ],
    );
  }

  Widget _primaryButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return TextButton(
      style: TextButton.styleFrom(
        backgroundColor: kAccentColor,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      onPressed: onPressed,
      child: Text(
        label,
        style: const TextStyle(
            color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }
}