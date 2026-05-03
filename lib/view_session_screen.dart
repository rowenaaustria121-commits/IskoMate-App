import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fl_chart/fl_chart.dart';

import 'theme.dart';
import 'api_service.dart';

const Color _highlyEngagedColor = Color(0xFFB11212);
const Color _barelyEngagedColor = Color(0xFF8B3A3A);
const Color _engagedColor       = Color(0xFFEBE0D2);
const Color _notEngagedColor    = Color(0xFFFFFFFF);

class ViewSessionScreen extends StatefulWidget {
  final int sessionId;
  final String sessionName;
  final String sessionDate;

  const ViewSessionScreen({
    super.key,
    required this.sessionId,
    required this.sessionName,
    required this.sessionDate,
  });

  @override
  State<ViewSessionScreen> createState() => _ViewSessionScreenState();
}

class _ViewSessionScreenState extends State<ViewSessionScreen> {
  List<dynamic> _snapshots = [];
  bool _isLoading = true;

  // Default: Only 'Engaged' is true
  bool _showHighly = false;
  bool _showEngaged = true;
  bool _showBarely = false;
  bool _showNot = false;

  // Default: 5x zoom on entry
  double _zoomLevel = 5.0;
  // Default: Pan to the end of the chart (1.0)
  double _panOffset = 1.0;

  @override
  void initState() {
    super.initState();
    _setSystemUIOverlay();
    _loadHistory();
  }

