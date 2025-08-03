# Weather App

A beautiful and modern Flutter weather application that provides real-time weather information for any city or your current location.

## Features

- 🌍 **Current Location Weather**: Get weather data for your current location using GPS
- 🔍 **City Search**: Search for weather information by city name
- 🌤️ **Real-time Data**: Displays current temperature, weather conditions, and detailed information
- 📱 **Beautiful UI**: Modern, responsive design with dynamic backgrounds based on weather conditions
- 📊 **Detailed Information**: Shows temperature, humidity, wind speed, pressure, and visibility
- 🎨 **Dynamic Theming**: Background colors change based on weather conditions
- 📍 **Location Services**: Integrated with device location services

## Screenshots

The app features a clean, modern interface with:
- Gradient backgrounds that change based on weather conditions
- Animated weather displays
- Detailed weather information cards
- Search functionality with city input
- Current location detection

## Getting Started

### Prerequisites

- Flutter SDK (version 3.8.0 or higher)
- Dart SDK
- Android Studio / VS Code
- Android Emulator or Physical Device

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd weatherapp
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run the app:
```bash
flutter run
```

## API Configuration

This app uses the OpenWeatherMap API. The API key is already configured in the app:
- API Key: `efce127bb5f661da0f8b0efb2532a1d0`
- Base URL: `https://api.openweathermap.org/data/2.5`

## Permissions

The app requires the following permissions:

### Android
- `INTERNET`: For API calls
- `ACCESS_FINE_LOCATION`: For precise location data
- `ACCESS_COARSE_LOCATION`: For approximate location data

### iOS
- Location permissions are requested at runtime with user-friendly descriptions

## Dependencies

- `flutter`: Core Flutter framework
- `http`: For making API calls to OpenWeatherMap
- `geolocator`: For accessing device location services
- `cupertino_icons`: For iOS-style icons

## Usage

1. **Launch the app**: The app will automatically attempt to get weather for your current location
2. **Search by city**: Enter a city name in the search field and tap "Search"
3. **Use current location**: Tap "Use Current Location" to get weather for your current position
4. **View details**: Scroll through the detailed weather information including temperature, humidity, wind speed, and more

## Weather Information Displayed

- **Current Temperature**: Main temperature display with weather icon
- **Weather Description**: Current weather conditions (e.g., "Clear Sky", "Light Rain")
- **Feels Like**: Apparent temperature
- **Min/Max Temperature**: Daily temperature range
- **Humidity**: Air humidity percentage
- **Wind Speed**: Wind velocity in meters per second
- **Pressure**: Atmospheric pressure in hectopascals
- **Visibility**: Visibility distance in kilometers

## Architecture

The app follows a simple stateful widget architecture:
- `WeatherApp`: Main app widget with theme configuration
- `WeatherHomePage`: Main screen with weather display and search functionality
- API integration with OpenWeatherMap
- Location services integration with device GPS

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## License

This project is licensed under the MIT License.

## Support

For support or questions, please open an issue in the repository.

---

**Note**: Make sure you have an active internet connection to fetch weather data from the OpenWeatherMap API.
