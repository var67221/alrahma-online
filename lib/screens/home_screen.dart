import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../providers/app_config_provider.dart';
import '../providers/theme_provider.dart';
import '../constants/constants.dart';
import '../widgets/product_card.dart';
import '../widgets/product_search_delegate.dart';
import '../widgets/product_details_modal.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic> _selectedCategory = {
    'name': 'الكل',
    'image_url': null,
    'banner_1_url': null,
    'banner_2_url': null
  };
  List<Map<String, dynamic>> _products = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchProducts();
  }

  Future<void> _fetchProducts() async {
    setState(() => _isLoading = true);

    try {
      final response = await Supabase.instance.client
          .from('products')
          .select()
          .order('created_at', ascending: false);

      setState(() {
        _products = List<Map<String, dynamic>>.from(response);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching products: $e');
      setState(() => _isLoading = false);
    }
  }

  List<Map<String, dynamic>> get _filteredProducts {
    if (_selectedCategory['name'] == 'الكل') {
      return _products;
    }
    return _products
        .where((p) => p['category'] == _selectedCategory['name'])
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final config = Provider.of<AppConfigProvider>(context);
    final theme = Provider.of<ThemeProvider>(context);
    final primaryColor = config.parseColor(config.settings['primary_color']);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _fetchProducts,
        child: CustomScrollView(
          slivers: [
            // App Bar with Search
            SliverAppBar(
              expandedHeight: 220,
              floating: false,
              pinned: true,
              backgroundColor: primaryColor,
              actions: [
                IconButton(
                  icon: Icon(theme.isDark ? Icons.light_mode : Icons.dark_mode),
                  onPressed: () => theme.toggleTheme(),
                ),
                IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () {
                    showSearch(
                      context: context,
                      delegate: ProductSearchDelegate(products: _products),
                    );
                  },
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  config.settings['app_name'] ?? defaultAppName,
                  style: GoogleFonts.tajawal(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Banner Image or Gradient
                    if (config.settings['banner_image_url']?.isNotEmpty == true)
                      Image.network(
                        config.settings['banner_image_url'],
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            _buildGradientBanner(primaryColor),
                      )
                    else
                      _buildGradientBanner(primaryColor),

                    // Dark Overlay
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.7),
                          ],
                        ),
                      ),
                    ),

                    // Banner Text
                    Positioned(
                      bottom: 60,
                      right: 20,
                      left: 20,
                      child: Text(
                        config.settings['banner_text'] ?? defaultBannerText,
                        style: GoogleFonts.tajawal(
                          fontSize: 16,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Categories Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'أقسام المتجر',
                      style: GoogleFonts.tajawal(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).textTheme.titleLarge?.color,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Categories List (Circular Style) - Responsive
            SliverToBoxAdapter(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final screenWidth = MediaQuery.of(context).size.width;
                  // حجم الفئة يتناسب مع عرض الشاشة
                  final categoryWidth = (screenWidth * 0.22).clamp(70.0, 100.0);
                  final avatarRadius = (categoryWidth * 0.4).clamp(25.0, 40.0);
                  final containerHeight =
                      categoryWidth + 40; // للنص أسفل الصورة

                  return SizedBox(
                    height: containerHeight,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      itemCount: config.categories.length,
                      itemBuilder: (context, index) {
                        final category = config.categories[index];
                        final isSelected =
                            category['name'] == _selectedCategory['name'];

                        return GestureDetector(
                          onTap: () {
                            setState(() => _selectedCategory = category);
                          },
                          child: Container(
                            width: categoryWidth,
                            margin: const EdgeInsets.symmetric(horizontal: 5),
                            child: Column(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected
                                          ? primaryColor
                                          : Colors.grey.withValues(alpha: 0.2),
                                      width: 2,
                                    ),
                                  ),
                                  child: CircleAvatar(
                                    radius: avatarRadius,
                                    backgroundColor: Colors.grey[100],
                                    backgroundImage: category['image_url'] !=
                                            null
                                        ? NetworkImage(category['image_url'])
                                        : null,
                                    child: category['image_url'] == null
                                        ? Icon(
                                            index == 0
                                                ? Icons.grid_view_rounded
                                                : Icons.category_outlined,
                                            color: isSelected
                                                ? primaryColor
                                                : Colors.grey,
                                            size: avatarRadius * 0.7,
                                          )
                                        : null,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    category['name'],
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.tajawal(
                                      fontSize: 13,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                      color: isSelected
                                          ? primaryColor
                                          : Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.color,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),

            // Dynamic Banners from Database (Home Top)
            if (config.getBannersByPlacement('home_top').isNotEmpty)
              SliverToBoxAdapter(
                child: Container(
                  // Dynamic height based on screen width (3:1 aspect ratio)
                  height: MediaQuery.of(context).size.width / 3,
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  child: PageView.builder(
                    itemCount: config.getBannersByPlacement('home_top').length,
                    itemBuilder: (context, index) {
                      final banner =
                          config.getBannersByPlacement('home_top')[index];
                      return _buildDynamicBanner(banner, primaryColor);
                    },
                  ),
                ),
              ),

            // Category Banners (Scrollable)
            if (_selectedCategory['banner_1_url'] != null ||
                _selectedCategory['banner_2_url'] != null)
              SliverToBoxAdapter(
                child: Container(
                  height: 180,
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      if (_selectedCategory['banner_1_url'] != null)
                        _buildCategoryBanner(_selectedCategory['banner_1_url']),
                      if (_selectedCategory['banner_2_url'] != null)
                        _buildCategoryBanner(_selectedCategory['banner_2_url']),
                    ],
                  ),
                ),
              ),

            // Dynamic Banners from Database (Home Middle)
            if (config.getBannersByPlacement('home_middle').isNotEmpty)
              SliverToBoxAdapter(
                child: Container(
                  // Dynamic height based on screen width (3:1 aspect ratio)
                  height: MediaQuery.of(context).size.width / 3,
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  child: PageView.builder(
                    itemCount:
                        config.getBannersByPlacement('home_middle').length,
                    itemBuilder: (context, index) {
                      final banner =
                          config.getBannersByPlacement('home_middle')[index];
                      return _buildDynamicBanner(banner, primaryColor);
                    },
                  ),
                ),
              ),

            // Products Grid
            if (_isLoading)
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 200,
                    childAspectRatio: 0.7,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _buildShimmerCard(),
                    childCount: 6,
                  ),
                ),
              )
            else if (_filteredProducts.isEmpty)
              const SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inventory_2_outlined,
                          size: 80, color: Colors.grey),
                      SizedBox(height: 20),
                      Text('لا توجد منتجات في هذا القسم',
                          style: TextStyle(color: Colors.grey, fontSize: 16)),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent:
                        MediaQuery.of(context).size.width > 600 ? 250 : 190,
                    childAspectRatio: 0.55,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) =>
                        ProductCard(product: _filteredProducts[index]),
                    childCount: _filteredProducts.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildGradientBanner(Color color) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, color.withValues(alpha: 0.7)],
        ),
      ),
    );
  }

  Widget _buildCategoryBanner(String url) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.85,
      margin: const EdgeInsets.only(left: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        image: DecorationImage(
          image: NetworkImage(url),
          fit: BoxFit.cover,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerCard() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
        ),
      ),
    );
  }

  Widget _buildDynamicBanner(Map<String, dynamic> banner, Color primaryColor) {
    return GestureDetector(
      onTap: () => _handleBannerTap(banner),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: primaryColor.withValues(alpha: 0.2),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                banner['image_url'] ?? '',
                fit: BoxFit.fill,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (_, __, ___) => Container(
                  color: Colors.grey[200],
                  child: const Icon(Icons.image, size: 50, color: Colors.grey),
                ),
              ),
              if (banner['title'] != null && banner['title'].isNotEmpty)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.7),
                          Colors.transparent,
                        ],
                      ),
                    ),
                    child: Text(
                      banner['title'],
                      style: GoogleFonts.tajawal(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleBannerTap(Map<String, dynamic> banner) {
    final actionType = banner['action_type'];
    final actionValue = banner['action_value'];

    if (actionType == null || actionType == 'none' || actionValue == null) {
      return;
    }

    switch (actionType) {
      case 'category':
        // Find and select the category
        final config = Provider.of<AppConfigProvider>(context, listen: false);
        final category = config.categories.firstWhere(
          (c) => c['name'] == actionValue,
          orElse: () => {'name': 'الكل'},
        );
        setState(() => _selectedCategory = category);
        break;
      case 'product':
        // Navigate to product (find in products list)
        final product = _products.firstWhere(
          (p) => p['id'].toString() == actionValue,
          orElse: () => <String, dynamic>{},
        );
        if (product.isNotEmpty) {
          showProductDetails(context, product);
        }
        break;
      case 'url':
        // Open external URL using url_launcher
        // launchUrl(Uri.parse(actionValue));
        break;
    }
  }
}
