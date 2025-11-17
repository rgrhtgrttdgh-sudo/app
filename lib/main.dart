
import 'dart:async';
import 'dart:developer' as developer;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:easy_localization/easy_localization.dart';
import 'app_drawer.dart';
import 'relay_control_screen.dart';

// SensorDataPoint Model
class SensorDataPoint {
  final double value;
  final DateTime timestamp;

  SensorDataPoint({required this.value, required this.timestamp});
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  await Supabase.initialize(
    url: 'https://izuxvaqnhosxlcfwesmn.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Iml6dXh2YXFuaG9zeGxjZndlc21uIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjI5MzM5MjksImV4cCI6MjA3ODUwOTkyOX0.bAvxq6y5sfT2_1BQI6HutH0pdxiPkuuLjingG62lfuw',
  );

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ar')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      child: ChangeNotifierProvider(
        create: (context) => ThemeProvider(),
        child: const MyApp(),
      ),
    ),
  );
}

class ThemeProvider with ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  void setSystemTheme() {
    _themeMode = ThemeMode.system;
    notifyListeners();
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const Color primarySeedColor = Colors.deepPurple;

    final TextTheme appTextTheme = TextTheme(
      displayLarge:
          GoogleFonts.oswald(fontSize: 57, fontWeight: FontWeight.bold),
      titleLarge: GoogleFonts.roboto(fontSize: 22, fontWeight: FontWeight.w500),
      bodyMedium: GoogleFonts.openSans(fontSize: 14),
      headlineSmall:
          GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.w500),
    );

    final ThemeData lightTheme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primarySeedColor,
        brightness: Brightness.light,
      ),
      textTheme: appTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: primarySeedColor,
        foregroundColor: Colors.white,
        titleTextStyle:
            GoogleFonts.oswald(fontSize: 24, fontWeight: FontWeight.bold),
      ),
    );

    final ThemeData darkTheme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primarySeedColor,
        brightness: Brightness.dark,
      ),
      textTheme: appTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.grey[900],
        foregroundColor: Colors.white,
        titleTextStyle:
            GoogleFonts.oswald(fontSize: 24, fontWeight: FontWeight.bold),
      ),
    );

    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          title: 'Real-time Sensor Data',
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: themeProvider.themeMode,
          home: const SensorScreen(),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}

class SensorScreen extends StatefulWidget {
  const SensorScreen({super.key});

  @override
  SensorScreenState createState() => SensorScreenState();
}

