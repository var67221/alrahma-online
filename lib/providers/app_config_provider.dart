import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/constants.dart';

class AppConfigProvider with ChangeNotifier {
  Map<String, dynamic> _settings = {
    'app_name': defaultAppName,
    'primary_color': '0xFF0044CC',
    'accent_color': '0xFFFFD700',
    'banner_text': defaultBannerText,
    'banner_image_url': '',
    'allow_guest_checkout': true,
    'intro_title': 'الرحمة أونلاين',
    'intro_subtitle': 'تسوق بسهولة وراحة',
    'app_logo_url': '',
    'delivery_fee': 0,
    'show_confetti': true,
    'welcome_title': 'أهلاً بك في عالم مجمع تنزيلات الرحمة',
    'welcome_subtitle': 'حيث الجودة تلتقي بالتوفير',
    'force_login_start': false,
  };

  List<Map<String, dynamic>> _categories = [
    {
      'name': 'الكل',
      'image_url': null,
      'banner_1_url': null,
      'banner_2_url': null
    },
  ];

  List<Map<String, dynamic>> _banners = [];

  bool _isLoading = false;

  Map<String, dynamic> get settings => _settings;
  List<Map<String, dynamic>> get categories => _categories;
  List<Map<String, dynamic>> get banners => _banners;
  bool get isLoading => _isLoading;

  AppConfigProvider() {
    fetchConfig();
  }

  Future<void> fetchConfig() async {
    _isLoading = true;
    notifyListeners();

    try {
      // 1. Fetch App Settings - Try to fetch known columns.
      // If some are missing in DB, this might still throw PGRST204.
      // To be safe, we fetch everything and catch any missing column error.
      final settingsResponse = await Supabase.instance.client
          .from('app_settings')
          .select()
          .limit(1)
          .maybeSingle();

      if (settingsResponse != null) {
        _settings = {..._settings, ...settingsResponse};
      }
    } catch (e) {
      debugPrint('Note: Some app_settings columns might be missing: $e');
      // We continue because we have local defaults in _settings
    }

    try {
      // 2. Fetch Categories
      final categoriesResponse = await Supabase.instance.client
          .from('categories')
          .select()
          .order('id');

      if (categoriesResponse.isNotEmpty) {
        _categories = [
          {
            'name': 'الكل',
            'image_url': null,
            'banner_1_url': null,
            'banner_2_url': null
          },
          ...List<Map<String, dynamic>>.from(categoriesResponse)
              .where((c) => c['name'] != 'الكل')
        ];
      }
    } catch (e) {
      debugPrint('Note: Some categories columns might be missing: $e');
    }

    try {
      // 3. Fetch Banners
      final bannersResponse = await Supabase.instance.client
          .from('banners')
          .select()
          .order('sort_order');

      if (bannersResponse.isNotEmpty) {
        _banners = List<Map<String, dynamic>>.from(bannersResponse);
      }
    } catch (e) {
      debugPrint('Note: Banners table might not exist: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Color parseColor(String? colorString) {
    if (colorString == null || colorString.isEmpty) {
      return primaryBlue;
    }
    try {
      return Color(int.parse(colorString));
    } catch (e) {
      return primaryBlue;
    }
  }

  Future<void> updateSettings(Map<String, dynamic> newSettings) async {
    try {
      await Supabase.instance.client
          .from('app_settings')
          .upsert({'id': 1, ...newSettings});

      _settings = {..._settings, ...newSettings};
      notifyListeners();
    } catch (e) {
      debugPrint('Error updating settings: $e');
      rethrow;
    }
  }

  Future<void> addCategory(String categoryName, {String? imageUrl}) async {
    try {
      await Supabase.instance.client.from('categories').insert({
        'name': categoryName,
        'image_url': imageUrl,
      });

      await fetchConfig(); // Refresh categories
    } catch (e) {
      debugPrint('Error adding category: $e');
      rethrow;
    }
  }

  Future<void> updateCategory(int id, Map<String, dynamic> updates) async {
    try {
      await Supabase.instance.client
          .from('categories')
          .update(updates)
          .eq('id', id);

      await fetchConfig(); // Refresh categories
    } catch (e) {
      debugPrint('Error updating category: $e');
      rethrow;
    }
  }

  Future<void> removeCategory(String categoryName) async {
    try {
      await Supabase.instance.client
          .from('categories')
          .delete()
          .eq('name', categoryName);

      _categories.removeWhere((c) => c['name'] == categoryName);
      notifyListeners();
    } catch (e) {
      debugPrint('Error removing category: $e');
      rethrow;
    }
  }

  /// Get user statistics (total users, and recently active users)
  Future<Map<String, int>> getUserStats() async {
    try {
      // Get total users from profiles table
      final totalResponse =
          await Supabase.instance.client.from('profiles').select('id').count();

      // Get users active in the last 7 days (approximate by checking updated_at)
      final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
      final activeResponse = await Supabase.instance.client
          .from('profiles')
          .select('id')
          .gte('updated_at', sevenDaysAgo.toIso8601String())
          .count();

      return {
        'total': totalResponse.count,
        'active': activeResponse.count,
      };
    } catch (e) {
      debugPrint('Error fetching user stats: $e');
      return {'total': 0, 'active': 0};
    }
  }

  // Banner Management - matches SQL schema
  Future<void> addBanner({
    required String imageUrl,
    required String placement, // 'home_top', 'home_middle', 'category'
    String? actionType, // 'product', 'category', 'url', 'none'
    String? actionValue,
    String? targetCategory,
    int sortOrder = 0,
  }) async {
    try {
      await Supabase.instance.client.from('banners').insert({
        'image_url': imageUrl,
        'placement': placement,
        'action_type': actionType ?? 'none',
        'action_value': actionValue,
        'target_category': targetCategory,
        'sort_order': sortOrder,
      });

      await fetchConfig();
    } catch (e) {
      debugPrint('Error adding banner: $e');
      rethrow;
    }
  }

  Future<void> updateBanner(int id, Map<String, dynamic> updates) async {
    try {
      await Supabase.instance.client
          .from('banners')
          .update(updates)
          .eq('id', id);

      await fetchConfig();
    } catch (e) {
      debugPrint('Error updating banner: $e');
      rethrow;
    }
  }

  Future<void> deleteBanner(int id) async {
    try {
      await Supabase.instance.client.from('banners').delete().eq('id', id);

      _banners.removeWhere((b) => b['id'] == id);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting banner: $e');
      rethrow;
    }
  }

  List<Map<String, dynamic>> getBannersByPlacement(String placement) {
    return _banners.where((b) => b['placement'] == placement).toList()
      ..sort((a, b) => (a['sort_order'] ?? 0).compareTo(b['sort_order'] ?? 0));
  }
}
