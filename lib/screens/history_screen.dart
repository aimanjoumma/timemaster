import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/db.dart';
import '../models/activity.dart';
import '../models/progress.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  _HistoryScreenState createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Activity> activities = [];
  int selectedActivityId = -1;
  List<ActivityProgress> progress = [];
  final _chartKey = GlobalKey<_LineChartWidgetState>();

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  Future<void> _loadActivities() async {
    final list = await AppDb.instance.allActivities();
    setState(() => activities = list);
  }

  Future<void> _loadProgress(int activityId) async {
    // Reset state first
    setState(() {
      selectedActivityId = activityId;
      progress = [];
    });
    
    // Then load new data
    final list = await AppDb.instance.progressForActivity(activityId);
    setState(() { 
      progress = list;
    });

    // Force parameter recalculation in chart
    if (_chartKey.currentState != null) {
      _chartKey.currentState!.resetAndProcess();
    }
  }

  @override
  Widget _buildStats() {
    // Calculate average overtime/undertime
    double avgDiff = 0;
    for (final p in progress) {
      avgDiff += p.extraMinutes;
    }
    avgDiff /= progress.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Column(
              children: [
                Text(progress.length.toString(), 
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)
                ),
                const Text('Total Sessions'),
              ],
            ),
            Column(
              children: [
                Text(
                  '${avgDiff >= 0 ? '+' : ''}${avgDiff.toStringAsFixed(1)}',
                  style: TextStyle(
                    fontSize: 24, 
                    fontWeight: FontWeight.bold,
                    color: avgDiff >= 0 ? Colors.red : Colors.green,
                  )
                ),
                const Text('Avg Minutes Off'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('History & Reports')),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            DropdownButton<int>(
              value: selectedActivityId>=0 ? selectedActivityId : null,
              hint: const Text('Select activity'),
              items: activities.map((a) {
                final days = a.weekdays.map((d) => ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'][d]).join(', ');
                return DropdownMenuItem(
                  value: a.id!,
                  child: Text('${a.name} ($days)${a.isCompleted ? ' (Completed)' : ''}')
                );
              }).toList(),
              onChanged: (v) async { 
                if (v != null) {
                  await _loadProgress(v);
                }
              },
            ),
            const SizedBox(height: 12),
            if (selectedActivityId >= 0 && progress.isNotEmpty) _buildStats(),
            const SizedBox(height: 12),
            Expanded(
              child: progress.isEmpty 
                ? const Center(child: Text('No progress for selected activity')) 
                : LineChartWidget(key: _chartKey, progress: progress),
            )
          ],
        ),
      ),
    );
  }
}

class LineChartWidget extends StatefulWidget {
  final List<ActivityProgress> progress;
  const LineChartWidget({super.key, required this.progress});

  @override
  State<LineChartWidget> createState() => _LineChartWidgetState();
}

class _LineChartWidgetState extends State<LineChartWidget> {
  String? selectedParameter;
  Map<String, List<Map<String, dynamic>>> parameterHistory = {};

  @override
  void initState() {
    super.initState();
    _processProgress();
  }

  @override
  void didUpdateWidget(LineChartWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.progress != oldWidget.progress) {
      _processProgress();
    }
  }

  void resetAndProcess() {
    setState(() {
      _processProgress();
    });
  }

  void _processProgress() {
    parameterHistory.clear(); // Clear existing data
    selectedParameter = null;  // Reset selected parameter

    // Get all unique parameter names
    final allParams = <String>{};
    for (var p in widget.progress) {
      final values = json.decode(p.paramValuesJson) as Map<String, dynamic>;
      allParams.addAll(values.keys);
    }

    // Create history for each parameter
    for (var param in allParams) {
      parameterHistory[param] = [];
      
      // Group progress entries by date to handle multiple entries on same day
      final byDate = <DateTime, num>{};
      
      for (var p in widget.progress) {
        final values = json.decode(p.paramValuesJson) as Map<String, dynamic>;
        if (values.containsKey(param)) {
          final value = num.tryParse(values[param]?.toString() ?? '0') ?? 0;
          byDate[p.date] = value; // Keep the latest value for each date
        }
      }

      // Convert to list and sort by date
      parameterHistory[param] = byDate.entries.map((e) => {
        'date': e.key,
        'value': e.value,
      }).toList()
        ..sort((a, b) => (a['date'] as DateTime).compareTo(b['date'] as DateTime));
    }

    // Select first parameter if none selected
    if (selectedParameter == null && allParams.isNotEmpty) {
      setState(() {
        selectedParameter = allParams.first;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (parameterHistory.isEmpty) {
      return const Center(child: Text('No parameter data available'));
    }

    return Column(
      children: [
        DropdownButton<String>(
          value: selectedParameter,
          items: parameterHistory.keys.map((param) => 
            DropdownMenuItem(value: param, child: Text(param))
          ).toList(),
          onChanged: (value) => setState(() => selectedParameter = value),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: selectedParameter == null ? const SizedBox() : Padding(
            padding: const EdgeInsets.fromLTRB(40, 24, 20, 12),
            child: LineChart(
              LineChartData(
                gridData: const FlGridData(
                  show: true,
                  drawVerticalLine: true,
                  drawHorizontalLine: true,
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    axisNameSize: 24,
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value.toStringAsFixed(0),
                          style: const TextStyle(fontSize: 12),
                        );
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        if (value < 0 || value >= parameterHistory[selectedParameter]!.length) {
                          return const Text('');
                        }
                        final date = parameterHistory[selectedParameter]![value.toInt()]['date'] as DateTime;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Text(
                            '${date.month}/${date.day}',
                            style: const TextStyle(fontSize: 10),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        if (value < 0 || value >= parameterHistory[selectedParameter]!.length) {
                          return const Text('');
                        }
                        final date = parameterHistory[selectedParameter]![value.toInt()]['date'] as DateTime;
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            '${date.month}/${date.day}',
                            style: const TextStyle(fontSize: 10),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border.all(color: Colors.grey.shade300),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: parameterHistory[selectedParameter]!.asMap().entries.map((e) => 
                      FlSpot(e.key.toDouble(), (e.value['value'] as num).toDouble())
                    ).toList(),
                    isCurved: false, // Make lines straight between points
                    barWidth: 2.5,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) => 
                        FlDotCirclePainter(
                          radius: 5,
                          color: Theme.of(context).primaryColor,
                          strokeWidth: 2,
                          strokeColor: Colors.white,
                        ),
                    ),
                    color: Theme.of(context).primaryColor,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
