import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';
import 'dart:async';
import 'dart:io';

void main() {
  runApp(const WeatherApp());
}

class WeatherApp extends StatelessWidget {
  const WeatherApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Weather App',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00BCD4),
          brightness: Brightness.light,
        ),
        fontFamily: 'Segoe UI',
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00BCD4),
          brightness: Brightness.dark,
        ),
        fontFamily: 'Segoe UI',
      ),
      themeMode: ThemeMode.system,
      home: const WeatherScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class WeatherData {
  final String city;
  final String country;
  final double temperature;
  final double feelsLike;
  final int humidity;
  final double windSpeed;
  final String description;
  final String mainCondition;
  final double pressure;
  final double visibility;
  final int uvIndex;
  final DateTime sunrise;
  final DateTime sunset;
  final List<HourlyForecast> hourlyForecast;
  final List<DailyForecast> dailyForecast;

  WeatherData({
    required this.city,
    required this.country,
    required this.temperature,
    required this.feelsLike,
    required this.humidity,
    required this.windSpeed,
    required this.description,
    required this.mainCondition,
    required this.pressure,
    required this.visibility,
    required this.uvIndex,
    required this.sunrise,
    required this.sunset,
    required this.hourlyForecast,
    required this.dailyForecast,
  });

  factory WeatherData.fromJson(Map<String, dynamic> json) {
    final current = json['current'];
    final timezone = json['timezone_offset'];

    return WeatherData(
      city: json['timezone'].split('/').last.replaceAll('_', ' '),
      country: '',
      temperature: (current['temp'] as num).toDouble(),
      feelsLike: (current['feels_like'] as num).toDouble(),
      humidity: current['humidity'] as int,
      windSpeed: (current['wind_speed'] as num).toDouble(),
      description: (current['weather'][0]['main'] as String).toUpperCase(),
      mainCondition: current['weather'][0]['main'] as String,
      pressure: (current['pressure'] as num).toDouble(),
      visibility: ((current['visibility'] ?? 10000) as num).toDouble() / 1000,
      uvIndex: (current['uvi'] as num).toInt(),
      sunrise: DateTime.fromMillisecondsSinceEpoch(
        (current['sunrise'] as int) * 1000,
      ),
      sunset: DateTime.fromMillisecondsSinceEpoch(
        (current['sunset'] as int) * 1000,
      ),
      hourlyForecast: _parseHourlyForecast(json['hourly']),
      dailyForecast: _parseDailyForecast(json['daily']),
    );
  }

  static List<HourlyForecast> _parseHourlyForecast(List<dynamic> hourly) {
    return hourly.take(24).map((h) {
      return HourlyForecast(
        time: DateTime.fromMillisecondsSinceEpoch((h['dt'] as int) * 1000),
        temperature: (h['temp'] as num).toDouble(),
        condition: h['weather'][0]['main'] as String,
        humidity: h['humidity'] as int,
        windSpeed: (h['wind_speed'] as num).toDouble(),
      );
    }).toList();
  }

  static List<DailyForecast> _parseDailyForecast(List<dynamic> daily) {
    return daily.take(7).map((d) {
      return DailyForecast(
        date: DateTime.fromMillisecondsSinceEpoch((d['dt'] as int) * 1000),
        tempMax: (d['temp']['max'] as num).toDouble(),
        tempMin: (d['temp']['min'] as num).toDouble(),
        condition: d['weather'][0]['main'] as String,
        humidity: d['humidity'] as int,
        windSpeed: (d['wind_speed'] as num).toDouble(),
        rainChance: ((d['pop'] ?? 0) as num) * 100,
      );
    }).toList();
  }

  String getWeatherEmoji() {
    switch (mainCondition.toLowerCase()) {
      case 'clear':
        return '☀️';
      case 'clouds':
        return '☁️';
      case 'rain':
        return '🌧️';
      case 'drizzle':
        return '🌦️';
      case 'thunderstorm':
        return '⛈️';
      case 'snow':
        return '❄️';
      case 'mist':
      case 'smoke':
      case 'haze':
      case 'dust':
      case 'fog':
      case 'sand':
        return '🌫️';
      case 'wind':
        return '💨';
      default:
        return '🌤️';
    }
  }
}

class HourlyForecast {
  final DateTime time;
  final double temperature;
  final String condition;
  final int humidity;
  final double windSpeed;

