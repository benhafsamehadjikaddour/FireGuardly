import 'api_service.dart';
// 📂 lib/chart_screen.dart
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:flutter/foundation.dart';
class ChartScreen extends StatefulWidget {
  final String systemCode;
  const ChartScreen({super.key, required this.systemCode});

  @override
  State<ChartScreen> createState() => _ChartScreenState();
}

class _ChartScreenState extends State<ChartScreen> {
  List<dynamic> sensorData = [];
  bool isLoading = true;
  String selectedRange = 'week';
  String currentChart = 'danger';
  int xInterval = 5;
  Map<String, double> yIntervals = {
    'temperature': 10.0,
    'smoke_value': 500.0,
    'gas_value': 500.0,
    'fire': 1.0,
    'danger': 1.0,
  };
  double zoomLevel = 1.0; // مستوى التكبير/التصغير
  double horizontalScale = 20.0; // العرض الأفقي لكل نقطة (لتكبير/تصغير المسافات)
  double scrollPosition = 0.0; // موضع التمرير الأفقي
  ScrollController scrollController = ScrollController();

  final Map<String, Duration> ranges = {
    'week': const Duration(days: 7),
    'month': const Duration(days: 30),
    '3months': const Duration(days: 90),
    '6months': const Duration(days: 180),
    'year': const Duration(days: 365),
    'all': const Duration(days: 36500),
  };

  @override
  void initState() {
    super.initState();
    fetchSensorData();
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  Future<void> fetchSensorData() async {
    final now = DateTime.now().toUtc();
    final to = now.toIso8601String();
    final from = now.subtract(ranges[selectedRange]!).toIso8601String();

    final url = Uri.parse(
        '${ApiService.baseUrl}sensor-history/${Uri.encodeComponent(widget.systemCode)}/?from=$from&to=$to');

    try {
      setState(() => isLoading = true);
      final response = await http.get(url).timeout(const Duration(seconds: 10));
      if (!mounted) return;
      if (response.statusCode == 200) {
        final allData = jsonDecode(utf8.decode(response.bodyBytes));
        setState(() {
          sensorData = (allData as List<dynamic>).where((data) => data['created_at'] != null).toList();
          isLoading = false;
        });
      } else {
        throw Exception("Failed to fetch data: ${response.statusCode}");
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error: $e");
      }
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to load data: $e")),
      );
    }
  }

  Map<DateTime, int> aggregateDailyData(String key, bool Function(Map<String, dynamic>) condition) {
    Map<DateTime, int> dailyCounts = {};
    for (var entry in sensorData) {
      final dateStr = entry['created_at'] as String? ?? '';
      final date = DateTime.tryParse(dateStr);
      if (date == null) continue;

      final day = DateTime(date.year, date.month, date.day);
      if (condition(entry)) {
        dailyCounts[day] = (dailyCounts[day] ?? 0) + 1;
      }
    }
    return dailyCounts;
  }

  List<FlSpot> buildSpots(String key) {
    if (currentChart == 'fire' || currentChart == 'danger') {
      final dailyCounts = currentChart == 'fire'
          ? aggregateDailyData('fire', (e) => e['fire'] == true)
          : aggregateDailyData('danger', isDangerous);

      List<DateTime> sortedDays = dailyCounts.keys.toList()..sort();
      return sortedDays.asMap().entries.map((e) {
        final count = dailyCounts[e.value]!.toDouble();
        return FlSpot(e.key.toDouble(), count);
      }).toList();
    } else {
      return sensorData.asMap().entries.map((e) {
        final value = e.value[key];
        double yValue = (value is num) ? value.toDouble() : 0.0;
        return FlSpot(e.key.toDouble(), yValue);
      }).toList();
    }
  }

  bool isDangerous(Map<String, dynamic> e) {
    final temp = (e['temperature'] as num?)?.toDouble() ?? 0.0;
    final gas = (e['gas_value'] as num?)?.toDouble() ?? 0.0;
    final smoke = (e['smoke_value'] as num?)?.toDouble() ?? 0.0;
    final fire = e['fire'] == true;
    return temp >= 45 || gas > 1200 || fire || (smoke > 1200 && smoke <= 3000);
  }

