import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math' as math;

/// Weather SDK for Flutter applications
/// Provides easy-to-use weather data fetching and display functionality
class WeatherSDK {
  static const String _baseUrl = 'https://api.openweathermap.org/data/2.5';
  final String apiKey;

  WeatherSDK({required this.apiKey});

  /// Fetch current weather by city name
  Future<WeatherData?> getWeatherByCity(String city) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/weather?q=$city&appid=$apiKey&units=metric'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return WeatherData.fromJson(data);
      }
      return null;
    } catch (e) {
      throw WeatherException('Failed to fetch weather data: $e');
    }
  }

  /// Fetch current weather by coordinates
  Future<WeatherData?> getWeatherByCoords(double lat, double lon) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/weather?lat=$lat&lon=$lon&appid=$apiKey&units=metric'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return WeatherData.fromJson(data);
      }
      return null;
    } catch (e) {
      throw WeatherException('Failed to fetch weather data: $e');
    }
  }

  /// Fetch 5-day forecast by city name
  Future<List<WeatherData>?> getForecastByCity(String city) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/forecast?q=$city&appid=$apiKey&units=metric'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return _processForecastData(data);
      }
      return null;
    } catch (e) {
      throw WeatherException('Failed to fetch forecast data: $e');
    }
  }

  /// Fetch 5-day forecast by coordinates
  Future<List<WeatherData>?> getForecastByCoords(double lat, double lon) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/forecast?lat=$lat&lon=$lon&appid=$apiKey&units=metric'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return _processForecastData(data);
      }
      return null;
    } catch (e) {
      throw WeatherException('Failed to fetch forecast data: $e');
    }
  }

  /// Process forecast data into daily summaries
  List<WeatherData> _processForecastData(Map<String, dynamic> data) {
    List<WeatherData> dailyForecasts = [];
    Map<String, Map<String, dynamic>> dailyData = {};

    for (var item in data['list']) {
      DateTime date = DateTime.fromMillisecondsSinceEpoch(item['dt'] * 1000);
      String dayKey = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

      if (!dailyData.containsKey(dayKey)) {
        dailyData[dayKey] = {
          'date': date,
          'temp_min': double.infinity,
          'temp_max': -double.infinity,
          'weather': item['weather'][0],
          'humidity': 0,
          'wind_speed': 0,
          'count': 0,
        };
      }

      var dayData = dailyData[dayKey]!;
      dayData['temp_min'] = math.min(dayData['temp_min'], item['main']['temp_min']);
      dayData['temp_max'] = math.max(dayData['temp_max'], item['main']['temp_max']);
      dayData['humidity'] += item['main']['humidity'];
      dayData['wind_speed'] += item['wind']['speed'];
      dayData['count'] += 1;
    }

    dailyData.forEach((key, value) {
      if (value['count'] > 0) {
        dailyForecasts.add(WeatherData(
          cityName: data['city']['name'],
          country: data['city']['country'],
          temperature: (value['temp_min'] + value['temp_max']) / 2,
          tempMin: value['temp_min'].round(),
          tempMax: value['temp_max'].round(),
          humidity: (value['humidity'] / value['count']).round(),
          windSpeed: (value['wind_speed'] / value['count']).roundToDouble(),
          weatherId: value['weather']['id'],
          weatherMain: value['weather']['main'],
          weatherDescription: value['weather']['description'],
          date: value['date'],
        ));
      }
    });

    dailyForecasts.sort((a, b) => a.date!.compareTo(b.date!));
    return dailyForecasts.take(5).toList();
  }
}

/// Weather data model
class WeatherData {
  final String cityName;
  final String country;
  final double temperature;
  final int tempMin;
  final int tempMax;
  final int humidity;
  final double windSpeed;
  final int weatherId;
  final String weatherMain;
  final String weatherDescription;
  final DateTime? date;

  WeatherData({
    required this.cityName,
    required this.country,
    required this.temperature,
    required this.tempMin,
    required this.tempMax,
    required this.humidity,
    required this.windSpeed,
    required this.weatherId,
    required this.weatherMain,
    required this.weatherDescription,
    this.date,
  });

  factory WeatherData.fromJson(Map<String, dynamic> json) {
    return WeatherData(
      cityName: json['name'] ?? '',
      country: json['sys']['country'] ?? '',
      temperature: (json['main']['temp'] ?? 0).toDouble(),
      tempMin: json['main']['temp_min']?.round() ?? 0,
      tempMax: json['main']['temp_max']?.round() ?? 0,
      humidity: json['main']['humidity'] ?? 0,
      windSpeed: (json['wind']['speed'] ?? 0).toDouble(),
      weatherId: json['weather'][0]['id'] ?? 0,
      weatherMain: json['weather'][0]['main'] ?? '',
      weatherDescription: json['weather'][0]['description'] ?? '',
    );
  }

  /// Get weather icon based on weather ID
  IconData getWeatherIcon() {
    if (weatherId >= 200 && weatherId < 300) return Icons.thunderstorm;
    if (weatherId >= 300 && weatherId < 400) return Icons.grain;
    if (weatherId >= 500 && weatherId < 600) return Icons.water_drop;
    if (weatherId >= 600 && weatherId < 700) return Icons.ac_unit;
    if (weatherId >= 700 && weatherId < 800) return Icons.cloud;
    if (weatherId == 800) return Icons.wb_sunny;
    return Icons.cloud;
  }