  HourlyForecast({
    required this.time,
    required this.temperature,
    required this.condition,
    required this.humidity,
    required this.windSpeed,
  });
}

class DailyForecast {
  final DateTime date;
  final double tempMax;
  final double tempMin;
  final String condition;
  final int humidity;
  final double windSpeed;
  final double rainChance;

  DailyForecast({
    required this.date,
    required this.tempMax,
    required this.tempMin,
    required this.condition,
    required this.humidity,
    required this.windSpeed,
    required this.rainChance,
  });
}

class WeatherService {
  static const String _apiKey = 'deef32c40cba036135ce13b264e4346b';
  static const String _baseUrl = 'https://api.openweathermap.org/data/2.5/onecall';

  static Future<WeatherData> getWeatherByCoordinates(
      double latitude,
      double longitude,
      ) async {
    try {
      final response = await http.get(
        Uri.parse(
          '$_baseUrl?lat=$latitude&lon=$longitude&units=metric&appid=$_apiKey',
        ),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return WeatherData.fromJson(jsonDecode(response.body));
      } else {
        throw Exception('Failed to load weather data: ${response.statusCode}');
      }
    } on SocketException {
      throw Exception('No internet connection');
    } on TimeoutException {
      throw Exception('Request timed out');
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  static Future<WeatherData> getWeatherByCity(String cityName) async {
    try {
      // First, get coordinates from city name
      final geoUrl =
          'https://api.openweathermap.org/geo/1.0/direct?q=$cityName&limit=1&appid=$_apiKey';
      final geoResponse = await http.get(Uri.parse(geoUrl)).timeout(
        const Duration(seconds: 10),
      );

      if (geoResponse.statusCode != 200 || geoResponse.body == '[]') {
        throw Exception('City not found');
      }

      final geoData = jsonDecode(geoResponse.body) as List;
      final latitude = geoData[0]['lat'] as double;
      final longitude = geoData[0]['lon'] as double;

      return getWeatherByCoordinates(latitude, longitude);
    } on SocketException {
      throw Exception('No internet connection');
    } on TimeoutException {
      throw Exception('Request timed out');
    } catch (e) {
      throw Exception('Error: $e');
    }
  }
}

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({Key? key}) : super(key: key);

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  WeatherData? _weatherData;
  bool _isLoading = false;
  String? _error;
  late TextEditingController _searchController;
  late PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _pageController = PageController();
    _loadDefaultWeather();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadDefaultWeather() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Default to New York coordinates
      final weather = await WeatherService.getWeatherByCoordinates(40.7128, -74.0060);
      setState(() {
        _weatherData = weather;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _searchWeather(String cityName) async {
    if (cityName.isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final weather = await WeatherService.getWeatherByCity(cityName);
      setState(() {
        _weatherData = weather;
        _isLoading = false;
        _searchController.clear();
      });
      _pageController.animateToPage(0,
          duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 120,
            floating: true,
            pinned: false,
            flexibleSpace: FlexibleSpaceBar(
              title: const Text('Weather'),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Theme.of(context).colorScheme.primary,
                      Theme.of(context).colorScheme.primary.withOpacity(0.7),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildSearchBar(),
                  const SizedBox(height: 16),
                  if (_error != null) _buildErrorWidget(),
                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: CircularProgressIndicator(),
                    ),
                  if (!_isLoading && _weatherData != null)
                    Column(
                      children: [
                        _buildCurrentWeather(),
                        const SizedBox(height: 24),
                        _buildWeatherDetails(),
                        const SizedBox(height: 24),
                        _buildForecastTabs(),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'Search city...',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        prefixIcon: const Icon(Icons.location_on),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () {
            _searchController.clear();
            setState(() {});
          },
        )
            : null,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      onChanged: (value) {
        setState(() {});
      },
      onSubmitted: (value) {
        _searchWeather(value);
      },
    );
  }

  Widget _buildErrorWidget() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.1),
        border: Border.all(color: Colors.red),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _error ?? 'Unknown error',
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentWeather() {
    final weather = _weatherData!;
    return Column(
      children: [
        Card(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Theme.of(context).colorScheme.primary,
                  Theme.of(context).colorScheme.primary.withOpacity(0.6),
                ],
              ),
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  weather.city,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  weather.description,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withOpacity(0.9),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      weather.getWeatherEmoji(),
                      style: const TextStyle(fontSize: 80),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${weather.temperature.toStringAsFixed(1)}°C',
                          style: Theme.of(context)
                              .textTheme
                              .displaySmall
                              ?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Feels like ${weather.feelsLike.toStringAsFixed(1)}°C',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWeatherDetails() {
    final weather = _weatherData!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Details',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.2,
          children: [
            _buildDetailCard('Humidity', '${weather.humidity}%', Icons.opacity),
            _buildDetailCard('Wind Speed', '${weather.windSpeed.toStringAsFixed(1)} m/s',
                Icons.air),
            _buildDetailCard(
                'Pressure', '${weather.pressure.toStringAsFixed(0)} hPa', Icons.compress),
            _buildDetailCard('Visibility', '${weather.visibility.toStringAsFixed(1)} km',
                Icons.visibility),
            _buildDetailCard('UV Index', '${weather.uvIndex}', Icons.wb_sunny),
            _buildDetailCard(
              'Sunrise',
              DateFormat('HH:mm').format(weather.sunrise),
              Icons.wb_sunny,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDetailCard(String label, String value, IconData icon) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 28, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForecastTabs() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: () => _pageController.animateToPage(
                  0,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _currentIndex == 0
                      ? Theme.of(context).colorScheme.primary
                      : Colors.grey.withOpacity(0.3),
                ),
                child: const Text('Hourly'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () => _pageController.animateToPage(
                  1,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _currentIndex == 1
                      ? Theme.of(context).colorScheme.primary
                      : Colors.grey.withOpacity(0.3),
                ),
                child: const Text('7-Day'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 200,
          child: PageView(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            children: [
              _buildHourlyForecast(),
              _buildDailyForecast(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHourlyForecast() {
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      itemCount: _weatherData!.hourlyForecast.length,
      itemBuilder: (context, index) {
        final forecast = _weatherData!.hourlyForecast[index];
        final isCurrentHour = index == 0;
        return Card(
          elevation: isCurrentHour ? 4 : 2,
          margin: const EdgeInsets.only(right: 8, bottom: 4, top: 4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Container(
            width: 90,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: isCurrentHour
                  ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Theme.of(context).colorScheme.primary,
                  Theme.of(context).colorScheme.primary.withOpacity(0.6),
                ],
              )
                  : null,
            ),
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Text(
                  DateFormat('HH:mm').format(forecast.time),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isCurrentHour ? Colors.white : null,
                  ),
                ),
                Text(
                  '${forecast.temperature.toStringAsFixed(1)}°',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isCurrentHour ? Colors.white : null,
                  ),
                ),
                Text(
                  _getWeatherEmojiFromCondition(forecast.condition),
                  style: const TextStyle(fontSize: 24),
                ),
                Text(
                  'H: ${forecast.humidity}%',
                  style: TextStyle(
                    fontSize: 10,
                    color: isCurrentHour ? Colors.white70 : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDailyForecast() {
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      itemCount: _weatherData!.dailyForecast.length,
      itemBuilder: (context, index) {
        final forecast = _weatherData!.dailyForecast[index];
        return Card(
          elevation: 2,
          margin: const EdgeInsets.only(right: 8, bottom: 4, top: 4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Container(
            width: 110,
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Text(
                  DateFormat('EEE').format(forecast.date),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  _getWeatherEmojiFromCondition(forecast.condition),
                  style: const TextStyle(fontSize: 28),
                ),
                Column(
                  children: [
                    Text(
                      '${forecast.tempMax.toStringAsFixed(0)}°',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Text(
                      '${forecast.tempMin.toStringAsFixed(0)}°',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
                Text(
                  '${forecast.rainChance.toStringAsFixed(0)}%',
                  style: const TextStyle(fontSize: 11, color: Colors.blue),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _getWeatherEmojiFromCondition(String condition) {
    switch (condition.toLowerCase()) {
      case 'clear':
        return '☀️';
      case 'clouds':
        return '☁️';
      case 'rain':
        return '🌧️';
      case 'drizzle':
        return '🌦️';
      case 'thunderstorm':
        return '⛈️';
      case 'snow':
        return '❄️';
      case 'mist':
      case 'smoke':
      case 'haze':
      case 'dust':
      case 'fog':
      case 'sand':
        return '🌫️';
      case 'wind':
        return '💨';
      default:
        return '🌤️';
    }
  }
}