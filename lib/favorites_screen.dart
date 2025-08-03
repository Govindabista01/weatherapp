import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoritesScreen extends StatefulWidget {
  final Function(String) onSelect;
  const FavoritesScreen({Key? key, required this.onSelect}) : super(key: key);

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<String> favoriteCities = [];

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      favoriteCities = prefs.getStringList('favoriteCities') ?? [];
    });
  }

  Future<void> _removeFavorite(String city) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      favoriteCities.remove(city);
    });
    await prefs.setStringList('favoriteCities', favoriteCities);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Favorite Cities', style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        iconTheme: IconThemeData(color: Color(0xFF1E293B)),
        elevation: 1,
      ),
      body: favoriteCities.isEmpty
          ? Center(child: Text('No favorite cities yet.', style: TextStyle(color: Color(0xFF64748B), fontSize: 16)))
          : ListView.separated(
              itemCount: favoriteCities.length,
              separatorBuilder: (_, __) => Divider(height: 1),
              itemBuilder: (context, index) {
                final city = favoriteCities[index];
                return ListTile(
                  title: Text(city, style: TextStyle(fontWeight: FontWeight.w600)),
                  leading: Icon(Icons.location_city, color: Color(0xFF0F766E)),
                  trailing: IconButton(
                    icon: Icon(Icons.delete, color: Color(0xFFEF4444)),
                    onPressed: () => _removeFavorite(city),
                  ),
                  onTap: () => widget.onSelect(city),
                );
              },
            ),
    );
  }
}