  /// Get weather color based on weather ID
  Color getWeatherColor() {
    if (weatherId >= 200 && weatherId < 300) return Color(0xFF7C3AED); // Purple
    if (weatherId >= 300 && weatherId < 600) return Color(0xFF0F766E); // Teal
    if (weatherId >= 600 && weatherId < 700) return Color(0xFF0891B2); // Cyan
    if (weatherId >= 700 && weatherId < 800) return Color(0xFF6B7280); // Gray
    if (weatherId == 800) return Color(0xFFF59E0B); // Amber
    return Color(0xFF0F766E); // Teal
  }
}

/// Weather widget for displaying current weather
class WeatherWidget extends StatelessWidget {
  final WeatherData weatherData;
  final Color? backgroundColor;
  final Color? textColor;
  final double? fontSize;

  const WeatherWidget({
    super.key,
    required this.weatherData,
    this.backgroundColor,
    this.textColor,
    this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    weatherData.cityName,
                    style: TextStyle(
                      fontSize: fontSize ?? 18,
                      fontWeight: FontWeight.bold,
                      color: textColor ?? Colors.black87,
                    ),
                  ),
                  Text(
                    weatherData.country,
                    style: TextStyle(
                      fontSize: (fontSize ?? 18) - 4,
                      color: textColor?.withOpacity(0.7) ?? Colors.black54,
                    ),
                  ),
                ],
              ),
              Icon(
                weatherData.getWeatherIcon(),
                color: weatherData.getWeatherColor(),
                size: 32,
              ),
            ],
          ),
          SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${weatherData.temperature.round()}°',
                style: TextStyle(
                  fontSize: (fontSize ?? 18) + 8,
                  fontWeight: FontWeight.bold,
                  color: textColor ?? Colors.black87,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${weatherData.tempMin}° / ${weatherData.tempMax}°',
                    style: TextStyle(
                      fontSize: (fontSize ?? 18) - 2,
                      color: textColor?.withOpacity(0.8) ?? Colors.black54,
                    ),
                  ),
                  Text(
                    '${weatherData.humidity}% humidity',
                    style: TextStyle(
                      fontSize: (fontSize ?? 18) - 4,
                      color: textColor?.withOpacity(0.6) ?? Colors.black45,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Forecast widget for displaying weather forecast
class ForecastWidget extends StatelessWidget {
  final List<WeatherData> forecastData;
  final Color? backgroundColor;
  final Color? textColor;

  const ForecastWidget({
    super.key,
    required this.forecastData,
    this.backgroundColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '5-Day Forecast',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: textColor ?? Colors.black87,
            ),
          ),
          SizedBox(height: 12),
          ...forecastData.map((forecast) => _buildForecastDay(forecast, textColor)),
        ],
      ),
    );
  }

  Widget _buildForecastDay(WeatherData forecast, Color? textColor) {
    List<String> days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    String dayName = forecast.date != null 
        ? days[forecast.date!.weekday - 1] 
        : '';

    return Container(
      margin: EdgeInsets.only(bottom: 8),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              dayName,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: textColor ?? Colors.black87,
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Icon(
              forecast.getWeatherIcon(),
              color: forecast.getWeatherColor(),
              size: 20,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              '${forecast.tempMin}° / ${forecast.tempMax}°',
              style: TextStyle(
                fontSize: 13,
                color: textColor?.withOpacity(0.8) ?? Colors.black54,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              '${forecast.humidity}%',
              style: TextStyle(
                fontSize: 11,
                color: textColor?.withOpacity(0.6) ?? Colors.black45,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom exception for weather-related errors
class WeatherException implements Exception {
  final String message;
  WeatherException(this.message);

  @override
  String toString() => 'WeatherException: $message';
}

/// Example usage widget
class WeatherSDKExample extends StatefulWidget {
  const WeatherSDKExample({super.key});

  @override
  _WeatherSDKExampleState createState() => _WeatherSDKExampleState();
}

class _WeatherSDKExampleState extends State<WeatherSDKExample> {
  late WeatherSDK weatherSDK;
  WeatherData? currentWeather;
  List<WeatherData>? forecastData;
  bool isLoading = false;
  String errorMessage = '';

  @override
  void initState() {
    super.initState();
    weatherSDK = WeatherSDK(apiKey: 'YOUR_API_KEY_HERE');
    _loadWeatherData();
  }

  Future<void> _loadWeatherData() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      final weather = await weatherSDK.getWeatherByCity('Kathmandu');
      final forecast = await weatherSDK.getForecastByCity('Kathmandu');

      setState(() {
        currentWeather = weather;
        forecastData = forecast;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Weather SDK Example'),
        backgroundColor: Color(0xFF0F766E),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF0FDFA),
              Color(0xFFCCFBF1),
              Color(0xFF99F6E4),
            ],
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: isLoading
              ? Center(child: CircularProgressIndicator())
              : errorMessage.isNotEmpty
                  ? Center(child: Text(errorMessage))
                  : Column(
                      children: [
                        if (currentWeather != null)
                          WeatherWidget(weatherData: currentWeather!),
                        SizedBox(height: 16),
                        if (forecastData != null)
                          ForecastWidget(forecastData: forecastData!),
                      ],
                    ),
        ),
      ),
    );
  }
} 