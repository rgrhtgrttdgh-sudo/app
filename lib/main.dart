
import 'dart:async';
import 'dart:developer' as developer;
import 'dart:ui';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:vosk_flutter_2/vosk_flutter_2.dart';

import 'app_drawer.dart';
import 'automation_screen.dart';
import 'relay_control_screen.dart';
import 'relay_name_provider.dart';
import 'automation_service.dart';
import 'ui_helpers.dart'; // Import the new UI helpers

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

  final supabaseClient = Supabase.instance.client;
  final automationService = AutomationService(supabaseClient);
  automationService.initialize();

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ar')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (context) => ThemeProvider()),
          ChangeNotifierProvider(
              create: (context) => RelayNameProvider()..loadNames()),
        ],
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
    const Color primarySeedColor = Color(0xFF6200EE);
    const Color secondarySeedColor = Color(0xFF03DAC6);

    final TextTheme appTextTheme = TextTheme(
      displayLarge: GoogleFonts.oswald(fontSize: 57, fontWeight: FontWeight.bold),
      titleLarge: GoogleFonts.roboto(fontSize: 22, fontWeight: FontWeight.bold),
      bodyMedium: GoogleFonts.openSans(fontSize: 14, height: 1.5),
      headlineSmall:
          GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.w600),
      labelLarge: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.w500),
    );

    final ThemeData lightTheme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primarySeedColor,
        secondary: secondarySeedColor,
        brightness: Brightness.light,
      ),
      textTheme: appTextTheme,
      scaffoldBackgroundColor: Colors.grey[100],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black,
        titleTextStyle:
            GoogleFonts.oswald(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black),
      ),
    );

    final ThemeData darkTheme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primarySeedColor,
        secondary: secondarySeedColor,
        brightness: Brightness.dark,
      ),
      textTheme: appTextTheme,
       scaffoldBackgroundColor: const Color(0xFF121212),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        titleTextStyle:
            GoogleFonts.oswald(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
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

  final List<SensorDataPoint> _temperatureData = [];
  final List<SensorDataPoint> _humidityData = [];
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
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final initialData = await _supabase
          .from('sensor_data')
          .select()
          .order('created_at', ascending: false)
          .limit(_maxDataPoints);

      if (mounted) {
        if (initialData.isNotEmpty) {
          _temperatureData.clear();
          _humidityData.clear();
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
    final tempValue = (record['temperature'] as num?)?.toDouble();
    final humidValue = (record['humidity'] as num?)?.toDouble();
    final timestamp = DateTime.parse(record['created_at']);
    
    if(tempValue == null || humidValue == null) return;

    setState(() {
      _temperatureData.add(SensorDataPoint(value: tempValue, timestamp: timestamp));
      _humidityData.add(SensorDataPoint(value: humidValue, timestamp: timestamp));

      if (_temperatureData.length > _maxDataPoints) _temperatureData.removeAt(0);
      if (_humidityData.length > _maxDataPoints) _humidityData.removeAt(0);
      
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
      extendBodyBehindAppBar: true,
      drawer: const AppDrawer(),
      appBar: AppBar(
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
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // TODO: Implement voice recognition
        },
        child: const Icon(Icons.mic),
      ),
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
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, color: Theme.of(context).colorScheme.error, size: 60),
              const SizedBox(height: 20),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Theme.of(context).colorScheme.error
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _initializeData,
                icon: const Icon(Icons.refresh),
                label: Text('retry'.tr()),
                style: ElevatedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.onError,
                  backgroundColor: Theme.of(context).colorScheme.error,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15)
                ),
              ),
            ],
          ),
        ),
      );
    }
    
    double currentTemp = _temperatureData.isNotEmpty ? _temperatureData.last.value : 0.0;
    double currentHumidity = _humidityData.isNotEmpty ? _humidityData.last.value : 0.0;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: 150.0,
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          flexibleSpace: FlexibleSpaceBar(
            titlePadding: const EdgeInsetsDirectional.only(start: 60, bottom: 16),
            title: Text('real_time_sensor'.tr(), style: Theme.of(context).appBarTheme.titleTextStyle),
            background: Container(
              decoration: BoxDecoration(
                gradient: kPrimaryGradient(context),
              ),
            )
          ),
           leading: IconButton(
            icon: const Icon(Icons.menu), 
            onPressed: () => Scaffold.of(context).openDrawer(),
          ), 
        ),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _buildSensorChartCard(
                title: 'temperature'.tr(),
                currentValue: currentTemp,
                unit: '°C',
                data: _temperatureData,
                lineColor: Colors.orange,
              ),
              const SizedBox(height: 20),
              _buildSensorChartCard(
                title: 'humidity'.tr(),
                currentValue: currentHumidity,
                unit: '%',
                data: _humidityData,
                lineColor: Colors.blue,
              ),
              const SizedBox(height: 20),
              _buildShortcutsGrid(context),
              if (_lastUpdatedAt != null)
                Padding(
                  padding: const EdgeInsets.only(top: 20.0),
                  child: Text(
                    "last_update".tr(args: [DateFormat.yMMMd(context.locale.toString()).add_jm().format(_lastUpdatedAt!)]),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ]),
          ),
        ),
      ],
    );
  }
  
  Widget _buildShortcutsGrid(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      children: [
        _buildShortcutCard(
          context: context,
          icon: Icons.toggle_on_outlined,
          title: 'relay_control'.tr(),
          color: Theme.of(context).colorScheme.primary,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RelayControlScreen())),
        ),
        _buildShortcutCard(
          context: context,
          icon: Icons.hdr_auto_outlined,
          title: 'automation_rules'.tr(),
          color: Theme.of(context).colorScheme.secondary,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AutomationScreen())),
        ),
      ],
    );
  }

  Widget _buildSensorChartCard({
    required String title,
    required double currentValue,
    required String unit,
    required List<SensorDataPoint> data,
    required Color lineColor,
  }) {
    final spots = data.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.value)).toList();

    return Container(
      decoration: BoxDecoration(
        gradient: kCardGradient(context),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [kSoftShadow],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: kTitleTextStyle(context)),
                const SizedBox(height: 8),
                Text.rich(
                  TextSpan(
                    text: currentValue.toStringAsFixed(1),
                    style: kValueTextStyle(context, color: lineColor),
                    children: [
                      TextSpan(
                        text: ' $unit',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.normal,
                              color: Theme.of(context).textTheme.bodyMedium?.color?.withAlpha(178),
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 120,
                  child: data.isEmpty
                      ? Center(child: Text("no_initial_data".tr()))
                      : LineChart(
                          LineChartData(
                            minY: 0,
                            gridData: const FlGridData(show: false),
                            titlesData: const FlTitlesData(show: false),
                            borderData: FlBorderData(show: false),
                            lineBarsData: [
                              LineChartBarData(
                                spots: spots,
                                isCurved: true,
                                curveSmoothness: 0.4,
                                color: lineColor,
                                barWidth: 5,
                                isStrokeCapRound: true,
                                dotData: const FlDotData(show: false),
                                belowBarData: BarAreaData(
                                  show: true,
                                  gradient: LinearGradient(
                                    colors: [lineColor.withAlpha(77), lineColor.withAlpha(0)],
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
        ),
      ),
    );
  }

  Widget _buildShortcutCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        decoration: BoxDecoration(
          gradient: kCardGradient(context),
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [kSoftShadow],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.labelLarge, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
