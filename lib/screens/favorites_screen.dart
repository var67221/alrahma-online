import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../providers/favorites_provider.dart';
import '../widgets/product_card.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<Map<String, dynamic>> _favoriteProducts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchFavorites();
  }

  Future<void> _fetchFavorites() async {
    final favorites = Provider.of<FavoritesProvider>(context, listen: false);

    if (favorites.favoriteIds.isEmpty) {
      setState(() {
        _favoriteProducts = [];
        _isLoading = false;
      });
      return;
    }

    try {
      final response = await Supabase.instance.client
          .from('products')
          .select()
          .inFilter(
              'id',
              favorites.favoriteIds
                  .map((id) => int.tryParse(id) ?? id)
                  .toList());

      if (mounted) {
        setState(() {
          _favoriteProducts = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching favorites: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final favorites = Provider.of<FavoritesProvider>(context);

    // Refresh if favorites changed
    if (!_isLoading &&
        favorites.favoriteIds.length != _favoriteProducts.length) {
      _fetchFavorites();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('المفضلة',
            style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _favoriteProducts.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _fetchFavorites,
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 200,
                      childAspectRatio: 0.65,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: _favoriteProducts.length,
                    itemBuilder: (context, index) {
                      return ProductCard(product: _favoriteProducts[index]);
                    },
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child:
                const Icon(Icons.favorite_border, size: 80, color: Colors.red),
          ),
          const SizedBox(height: 20),
          Text(
            'لا توجد مفضلات',
            style: GoogleFonts.tajawal(
                fontSize: 24, fontWeight: FontWeight.bold, color: Colors.grey),
          ),
          const SizedBox(height: 10),
          Text(
            'اضغط على القلب لإضافة منتج للمفضلة',
            style: GoogleFonts.tajawal(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