  void _setSystemUIOverlay() {
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: kBackgroundColor,
      systemNavigationBarIconBrightness: Brightness.light,
    ));
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    final snapshots = await ApiService.getHistory(sessionId: widget.sessionId);
    if (!mounted) return;
    setState(() {
      _snapshots = snapshots;
      _isLoading = false;
    });
  }

  String _formatTime(String timestamp) {
    try {
      final dt = DateTime.parse(timestamp);
      final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final minute = dt.minute.toString().padLeft(2, '0');
      final period = dt.hour >= 12 ? 'PM' : 'AM';
      return '$hour:$minute $period';
    } catch (_) {
      return '';
    }
  }

  double _toMinutes(String timestamp) {
    try {
      final dt = DateTime.parse(timestamp);
      return dt.hour * 60.0 + dt.minute + dt.second / 60.0;
    } catch (_) {
      return 0;
    }
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF333333),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              title: const Text(
                'Show Engagement Levels',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildFilterTile(
                    label: 'Highly Engaged',
                    color: _highlyEngagedColor,
                    value: _showHighly,
                    onChanged: (v) {
                      setDialogState(() => _showHighly = v!);
                      setState(() => _showHighly = v!);
                    },
                  ),
                  _buildFilterTile(
                    label: 'Engaged',
                    color: _engagedColor,
                    value: _showEngaged,
                    hasBorder: true,
                    onChanged: (v) {
                      setDialogState(() => _showEngaged = v!);
                      setState(() => _showEngaged = v!);
                    },
                  ),
                  _buildFilterTile(
                    label: 'Barely Engaged',
                    color: _barelyEngagedColor,
                    value: _showBarely,
                    onChanged: (v) {
                      setDialogState(() => _showBarely = v!);
                      setState(() => _showBarely = v!);
                    },
                  ),
                  _buildFilterTile(
                    label: 'Not Engaged',
                    color: _notEngagedColor,
                    value: _showNot,
                    hasBorder: true,
                    onChanged: (v) {
                      setDialogState(() => _showNot = v!);
                      setState(() => _showNot = v!);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    setDialogState(() {
                      _showHighly = _showEngaged = _showBarely = _showNot = true;
                    });
                    setState(() {
                      _showHighly = _showEngaged = _showBarely = _showNot = true;
                    });
                  },
                  child: const Text('Show All', style: TextStyle(color: kAccentColor)),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildFilterTile({
    required String label,
    required Color color,
    required bool value,
    bool hasBorder = false,
    required ValueChanged<bool?> onChanged,
  }) {
    return CheckboxListTile(
      value: value,
      onChanged: onChanged,
      activeColor: kAccentColor,
      checkColor: Colors.white,
      title: Row(
        children: [
          Container(
            width: 16, height: 16,
            decoration: BoxDecoration(
              color: color,
              border: hasBorder ? Border.all(color: Colors.white, width: 1) : null,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label, {bool hasBorder = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16, height: 16,
          decoration: BoxDecoration(
            color: color,
            border: hasBorder ? Border.all(color: Colors.white, width: 1.0) : null,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
      ],
    );
  }

  Widget _buildLegend() {
    return Column(
      children: [
        Row(children: [
          Expanded(child: _buildLegendItem(_highlyEngagedColor, 'HIGHLY ENGAGED')),
          Expanded(child: _buildLegendItem(_barelyEngagedColor, 'BARELY ENGAGED')),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _buildLegendItem(_engagedColor, 'ENGAGED', hasBorder: true)),
          Expanded(child: _buildLegendItem(_notEngagedColor, 'NOT ENGAGED', hasBorder: true)),
        ]),
      ],
    );
  }

  Widget _buildZoomControls() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.remove_circle_outline, color: Colors.white70),
          onPressed: _zoomLevel > 1.0 ? () => setState(() => _zoomLevel = (_zoomLevel - 0.5).clamp(1.0, 5.0)) : null,
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12)),
          child: Text('${_zoomLevel.toStringAsFixed(1)}x', style: const TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w500)),
        ),
        IconButton(
          icon: const Icon(Icons.add_circle_outline, color: Colors.white70),
          onPressed: _zoomLevel < 5.0 ? () => setState(() => _zoomLevel = (_zoomLevel + 0.5).clamp(1.0, 5.0)) : null,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    List<FlSpot> highlySpots = [];
    List<FlSpot> engagedSpots = [];
    List<FlSpot> barelySpots = [];
    List<FlSpot> notSpots = [];
    List<double> xValues = [];
    List<String> xLabels = [];

    for (int i = 0; i < _snapshots.length; i++) {
      final snap = _snapshots[i] as Map<String, dynamic>;
      final timestamp = snap['timestamp'] as String? ?? '';
      final double x = _toMinutes(timestamp);
      xValues.add(x);
      xLabels.add(_formatTime(timestamp));
      highlySpots.add(FlSpot(x, (snap['highly_engaged'] as num?)?.toDouble() ?? 0));
      engagedSpots.add(FlSpot(x, (snap['engaged'] as num?)?.toDouble() ?? 0));
      barelySpots.add(FlSpot(x, (snap['barely_engaged'] as num?)?.toDouble() ?? 0));
      notSpots.add(FlSpot(x, (snap['not_engaged'] as num?)?.toDouble() ?? 0));
    }

    if (highlySpots.isEmpty) {
      highlySpots = engagedSpots = barelySpots = notSpots = [const FlSpot(0, 0)];
    }

    final double minX = xValues.isNotEmpty ? xValues.first : 0;
    final double maxX = xValues.isNotEmpty ? xValues.last : 1;
    final double xRange = (maxX - minX) > 0 ? maxX - minX : 1;
    final double visibleRange = xRange / _zoomLevel;
    final double panAdjust = _panOffset * (xRange - visibleRange);
    final double visibleMinX = minX + panAdjust;
    final double visibleMaxX = visibleMinX + visibleRange;

    final List<LineChartBarData> lines = [];
    if (_showHighly) lines.add(LineChartBarData(spots: highlySpots, isCurved: true, color: _highlyEngagedColor, barWidth: 2, dotData: const FlDotData(show: false)));
    if (_showEngaged) lines.add(LineChartBarData(spots: engagedSpots, isCurved: true, color: _engagedColor, barWidth: 2, dotData: const FlDotData(show: false)));
    if (_showBarely) lines.add(LineChartBarData(spots: barelySpots, isCurved: true, color: _barelyEngagedColor, barWidth: 2, dotData: const FlDotData(show: false)));
    if (_showNot) lines.add(LineChartBarData(spots: notSpots, isCurved: true, color: _notEngagedColor, barWidth: 2, dotData: const FlDotData(show: false)));

    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white, size: 28),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: _loadHistory),
          IconButton(icon: const Icon(Icons.filter_list, color: Colors.white), onPressed: _showFilterDialog),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    Text(widget.sessionName.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 1.0)),
                    const SizedBox(height: 4),
                    Text(widget.sessionDate, style: const TextStyle(color: kLightGreyColor, fontSize: 16, fontWeight: FontWeight.w400)),
                    const SizedBox(height: 30),
                    if (_snapshots.isEmpty)
                      const Center(child: Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Text('No data recorded for this session yet.', style: TextStyle(color: Colors.white70, fontSize: 14))))
                    else
                      Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('${_snapshots.length} data points', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                              Text('${[_showHighly, _showEngaged, _showBarely, _showNot].where((v) => v).length}/4 levels', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (xLabels.isNotEmpty) 
                             Text('${xLabels.first}  →  ${xLabels.last}', style: const TextStyle(color: kLightGreyColor, fontSize: 14, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 16),
                          _buildZoomControls(),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 280,
                            child: GestureDetector(
                              onHorizontalDragUpdate: (details) {
                                if (_zoomLevel <= 1.0) return;
                                setState(() {
                                  _panOffset = (_panOffset - details.delta.dx / 200).clamp(0.0, 1.0 - 1.0 / _zoomLevel);
                                });
                              },
                              child: LineChart(
                                LineChartData(
                                  clipData: const FlClipData.all(),
                                  gridData: FlGridData(
                                    show: true,
                                    horizontalInterval: 25,
                                    getDrawingHorizontalLine: (v) => const FlLine(color: Colors.white10, strokeWidth: 1),
                                    getDrawingVerticalLine: (v) => const FlLine(color: Colors.white10, strokeWidth: 1),
                                  ),
                                  titlesData: FlTitlesData(
                                    leftTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true, interval: 25, reservedSize: 40,
                                        getTitlesWidget: (v, meta) => v > 100 ? const SizedBox() : Text('${v.toInt()}%', style: const TextStyle(color: Colors.white70, fontSize: 10)),
                                      ),
                                    ),
                                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        reservedSize: 32,
                                        interval: (visibleRange / 4).clamp(0.1, double.infinity),
                                        getTitlesWidget: (value, meta) {
                                          if (value < visibleMinX || value > visibleMaxX || xValues.isEmpty) return const SizedBox();
                                          int closest = 0;
                                          double minDiff = double.maxFinite;
                                          for (int i = 0; i < xValues.length; i++) {
                                            final diff = (xValues[i] - value).abs();
                                            if (diff < minDiff) { minDiff = diff; closest = i; }
                                          }
                                          return SideTitleWidget(
                                            axisSide: meta.axisSide,
                                            space: 8,
                                            child: Text(xLabels[closest], style: const TextStyle(color: Colors.white70, fontSize: 10)),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                  minX: visibleMinX, maxX: visibleMaxX, minY: 0, maxY: 100,
                                  lineBarsData: lines,
                                  borderData: FlBorderData(show: true, border: const Border(bottom: BorderSide(color: Colors.white24), left: BorderSide(color: Colors.white24))),
                                  lineTouchData: LineTouchData(
                                    touchTooltipData: LineTouchTooltipData(
                                      getTooltipItems: (touchedSpots) {
                                        return touchedSpots.map((spot) {
                                          String timeLabel = '';
                                          double minDiff = double.maxFinite;
                                          for (int i = 0; i < xValues.length; i++) {
                                            final diff = (xValues[i] - spot.x).abs();
                                            if (diff < minDiff) { minDiff = diff; timeLabel = xLabels[i]; }
                                          }
                                          return LineTooltipItem('$timeLabel\n${spot.y.toStringAsFixed(1)}%', const TextStyle(color: Colors.white, fontSize: 11));
                                        }).toList();
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 20),
                    _buildLegend(),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
    );
  }
}