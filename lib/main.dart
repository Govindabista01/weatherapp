import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math' as math;
import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'favorites_screen.dart';
import 'auth_service.dart';
import 'firestore_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(WeatherApp());
}

class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Weather App',
      theme: ThemeData(
        primarySwatch: Colors.teal,
        fontFamily: 'Inter',
        brightness: Brightness.light,
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Color(0xFF0F766E),
          brightness: Brightness.light,
        ),
      ),
      home: AuthGate(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class AuthGate extends StatelessWidget {
  final AuthService _authService = AuthService();
  AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: _authService.userChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        // Always require login on app start
        if (snapshot.hasData && snapshot.data != null) {
          // Only show WeatherHomePage if user is logged in
          return WeatherHomePage();
        } else {
          // Always show login screen if not logged in
          return LoginScreen(authService: _authService);
        }
      },
    );
  }
}

class LoginScreen extends StatelessWidget {
  final AuthService authService;
  const LoginScreen({super.key, required this.authService});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0FDFA),
      body: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F766E).withOpacity(0.08),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // App Logo
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(
                  'assets/weather_logo.png',
                  height: 72,
                  width: 72,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Icon(Icons.cloud, size: 64, color: Color(0xFF0F766E)),
                ),
              ),
              SizedBox(height: 24),
              Text(
                'Welcome to Weather App',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                  letterSpacing: -1,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8),
              Text(
                'Your personal weather companion',
                style: TextStyle(
                  fontSize: 16,
                  color: Color(0xFF0F766E),
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8),
              Text(
                'Sign in to get real-time weather updates, forecasts, and save your favorite cities for quick access.',
                style: TextStyle(
                  fontSize: 15,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: Image.asset(
                    'assets/google_logo.png',
                    height: 24,
                    width: 24,
                    errorBuilder: (context, error, stackTrace) => Icon(Icons.login, color: Color(0xFF0F766E)),
                  ),
                  label: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'Sign in with Google',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF0F766E),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 2,
                  ),
                  onPressed: () async {
                    final user = await authService.signInWithGoogle();
                    if (user != null) {
                      final firestoreService = FirestoreService();
                      try {
                        await firestoreService.saveUserData(
                          uid: user.uid,
                          name: user.displayName ?? '',
                          email: user.email ?? '',
                          photoUrl: user.photoURL,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('User data saved to database!')),
                        );
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Failed to save user data: '
                              '${e.toString()}')),
                        );
                      }
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FirestoreNotesScreen extends StatefulWidget {
  final dynamic user;
  const FirestoreNotesScreen({super.key, required this.user});

  @override
  State<FirestoreNotesScreen> createState() => _FirestoreNotesScreenState();
}