  Widget buildChart(String title, List<FlSpot> spots, Color color) {
    if (spots.isEmpty) {
      return const Center(child: Text("No data to display"));
    }

    final maxY = spots.map((spot) => spot.y).reduce((a, b) => a > b ? a : b) * 1.1 * zoomLevel;
    final maxX = (spots.length.toDouble() - 1).clamp(1.0, double.infinity);

    // تحديد قيم interval بناءً على عدد النقاط لتجنب الازدحام
    final xTitleInterval = (currentChart == 'fire' || currentChart == 'danger')
        ? (spots.length / 5).clamp(1.0, double.infinity) // عرض عنوان كل 5 نقاط على الأقل
        : xInterval.toDouble();
    final yTitleInterval = (currentChart == 'fire' || currentChart == 'danger')
        ? (maxY / 5).clamp(1.0, double.infinity) // تقليل عدد العناوين على المحور الرأسي
        : yIntervals[currentChart]!;

    return SingleChildScrollView(
      controller: scrollController,
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: spots.length < 50 ? MediaQuery.of(context).size.width : spots.length * horizontalScale,
        height: 300,
        child: LineChart(
          LineChartData(
            minX: 0,
            maxX: maxX,
            minY: 0,
            maxY: maxY == 0 ? 1.0 : maxY,
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: xTitleInterval,
                  getTitlesWidget: (value, meta) {
                    int index = value.toInt();
                    if (currentChart == 'fire' || currentChart == 'danger') {
                      final dailyCounts = currentChart == 'fire'
                          ? aggregateDailyData('fire', (e) => e['fire'] == true)
                          : aggregateDailyData('danger', isDangerous);
                      final sortedDays = dailyCounts.keys.toList()..sort();
                      if (index < 0 || index >= sortedDays.length) return const SizedBox.shrink();
                      final date = sortedDays[index];
                      return SideTitleWidget(
                        axisSide: meta.axisSide, // إضافة axisSide المطلوب
                        child: Text(
                          DateFormat('MM-dd').format(date),
                          style: const TextStyle(fontSize: 12),
                        ),
                      );
                    } else {
                      if (index < 0 || index >= sensorData.length) return const SizedBox.shrink();
                      final dateStr = sensorData[index]['created_at'] as String? ?? '';
                      final date = DateTime.tryParse(dateStr);
                      return SideTitleWidget(
                        axisSide: meta.axisSide, // إضافة axisSide المطلوب
                        child: Text(
                          date != null ? DateFormat('MM-dd').format(date) : '',
                          style: const TextStyle(fontSize: 12),
                        ),
                      );
                    }
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: yTitleInterval,
                  getTitlesWidget: (value, meta) {
                    if (value < 0) return const SizedBox.shrink();
                    return SideTitleWidget(
                      axisSide: meta.axisSide, // إضافة axisSide المطلوب
                      child: Text(
                        (currentChart == 'fire' || currentChart == 'danger')
                            ? value.toInt().toString()
                            : value.toStringAsFixed(0),
                        style: const TextStyle(fontSize: 12),
                      ),
                    );
                  },
                  reservedSize: 40,
                ),
              ),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            borderData: FlBorderData(show: true),
            lineBarsData: [
              LineChartBarData(
                isCurved: true,
                color: color,
                spots: spots,
                dotData: const FlDotData(show: true),
                belowBarData: BarAreaData(show: false),
              ),
            ],
            gridData: FlGridData(
              show: true,
              drawHorizontalLine: true,
              drawVerticalLine: true,
              horizontalInterval: yTitleInterval,
              verticalInterval: xTitleInterval,
            ),
          ),
        ),
      ),
    );
  }

  Widget buildFilterChips() {
    return Wrap(
      spacing: 8,
      children: ranges.keys.map((rangeKey) {
        final label = {
          'week': 'Week',
          'month': 'Month',
          '3months': '3 Months',
          '6months': '6 Months',
          'year': 'Year',
          'all': 'All',
        }[rangeKey]!;

        return ChoiceChip(
          label: Text(label),
          selected: selectedRange == rangeKey,
          onSelected: (selected) {
            if (selected) {
              setState(() {
                selectedRange = rangeKey;
                isLoading = true;
              });
              fetchSensorData();
            }
          },
        );
      }).toList(),
    );
  }

  Widget buildChartSelector() {
    final chartTypes = {
      'danger': 'Danger Events',
      'temperature': 'Temperature (°C)',
      'smoke_value': 'Smoke',
      'gas_value': 'Gas',
      'fire': 'Fire Detected',
    };

    return Wrap(
      spacing: 10,
      children: chartTypes.entries.map((e) {
        return ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: currentChart == e.key ? Colors.black : Colors.grey[300],
            foregroundColor: currentChart == e.key ? Colors.white : Colors.black,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
          onPressed: () {
            setState(() {
              currentChart = e.key;
              scrollPosition = 0.0;
              scrollController.jumpTo(0);
            });
          },
          child: Text(e.value),
        );
      }).toList(),
    );
  }

  void showCustomizationDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Customize Chart"),
        content: StatefulBuilder(
          builder: (context, setDialogState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<int>(
                value: xInterval,
                items: [5, 10, 20, 30, 50].map((v) {
                  return DropdownMenuItem(value: v, child: Text("X: every $v points"));
                }).toList(),
                onChanged: (val) {
                  setDialogState(() => xInterval = val!);
                  setState(() => xInterval = val!);
                },
              ),
              if (currentChart == 'smoke_value' || currentChart == 'gas_value')
                DropdownButton<double>(
                  value: yIntervals[currentChart],
                  items: [100.0, 200.0, 500.0, 1000.0].map((v) {
                    return DropdownMenuItem(value: v, child: Text("Y step: $v"));
                  }).toList(),
              onChanged: (val) {
                setDialogState(() => yIntervals[currentChart] = val!);
                setState(() => yIntervals[currentChart] = val!);
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Close"),
        ),
      ],
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Sensor Data Charts"),
        
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: fetchSensorData,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    buildFilterChips(),
                    const SizedBox(height: 20),
                    buildChartSelector(),
                    const SizedBox(height: 20),
                    if (sensorData.isEmpty)
                      const Center(child: Text("No data available for the THEREselected period"))
                    else ...[
                      if (currentChart == 'fire')
                        buildChart("Number of Fire Detections", buildSpots("fire"), Colors.orange)
                      else if (currentChart == 'danger')
                        buildChart("Number of Dangers", buildSpots("danger"), Colors.purple)
                      else if (currentChart == 'temperature')
                        buildChart("Temperature (°C)", buildSpots("temperature"), Colors.red)
                      else if (currentChart == 'smoke_value')
                        buildChart("Smoke", buildSpots("smoke_value"), Colors.grey)
                      else if (currentChart == 'gas_value')
                        buildChart("Gas", buildSpots("gas_value"), Colors.blue),
                      const SizedBox(height: 20),
                      const Text("Scroll Position", style: TextStyle(fontWeight: FontWeight.bold)),
                      Slider(
                        value: scrollPosition,
                        min: 0,
                        max: (sensorData.length * horizontalScale - MediaQuery.of(context).size.width).clamp(0, double.infinity),
                        onChanged: (value) {
                          setState(() {
                            scrollPosition = value;
                            scrollController.jumpTo(value);
                          });
                        },
                      ),
                      const Text("Zoom Level", style: TextStyle(fontWeight: FontWeight.bold)),
                      Slider(
                        value: zoomLevel,
                        min: 0.5,
                        max: 2.0,
                        divisions: 15,
                        label: zoomLevel.toStringAsFixed(1),
                        onChanged: (value) {
                          setState(() {
                            zoomLevel = value;
                          });
                        },
                      ),
                      const Text("Horizontal Scale", style: TextStyle(fontWeight: FontWeight.bold)),
                      Slider(
                        value: horizontalScale,
                        min: 10.0,
                        max: 50.0,
                        divisions: 40,
                        label: horizontalScale.toStringAsFixed(0),
                        onChanged: (value) {
                          setState(() {
                            horizontalScale = value;
                            scrollPosition = 0.0;
                            scrollController.jumpTo(0);
                          });
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}