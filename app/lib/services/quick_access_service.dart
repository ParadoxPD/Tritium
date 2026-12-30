import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Recently used and favorite tools, kept across restarts.
class QuickAccessService extends ChangeNotifier {
  static const _recentKey = 'quick_access_recent';
  static const _favoritesKey = 'quick_access_favorites';
  static const _searchesKey = 'quick_access_searches';

  List<String> _recent = [];
  Set<String> _favorites = {};
  List<String> _recentSearches = [];

  /// Most recently used first.
  List<String> get recent => List.unmodifiable(_recent);

  List<String> get favorites => _favorites.toList()..sort();

  List<String> get recentSearches => List.unmodifiable(_recentSearches);

  bool isFavorite(String calculatorId) => _favorites.contains(calculatorId);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _recent = [...?prefs.getStringList(_recentKey)];
    _favorites = {...?prefs.getStringList(_favoritesKey)};
    _recentSearches = [...?prefs.getStringList(_searchesKey)];
    notifyListeners();
  }

  Future<void> markUsed(String calculatorId, {int maxRecent = 12}) {
    _recent = [
      calculatorId,
      ..._recent.where((id) => id != calculatorId),
    ].take(maxRecent).toList();
    return _save();
  }

  Future<void> addRecentSearch(String query, {int maxSearches = 6}) {
    final clean = query.trim();
    if (clean.isEmpty) return Future.value();
    _recentSearches = [
      clean,
      ..._recentSearches.where((q) => q.toLowerCase() != clean.toLowerCase()),
    ].take(maxSearches).toList();
    return _save();
  }

  Future<void> clearCache() {
    _recent = [];
    _recentSearches = [];
    return _save();
  }

  Future<void> toggleFavorite(String calculatorId) {
    if (!_favorites.remove(calculatorId)) _favorites.add(calculatorId);
    return _save();
  }

  Future<void> _save() async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_recentKey, _recent);
    await prefs.setStringList(_favoritesKey, favorites);
    await prefs.setStringList(_searchesKey, _recentSearches);
  }
}
