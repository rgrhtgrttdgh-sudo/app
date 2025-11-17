import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:easy_localization/easy_localization.dart';

class ChartsScreen extends StatefulWidget {
  const ChartsScreen({super.key});

  @override
  State<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends State<ChartsScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  List<SensorDataPoint> _dataPoints = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchChartData();
  }

  Future<void> _fetchChartData() async {
    try {
      final data = await _supabase
          .from('sensor_data')
          .select('created_at, temperature, humidity')
          .order('created_at', ascending: true);

      if (mounted) {
        setState(() {
          _dataPoints = data
              .map((e) => SensorDataPoint(
                    timestamp: DateTime.parse(e['created_at']),
                    temperature: (e['temperature'] as num).toDouble(),
                    humidity: (e['humidity'] as num).toDouble(),
                  ))
              .toList();
          _isLoading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Error fetching chart data: $error';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('charts'.tr()),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchChartData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : _dataPoints.isEmpty
                  ? Center(child: Text('no_initial_data'.tr()))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildChartCard(
                            context,
                            title: 'temperature'.tr(),
                            color: Colors.orange,
                            spots: _dataPoints
                                .asMap()
                                .entries
                                .map((e) => FlSpot(e.key.toDouble(), e.value.temperature))
                                .toList(),
                          ),
                          const SizedBox(height: 24),
                          _buildChartCard(
                            context,
                            title: 'humidity'.tr(),
                            color: Colors.blue,
                            spots: _dataPoints
                                .asMap()
                                .entries
                                .map((e) => FlSpot(e.key.toDouble(), e.value.humidity))
                                .toList(),
                          ),
                        ],
                      ),
                    ),
    );
  }

  Widget _buildChartCard(BuildContext context, {required String title, required Color color, required List<FlSpot> spots}) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 300,
              child: LineChart(
                LineChartData(
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: color,
                      barWidth: 4,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: color.withAlpha((255 * 0.3).round()),
                      ),
                    ),
                  ],
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) {
                           if (value.toInt() < _dataPoints.length) {
                            final timestamp = _dataPoints[value.toInt()].timestamp;
                            return Text(DateFormat.Hm().format(timestamp));
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: FlGridData(
                    show: true,
                    getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.withAlpha(51), strokeWidth: 1),
                    getDrawingVerticalLine: (value) => FlLine(color: Colors.grey.withAlpha(51), strokeWidth: 1),
                  ),
                  borderData: FlBorderData(show: true, border: Border.all(color: Colors.grey.withAlpha(128))),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (spot) => Colors.grey.withAlpha(204),
                      getTooltipItems: (touchedSpots) {
                        return touchedSpots.map((spot) {
                          final timestamp = _dataPoints[spot.x.toInt()].timestamp;
                          return LineTooltipItem(
                            '${spot.y.toStringAsFixed(1)} at ${DateFormat.Hm().format(timestamp)}',
                             TextStyle(color: color, fontWeight: FontWeight.bold),
                          );
                        }).toList();
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SensorDataPoint {
  final DateTime timestamp;
  final double temperature;
  final double humidity;

  SensorDataPoint({required this.timestamp, required this.temperature, required this.humidity});
}