class _FirestoreNotesScreenState extends State<FirestoreNotesScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();
  final TextEditingController _noteController = TextEditingController();
  String? _editingNoteId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Firestore Notes'),
        actions: [
          IconButton(
            icon: Icon(Icons.logout),
            onPressed: () async {
              await _authService.signOut();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _noteController,
                    decoration: InputDecoration(
                      hintText: _editingNoteId == null
                          ? 'Add a note'
                          : 'Edit note',
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(_editingNoteId == null ? Icons.add : Icons.check),
                  onPressed: () async {
                    final text = _noteController.text.trim();
                    if (text.isEmpty) return;
                    if (_editingNoteId == null) {
                      await _firestoreService.addNote(text, widget.user.uid);
                    } else {
                      await _firestoreService.updateNote(_editingNoteId!, text);
                      _editingNoteId = null;
                    }
                    _noteController.clear();
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder(
              stream: _firestoreService.getNotes(widget.user.uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(child: Text('No notes yet.'));
                }
                final docs = snapshot.data!.docs;
                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final note = doc['text'] ?? '';
                    return ListTile(
                      title: Text(note),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: Icon(Icons.edit),
                            onPressed: () {
                              setState(() {
                                _noteController.text = note;
                                _editingNoteId = doc.id;
                              });
                            },
                          ),
                          IconButton(
                            icon: Icon(Icons.delete),
                            onPressed: () async {
                              await _firestoreService.deleteNote(doc.id);
                            },
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class WeatherHomePage extends StatefulWidget {
  const WeatherHomePage({super.key});

  @override
  _WeatherHomePageState createState() => _WeatherHomePageState();
}

class _WeatherHomePageState extends State<WeatherHomePage>
    with TickerProviderStateMixin {
  final String apiKey = 'efce127bb5f661da0f8b0efb2532a1d0';
  final String baseUrl = 'https://api.openweathermap.org/data/2.5';

  Map<String, dynamic>? weatherData;
  Map<String, dynamic>? forecastData;
  TextEditingController cityController = TextEditingController();
  bool isLoading = false;
  String errorMessage = '';
  DateTime? lastUpdated;
  bool isFavorite = false;
  List<String> favoriteCities = [];
  void _toggleFavorite() async {
    if (weatherData == null || weatherData!['name'] == null) return;
    String city = weatherData!['name'];
    setState(() {
      isFavorite = !isFavorite;
      if (isFavorite) {
        if (!favoriteCities.contains(city)) favoriteCities.add(city);
      } else {
        favoriteCities.remove(city);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('favoriteCities', favoriteCities);
  }

  void _removeCurrentFavorite() async {
    if (weatherData == null || weatherData!['name'] == null) return;
    String city = weatherData!['name'];
    setState(() {
      isFavorite = false;
      favoriteCities.remove(city);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('favoriteCities', favoriteCities);
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    favoriteCities = prefs.getStringList('favoriteCities') ?? [];
    if (weatherData != null && weatherData!['name'] != null) {
      isFavorite = favoriteCities.contains(weatherData!['name']);
    }
  }

  late AnimationController _animationController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // Removed duplicate initState

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: Duration(milliseconds: 1200),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _slideAnimation = Tween<Offset>(begin: Offset(0, 0.3), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
        );
    _loadFavorites();
    _fetchWeatherByCity('Kathmandu');
  }
  Future<void> _getCurrentLocationWeather() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      // Request location permission
      LocationPermission permission = await Geolocator.requestPermission();

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          isLoading = false;
          errorMessage = kIsWeb
              ? 'Location access denied. Please search for a city.'
              : 'Location permission denied. Please enable location access.';
        });
        return;
      }

      // Get current position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // Fetch weather data
      await _fetchWeatherByCoords(position.latitude, position.longitude);
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = kIsWeb
            ? 'Unable to get location. Please search for a city.'
            : 'Failed to get location. Please check your GPS settings.';
      });
    }
  }

  Future<void> _fetchWeatherByCoords(double lat, double lon) async {
    try {
      // Fetch current weather
      final weatherResponse = await http.get(
        Uri.parse(
          '$baseUrl/weather?lat=$lat&lon=$lon&appid=$apiKey&units=metric',
        ),
      );

      // Fetch 5-day forecast
      final forecastResponse = await http.get(
        Uri.parse(
          '$baseUrl/forecast?lat=$lat&lon=$lon&appid=$apiKey&units=metric',
        ),
      );

      if (weatherResponse.statusCode == 200 &&
          forecastResponse.statusCode == 200) {
        final weatherData = json.decode(weatherResponse.body);
        final forecastData = json.decode(forecastResponse.body);
        setState(() {
          this.weatherData = weatherData;
          this.forecastData = forecastData;
          isLoading = false;
          errorMessage = '';
          lastUpdated = DateTime.now();
        });
        _animationController.forward();
        _slideController.forward();
      } else {
        setState(() {
          isLoading = false;
          errorMessage = 'Failed to fetch weather data';
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = 'Network error. Please check your connection.';
      });
    }
  }

  Future<void> _fetchWeatherByCity(String city) async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      // Fetch current weather
      final weatherResponse = await http.get(
        Uri.parse('$baseUrl/weather?q=$city&appid=$apiKey&units=metric'),
      );

      // Fetch 5-day forecast
      final forecastResponse = await http.get(
        Uri.parse('$baseUrl/forecast?q=$city&appid=$apiKey&units=metric'),
      );

      if (weatherResponse.statusCode == 200 &&
          forecastResponse.statusCode == 200) {
        final weatherData = json.decode(weatherResponse.body);
        final forecastData = json.decode(forecastResponse.body);
        setState(() {
          this.weatherData = weatherData;
          this.forecastData = forecastData;
          isLoading = false;
          errorMessage = '';
          lastUpdated = DateTime.now();
        });
        await _loadFavorites();
        if (weatherData != null && weatherData['name'] != null) {
          setState(() {
            isFavorite = favoriteCities.contains(weatherData['name']);
          });
        }
        _animationController.forward();
        _slideController.forward();
      } else {
        setState(() {
          isLoading = false;
          errorMessage = 'City not found. Please try again.';
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = 'Network error. Please check your connection.';
      });
    }
  }

  IconData _getWeatherIcon() {
    if (weatherData == null) return Icons.cloud;

    int weatherId = weatherData!['weather'][0]['id'];
    if (weatherId >= 200 && weatherId < 300) return Icons.thunderstorm;
    if (weatherId >= 300 && weatherId < 400) return Icons.grain;
    if (weatherId >= 500 && weatherId < 600) return Icons.water_drop;
    if (weatherId >= 600 && weatherId < 700) return Icons.ac_unit;
    if (weatherId >= 700 && weatherId < 800) return Icons.cloud;
    if (weatherId == 800) return Icons.wb_sunny;
    return Icons.cloud;
  }

  Color _getWeatherColor() {
    if (weatherData == null) return Color(0xFF0F766E);

    int weatherId = weatherData!['weather'][0]['id'];
    if (weatherId >= 200 && weatherId < 300) return Color(0xFF7C3AED); // Purple
    if (weatherId >= 300 && weatherId < 600) return Color(0xFF0F766E); // Teal
    if (weatherId >= 600 && weatherId < 700) return Color(0xFF0891B2); // Cyan
    if (weatherId >= 700 && weatherId < 800) return Color(0xFF6B7280); // Gray
    if (weatherId == 800) return Color(0xFFF59E0B); // Amber
    return Color(0xFF0F766E); // Teal
  }

  String _getWeatherDescription() {
    if (weatherData == null) return '';
    return weatherData!['weather'][0]['description'].toString().toUpperCase();
  }

  String _getWeatherEmoji() {
    if (weatherData == null) return '';
    int weatherId = weatherData!['weather'][0]['id'];
    if (weatherId >= 200 && weatherId < 300) return '⛈️'; // Thunderstorm
    if (weatherId >= 300 && weatherId < 400) return '🌦️'; // Drizzle
    if (weatherId >= 500 && weatherId < 600) return '🌧️'; // Rain
    if (weatherId >= 600 && weatherId < 700) return '❄️'; // Snow
    if (weatherId >= 700 && weatherId < 800) return '🌫️'; // Atmosphere
    if (weatherId == 800) return '☀️'; // Clear
    if (weatherId > 800 && weatherId < 900) return '☁️'; // Clouds
    return '';
  }

  // Forecast helper methods
  List<Map<String, dynamic>> _getDailyForecast() {
    if (forecastData == null) return [];

    List<Map<String, dynamic>> dailyForecasts = [];
    Map<String, Map<String, dynamic>> dailyData = {};

    for (var item in forecastData!['list']) {
      DateTime date = DateTime.fromMillisecondsSinceEpoch(item['dt'] * 1000);
      String dayKey =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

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
      dayData['temp_min'] = math.min(
        dayData['temp_min'],
        item['main']['temp_min'],
      );
      dayData['temp_max'] = math.max(
        dayData['temp_max'],
        item['main']['temp_max'],
      );
      dayData['humidity'] += item['main']['humidity'];
      dayData['wind_speed'] += item['wind']['speed'];
      dayData['count'] += 1;
    }

    // Calculate averages and format data
    dailyData.forEach((key, value) {
      if (value['count'] > 0) {
        dailyForecasts.add({
          'date': value['date'],
          'temp_min': value['temp_min'].round(),
          'temp_max': value['temp_max'].round(),
          'weather': value['weather'],
          'humidity': (value['humidity'] / value['count']).round(),
          'wind_speed': (value['wind_speed'] / value['count']).roundToDouble(),
        });
      }
    });

    // Sort by date and return first 5 days
    dailyForecasts.sort((a, b) => a['date'].compareTo(b['date']));
    return dailyForecasts.take(5).toList();
  }

  // Historical forecast data (last 6 days)
  List<Map<String, dynamic>> _getHistoricalForecast() {
    DateTime today = DateTime.now();
    List<Map<String, dynamic>> historicalData = [];

    // Generate last 6 days with sample data
    for (int i = 5; i >= 0; i--) {
      DateTime date = today.subtract(Duration(days: i + 1));

      // Sample weather conditions for variety
      List<Map<String, dynamic>> sampleWeathers = [
        {'id': 800, 'main': 'Clear', 'description': 'clear sky'}, // Sunny
        {
          'id': 801,
          'main': 'Clouds',
          'description': 'few clouds',
        }, // Few clouds
        {
          'id': 802,
          'main': 'Clouds',
          'description': 'scattered clouds',
        }, // Scattered clouds
        {'id': 500, 'main': 'Rain', 'description': 'light rain'}, // Light rain
        {'id': 600, 'main': 'Snow', 'description': 'light snow'}, // Light snow
        {'id': 701, 'main': 'Mist', 'description': 'mist'}, // Mist
      ];

      // Use different weather for each day
      Map<String, dynamic> weather = sampleWeathers[i % sampleWeathers.length];

      // Generate realistic temperature ranges based on current weather
      int baseTemp = weatherData != null
          ? weatherData!['main']['temp'].round()
          : 20;
      int tempVariation = (i * 2) - 5; // Vary temperature by ±5 degrees
      int minTemp = baseTemp + tempVariation - 3;
      int maxTemp = baseTemp + tempVariation + 3;

      historicalData.add({
        'date': date,
        'temp_min': minTemp,
        'temp_max': maxTemp,
        'weather': weather,
        'humidity': 60 + (i * 4), // Vary humidity
        'wind_speed': 2.0 + (i * 0.4), // Vary wind speed
      });
    }

    return historicalData;
  }

  String _formatDay(DateTime date) {
    List<String> days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[date.weekday - 1];
  }

  IconData _getForecastIcon(int weatherId) {
    if (weatherId >= 200 && weatherId < 300) return Icons.thunderstorm;
    if (weatherId >= 300 && weatherId < 400) return Icons.grain;
    if (weatherId >= 500 && weatherId < 600) return Icons.water_drop;
    if (weatherId >= 600 && weatherId < 700) return Icons.ac_unit;
    if (weatherId >= 700 && weatherId < 800) return Icons.cloud;
    if (weatherId == 800) return Icons.wb_sunny;
    return Icons.cloud;
  }

  Color _getForecastColor(int weatherId) {
    if (weatherId >= 200 && weatherId < 300) return Color(0xFF7C3AED); // Purple
    if (weatherId >= 300 && weatherId < 600) return Color(0xFF0F766E); // Teal
    if (weatherId >= 600 && weatherId < 700) return Color(0xFF0891B2); // Cyan
    if (weatherId >= 700 && weatherId < 800) return Color(0xFF6B7280); // Gray
    if (weatherId == 800) return Color(0xFFF59E0B); // Amber
    return Color(0xFF0F766E); // Teal
  }

  Widget _buildForecastDay(Map<String, dynamic> forecast) {
    DateTime date = forecast['date'];
    int weatherId = forecast['weather']['id'];
    Color weatherColor = _getForecastColor(weatherId);
    String weatherDesc = forecast['weather']['description'].toString().toUpperCase();
    return Container(
      margin: EdgeInsets.only(bottom: 18),
      padding: EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Color(0xFFE2E8F0), width: 1),
        boxShadow: [
          BoxShadow(
            color: weatherColor.withOpacity(0.08),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Day and Date
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatDay(date),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F766E),
                  letterSpacing: -0.5,
                ),
              ),
              SizedBox(height: 2),
              Text(
                '${date.day}/${date.month}',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          SizedBox(width: 18),
          // Weather Icon
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: weatherColor.withOpacity(0.13),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _getForecastIcon(weatherId),
              color: weatherColor,
              size: 28,
            ),
          ),
          SizedBox(width: 18),
          // Description and Temp
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  weatherDesc,
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF1E293B),
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 2),
                Row(
                  children: [
                    Icon(Icons.thermostat, size: 16, color: Color(0xFFF59E0B)),
                    SizedBox(width: 4),
                    Text(
                      '${forecast['temp_min']}° / ${forecast['temp_max']}°',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF0F766E),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Humidity and Wind
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                  Icon(Icons.water_drop, size: 15, color: Color(0xFF38BDF8)),
                  SizedBox(width: 2),
                  Text(
                    '${forecast['humidity']}%',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.air, size: 15, color: Color(0xFF6366F1)),
                  SizedBox(width: 2),
                  Text(
                    '${forecast['wind_speed']} m/s',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w600,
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

  @override
  Widget build(BuildContext context) {
    // Determine login state
    final isLoggedIn = AuthService().currentUser != null;
    return Scaffold(
      backgroundColor: Color(0xFFF0FDFA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Weather', style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(Icons.favorite, color: Color(0xFFF43F5E)),
            tooltip: 'View Favorites',
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => FavoritesScreen(onSelect: (city) {
                  _fetchWeatherByCity(city);
                  Navigator.of(context).pop();
                })),
              );
            },
          ),
          if (isLoggedIn)
            IconButton(
              icon: Icon(Icons.logout, color: Color(0xFFEF4444)),
              tooltip: 'Logout',
              onPressed: () async {
                await AuthService().signOut();
              },
            )
          else
            IconButton(
              icon: Icon(Icons.login, color: Color(0xFF0F766E)),
              tooltip: 'Sign In',
              onPressed: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (context) => LoginScreen(authService: AuthService())),
                );
              },
            ),
        ],
        iconTheme: IconThemeData(color: Color(0xFF1E293B)),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF0FDFA), Color(0xFFCCFBF1), Color(0xFF99F6E4)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Search Bar
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Color(0xFFE2E8F0), width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0xFF000000).withOpacity(0.05),
                      blurRadius: 10,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: cityController,
                        style: TextStyle(
                          color: Color(0xFF1E293B),
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search city...',
                          hintStyle: TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 16,
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 16,
                          ),
                        ),
                        onSubmitted: (value) {
                          if (value.isNotEmpty) {
                            _fetchWeatherByCity(value);
                          }
                        },
                      ),
                    ),
                    Container(
                      margin: EdgeInsets.only(right: 8),
                      child: IconButton(
                        onPressed: () {
                          if (cityController.text.isNotEmpty) {
                            _fetchWeatherByCity(cityController.text);
                          }
                        },
                        icon: Icon(
                          Icons.search,
                          color: Color(0xFF0F766E),
                          size: 24,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 24),
              // Main Content
              Expanded(
                child: isLoading && weatherData == null
                    ? _buildLoadingState()
                    : weatherData != null
                        ? _buildWeatherContent()
                        : _buildEmptyState(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Color(0xFFE2E8F0), width: 1),
              boxShadow: [
                BoxShadow(
                  color: Color(0xFF000000).withOpacity(0.05),
                  blurRadius: 10,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF3B82F6)),
              strokeWidth: 3,
            ),
          ),
          SizedBox(height: 24),
          Text(
            'Loading weather data...',
            style: TextStyle(
              fontSize: 18,
              color: Color(0xFF1E293B),
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Fetching the latest information',
            style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Color(0xFFE2E8F0), width: 1),
              boxShadow: [
                BoxShadow(
                  color: Color(0xFF000000).withOpacity(0.05),
                  blurRadius: 10,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.cloud_outlined,
              size: 48,
              color: Color(0xFF3B82F6),
            ),
          ),
          SizedBox(height: 24),
          Text(
            'No weather data',
            style: TextStyle(
              fontSize: 24,
              color: Color(0xFF1E293B),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Search for a city to get started',
            style: TextStyle(fontSize: 16, color: Color(0xFF64748B)),
          ),
          SizedBox(height: 32),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: Color(0xFF3B82F6),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Color(0xFF3B82F6).withOpacity(0.3),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: TextButton(
              onPressed: () {
                if (!kIsWeb) {
                  _getCurrentLocationWeather();
                } else {
                  _fetchWeatherByCity('Kathmandu');
                }
              },
              child: Text(
                kIsWeb ? 'Try Kathmandu' : 'Use Current Location',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeatherContent() {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              // Main Weather Card
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Color(0xFFE2E8F0), width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0xFF000000).withOpacity(0.05),
                      blurRadius: 20,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Location
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.location_on,
                          color: Color(0xFF0F766E),
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          '${weatherData!['name']}, ${weatherData!['sys']['country']}',
                          style: TextStyle(
                            fontSize: 18,
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(width: 12),
                        IconButton(
                          icon: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            color: isFavorite ? Color(0xFFF43F5E) : Color(0xFF64748B),
                          ),
                          tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
                          onPressed: _toggleFavorite,
                        ),
                        // Removed delete icon from here
                      ],
                    ),

                    SizedBox(height: 24),

                    // Temperature and Icon
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: _getWeatherColor().withOpacity(0.1),
                            borderRadius: BorderRadius.circular(60),
                            border: Border.all(
                              color: _getWeatherColor().withOpacity(0.3),
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            _getWeatherIcon(),
                            size: 48,
                            color: _getWeatherColor(),
                          ),
                        ),
                        SizedBox(width: 32),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    '${weatherData!['main']['temp'].round()}°',
                                    style: TextStyle(
                                      fontSize: 56,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF1E293B),
                                      letterSpacing: -2,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    _getWeatherEmoji(),
                                    style: TextStyle(fontSize: 40),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              _getWeatherDescription(),
                              style: TextStyle(
                                fontSize: 14,
                                color: _getWeatherColor(),
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    SizedBox(height: 24),

                    // Feels like
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Feels like ${weatherData!['main']['feels_like'].round()}°',
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 24),

              // Weather Details
              Container(
                padding: EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Color(0xFFE2E8F0), width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0xFF000000).withOpacity(0.05),
                      blurRadius: 20,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Weather Details',
                      style: TextStyle(
                        fontSize: 20,
                        color: Color(0xFF1E293B),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 20),
                    _buildDetailRow(
                      'Min / Max',
                      '${weatherData!['main']['temp_min'].round()}° / ${weatherData!['main']['temp_max'].round()}°',
                      Icons.thermostat,
                    ),
                    SizedBox(height: 16),
                    _buildDetailRow(
                      'Humidity',
                      '${weatherData!['main']['humidity']}%',
                      Icons.water_drop,
                    ),
                    SizedBox(height: 16),
                    _buildDetailRow(
                      'Wind Speed',
                      '${weatherData!['wind']['speed']} m/s',
                      Icons.air,
                    ),
                    SizedBox(height: 16),
                    _buildDetailRow(
                      'Pressure',
                      '${weatherData!['main']['pressure']} hPa',
                      Icons.speed,
                    ),
                    if (weatherData!['visibility'] != null) ...[
                      SizedBox(height: 16),
                      _buildDetailRow(
                        'Visibility',
                        '${(weatherData!['visibility'] / 1000).toStringAsFixed(1)} km',
                        Icons.visibility,
                      ),
                    ],
                  ],
                ),
              ),

              SizedBox(height: 24),

              // Sunrise and Sunset
              Row(
                children: [
                  Expanded(
                    child: _buildSunCard(
                      'Sunrise',
                      _formatSunTime(weatherData!['sys']['sunrise']),
                      Icons.wb_sunny,
                      Color(0xFFF59E0B),
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: _buildSunCard(
                      'Sunset',
                      _formatSunTime(weatherData!['sys']['sunset']),
                      Icons.nightlight_round,
                      Color(0xFF7C3AED),
                    ),
                  ),
                ],
              ),

              SizedBox(height: 24),

              // Coming Days Forecast
              Container(
                padding: EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Color(0xFFE2E8F0), width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0xFF000000).withOpacity(0.05),
                      blurRadius: 20,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Coming Days Forecast',
                      style: TextStyle(
                        fontSize: 20,
                        color: Color(0xFF1E293B),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 20),
                    ..._getDailyForecast().map(
                      (forecast) => _buildForecastDay(forecast),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 24),

              // Last Updated
              if (lastUpdated != null)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Last updated: ${_formatDateTime(lastUpdated!)}',
                    style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Color(0xFF3B82F6).withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Color(0xFF0F766E), size: 20),
        ),
        SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  color: Color(0xFF1E293B),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSunCard(String title, String time, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Color(0xFFE2E8F0), width: 1),
        boxShadow: [
          BoxShadow(
            color: Color(0xFF000000).withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 4),
          Text(
            time,
            style: TextStyle(
              fontSize: 16,
              color: Color(0xFF1E293B),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} at ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  String _formatSunTime(int timestamp) {
    DateTime dateTime = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