class SensorScreenState extends State<SensorScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  RealtimeChannel? _sensorChannel;

  // Store lists of data points for the charts
  final List<SensorDataPoint> _temperatureData = [];
  final List<SensorDataPoint> _humidityData = [];
  
  // Limit the number of points on the chart
  final int _maxDataPoints = 20;

  DateTime? _lastUpdatedAt;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    try {
      // Fetch the last 20 records to populate the chart initially
      final initialData = await _supabase
          .from('sensor_data')
          .select()
          .order('created_at', ascending: false)
          .limit(_maxDataPoints);

      if (mounted) {
        if (initialData.isNotEmpty) {
          // Clear existing data and populate with historical records
          _temperatureData.clear();
          _humidityData.clear();
          
          // Reverse the list so the oldest data is first
          for (final record in initialData.reversed) {
            _updateStateWithRecord(record);
          }
        } else {
           _errorMessage = "no_initial_data".tr();
        }
         setState(() {
          _isLoading = false;
        });
      }

      // Set up real-time subscription
      _subscribeToChanges();

    } catch (error, stackTrace) {
      developer.log(
        'Error fetching initial data',
        name: 'myapp.supabase',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        setState(() {
          _errorMessage = "fetch_data_error".tr();
          _isLoading = false;
        });
      }
    }
  }

  void _subscribeToChanges() {
     _sensorChannel =
        _supabase.channel('public:sensor_data').onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'sensor_data',
      callback: (payload) {
        if (mounted) {
          _updateStateWithRecord(payload.newRecord);
        }
      },
    ).subscribe((status, [error]) {
       if (status == RealtimeSubscribeStatus.subscribed) {
        developer.log('Successfully subscribed to channel!', name: 'myapp.realtime');
      } else if (status == RealtimeSubscribeStatus.timedOut && _temperatureData.isEmpty) {
        if(mounted) {
          setState(() {
             _errorMessage = "connection_timed_out".tr();
             _isLoading = false;
          });
        }
      }
    });
  }

  void _updateStateWithRecord(Map<String, dynamic> record) {
    final tempValue = (record['temperature'] as num).toDouble();
    final humidValue = (record['humidity'] as num).toDouble();
    final timestamp = DateTime.parse(record['created_at']);

    setState(() {
      // Add new data points
      _temperatureData.add(SensorDataPoint(value: tempValue, timestamp: timestamp));
      _humidityData.add(SensorDataPoint(value: humidValue, timestamp: timestamp));

      // Maintain the maximum number of data points
      if (_temperatureData.length > _maxDataPoints) {
        _temperatureData.removeAt(0);
      }
      if (_humidityData.length > _maxDataPoints) {
        _humidityData.removeAt(0);
      }
      
      _lastUpdatedAt = timestamp;
      _isLoading = false;
      _errorMessage = null;
    });
  }

  @override
  void dispose() {
    _sensorChannel?.unsubscribe();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: Text('real_time_sensor'.tr()),
        actions: [
          IconButton(
            icon: Icon(Provider.of<ThemeProvider>(context).themeMode == ThemeMode.dark
                ? Icons.light_mode
                : Icons.dark_mode),
            onPressed: () => Provider.of<ThemeProvider>(context, listen: false).toggleTheme(),
            tooltip: 'Toggle Theme',
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null && _temperatureData.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            _errorMessage!,
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      );
    }
    
    double currentTemp = _temperatureData.isNotEmpty ? _temperatureData.last.value : 0.0;
    double currentHumidity = _humidityData.isNotEmpty ? _humidityData.last.value : 0.0;


    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildSensorChartCard(
            title: 'temperature'.tr(),
            currentValue: currentTemp,
            unit: '°C',
            data: _temperatureData,
            gradientColors: [Colors.orange.shade700, Colors.orange.shade200],
          ),
          const SizedBox(height: 20),
          _buildSensorChartCard(
            title: 'humidity'.tr(),
            currentValue: currentHumidity,
            unit: '%',
            data: _humidityData,
            gradientColors: [Colors.blue.shade700, Colors.blue.shade200],
          ),
          const SizedBox(height: 20),
          _buildRelayControlShortcutCard(context),
           if (_lastUpdatedAt != null)
            Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: Text(
                  "last_update".tr(args: [DateFormat.yMMMd(context.locale.toString()).add_jm().format(_lastUpdatedAt!)])),
            ),
        ],
      ),
    );
  }

  Widget _buildSensorChartCard({
    required String title,
    required double currentValue,
    required String unit,
    required List<SensorDataPoint> data,
    required List<Color> gradientColors,
  }) {
    final spots = data.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.value)).toList();

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text.rich(
              TextSpan(
                text: currentValue.toStringAsFixed(1),
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: gradientColors[0],
                    ),
                children: [
                  TextSpan(
                    text: ' $unit',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.normal,
                          color: Theme.of(context).textTheme.headlineSmall?.color?.withAlpha((255 * 0.7).round()),
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 150,
              child: data.isEmpty ? const Center(child: Text("No data")) : LineChart(
                LineChartData(
                  minY: 0,
                  gridData: const FlGridData(show: false),
                  titlesData: const FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      barWidth: 4,
                      color: gradientColors[0],
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          colors: gradientColors
                              .map((color) => color.withAlpha((255 * 0.3).round()))
                              .toList(),
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRelayControlShortcutCard(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
        leading: Icon(Icons.toggle_on,
            size: 40, color: Theme.of(context).colorScheme.primary),
        title: Text('relay_control'.tr(),
            style: Theme.of(context).textTheme.headlineSmall),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const RelayControlScreen()),
          );
        },
      ),
    );
  }
}
