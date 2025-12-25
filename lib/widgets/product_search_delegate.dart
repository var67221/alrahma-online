import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'product_details_modal.dart';

class ProductSearchDelegate extends SearchDelegate<String> {
  final List<Map<String, dynamic>> products;

  ProductSearchDelegate({required this.products});

  @override
  String get searchFieldLabel => 'ابحث عن منتج...';

  @override
  TextStyle? get searchFieldStyle => GoogleFonts.tajawal(fontSize: 16);

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () {
            query = '';
            showSuggestions(context);
          },
        ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: AnimatedIcon(
        icon: AnimatedIcons.menu_arrow,
        progress: transitionAnimation,
      ),
      onPressed: () => close(context, ''),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildSearchResults(context);
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return _buildSearchResults(context);
  }

  Widget _buildSearchResults(BuildContext context) {
    final results = products.where((product) {
      final title = product['title']?.toString().toLowerCase() ?? '';
      final category = product['category']?.toString().toLowerCase() ?? '';
      final searchQuery = query.toLowerCase();
      return title.contains(searchQuery) || category.contains(searchQuery);
    }).toList();

    if (query.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 20),
            Text(
              'ابحث عن منتجاتك المفضلة',
              style: GoogleFonts.tajawal(fontSize: 18, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    if (results.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 20),
            Text(
              'لا توجد نتائج لـ "$query"',
              style: GoogleFonts.tajawal(fontSize: 18, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final product = results[index];
        final title = product['title'] ?? 'منتج';
        final price = product['price']?.toString() ?? '0';
        final imageUrl = product['image_url'] ?? '';
        final category = product['category'] ?? '';

        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 200 + (index * 50)),
          curve: Curves.easeOut,
          builder: (context, value, child) {
            return Transform.translate(
              offset: Offset(50 * (1 - value), 0),
              child: Opacity(opacity: value, child: child),
            );
          },
          child: Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: ListTile(
              contentPadding: const EdgeInsets.all(12),
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  imageUrl,
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 60,
                    height: 60,
                    color: Colors.grey[200],
                    child: const Icon(Icons.image, color: Colors.grey),
                  ),
                ),
              ),
              title: Text(
                title,
                style: GoogleFonts.tajawal(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                category,
                style: TextStyle(color: Colors.grey[600]),
              ),
              trailing: Text(
                '$price د.ع',
                style: GoogleFonts.tajawal(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ),
              onTap: () {
                close(context, '');
                showProductDetails(context, product);
              },
            ),
          ),
        );
      },
    );
  }
}
