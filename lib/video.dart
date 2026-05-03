import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'theme.dart';
import 'api_service.dart';

class VideoPreviewDialog extends StatefulWidget {
  const VideoPreviewDialog({super.key});

  @override
  State<VideoPreviewDialog> createState() => _VideoPreviewDialogState();
}

class _VideoPreviewDialogState extends State<VideoPreviewDialog> {
  Uint8List? _currentFrame;
  StreamSubscription? _subscription;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _startStream();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _startStream() async {
    setState(() => _hasError = false);
    try {
      final client = http.Client();
      final request = http.Request('GET', Uri.parse(ApiService.getCameraPreviewUrl()));
      final response = await client.send(request);

      final List<int> buffer = [];

      _subscription = response.stream.listen(
        (chunk) {
          buffer.addAll(chunk);

          // Look for JPEG start (FFD8) and end (FFD9) markers
          int start = -1;
          for (int i = 0; i < buffer.length - 1; i++) {
            if (buffer[i] == 0xFF && buffer[i + 1] == 0xD8) {
              start = i;
              break;
            }
          }

          if (start != -1) {
            for (int i = start + 2; i < buffer.length - 1; i++) {
              if (buffer[i] == 0xFF && buffer[i + 1] == 0xD9) {
                // Found complete JPEG frame
                final frameBytes = Uint8List.fromList(buffer.sublist(start, i + 2));
                buffer.removeRange(0, i + 2);

                if (mounted) {
                  setState(() => _currentFrame = frameBytes);
                }
                break;
              }
            }
          }

          // Keep buffer from growing too large
          if (buffer.length > 500000) {
            buffer.clear();
          }
        },
        onError: (e) {
          if (mounted) setState(() => _hasError = true);
        },
        onDone: () {
          if (mounted) setState(() => _hasError = true);
        },
      );
    } catch (e) {
      if (mounted) setState(() => _hasError = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: kBackgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: const BoxDecoration(
              color: kBackgroundColor,
              borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Camera Preview',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),

          // Video frame
          Container(
            margin: const EdgeInsets.all(12),
            height: 260,
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: kAccentColor, width: 2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: _hasError
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.videocam_off,
                              color: Colors.red, size: 40),
                          const SizedBox(height: 10),
                          const Text(
                            'Camera not available.\nMake sure the laptop server is running.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: Colors.white70, fontSize: 14),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                                backgroundColor: kAccentColor),
                            onPressed: _startStream,
                            child: const Text('Retry',
                                style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    )
                  : _currentFrame == null
                      ? const Center(child: CircularProgressIndicator())
                      : Image.memory(
                          _currentFrame!,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          gaplessPlayback: true, // prevents flicker between frames
                        ),
            ),
          ),

          const SizedBox(height: 8),
        ],
      ),
    );
  }
}