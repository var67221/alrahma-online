import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import '../constants/constants.dart';
import '../providers/cart_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/app_config_provider.dart';

void showProductDetails(BuildContext context, Map<String, dynamic> product) {
  Navigator.of(context).push(
    PageRouteBuilder(
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 250),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (context, animation, secondaryAnimation) {
        return ProductDetailsPage(product: product, animation: animation);
      },
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return child;
      },
    ),
  );
}

class ProductDetailsPage extends StatefulWidget {
  final Map<String, dynamic> product;
  final Animation<double> animation;

  const ProductDetailsPage({
    super.key,
    required this.product,
    required this.animation,
  });

  @override
  State<ProductDetailsPage> createState() => _ProductDetailsPageState();
}

class _ProductDetailsPageState extends State<ProductDetailsPage>
    with SingleTickerProviderStateMixin {
  int _quantity = 1;
  int _activeImagePage = 0;
  late PageController _imageController;

  @override
  void initState() {
    super.initState();
    _imageController = PageController();
  }

  @override
  void dispose() {
    _imageController.dispose();
    super.dispose();
  }

  String _formatPrice(double price) {
    // تنسيق الرقم مع فواصل للآلاف و 3 مراتب عشرية كحد أقصى
    // مثال: 12000 -> 12,000
    // مثال: 12000.5 -> 12,000.5
    final formatter = NumberFormat("#,##0.###", "en_US");
    return formatter.format(price);
  }

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context, listen: false);
    final favorites = Provider.of<FavoritesProvider>(context);
    final config = Provider.of<AppConfigProvider>(context);
    final primaryColor = config.parseColor(config.settings['primary_color']);
    final screenHeight = MediaQuery.of(context).size.height;

    final productId = widget.product['id'].toString();
    final isFavorite = favorites.isFavorite(productId);
    final title = widget.product['title'] ?? 'منتج';
    final description =
        widget.product['description'] ?? 'لا يوجد وصف متاح لهذا المنتج.';
    final price =
        double.tryParse(widget.product['price']?.toString() ?? '0') ?? 0;
    final originalPrice =
        double.tryParse(widget.product['original_price']?.toString() ?? '0') ??
            0;
    final hasDiscount = originalPrice > 0 && originalPrice > price;
    final discountPercent = hasDiscount
        ? ((originalPrice - price) / originalPrice * 100).round()
        : 0;

    // Handle Images
    List<String> imageUrls = [];
    if (widget.product['images'] != null && widget.product['images'] is List) {
      imageUrls = List<String>.from(widget.product['images']);
    } else if (widget.product['image_url'] != null) {
      imageUrls.add(widget.product['image_url']);
    }

    final badge = widget.product['badge'];

    // Check if user is admin or developer (hide cart for both)
    final user = Supabase.instance.client.auth.currentUser;
    final isPrivileged = privilegedEmails.contains(user?.email);

    return AnimatedBuilder(
      animation: widget.animation,
      builder: (context, child) {
        // Faster, simpler animation curves
        final slideValue = Curves.easeOut.transform(widget.animation.value);
        final fadeValue = widget.animation.value;

        return Stack(
          children: [
            // Background tap to close
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(color: Colors.transparent),
            ),

            // Main Content - reduced offset for lighter animation
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: screenHeight * 0.88,
              child: Transform.translate(
                offset: Offset(0, (1 - slideValue) * 100),
                child: Opacity(
                  opacity: fadeValue,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(30)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 30,
                          offset: const Offset(0, -10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Drag Handle
                        GestureDetector(
                          onVerticalDragEnd: (details) {
                            if (details.velocity.pixelsPerSecond.dy > 500) {
                              Navigator.pop(context);
                            }
                          },
                          child: Container(
                            margin: const EdgeInsets.only(top: 12, bottom: 8),
                            width: 50,
                            height: 5,
                            decoration: BoxDecoration(
                              color: Colors.grey[400],
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),

                        Expanded(
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Image Section with Hero
                                Hero(
                                  tag: 'product_${productId}_0',
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(20),
                                    child: Container(
                                      height: screenHeight * 0.35,
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Stack(
                                        children: [
                                          // Image Carousel
                                          imageUrls.isEmpty
                                              ? Center(
                                                  child: Icon(Icons.image,
                                                      size: 80,
                                                      color: Colors.grey[400]),
                                                )
                                              : PageView.builder(
                                                  controller: _imageController,
                                                  itemCount: imageUrls.length,
                                                  onPageChanged: (index) {
                                                    setState(() =>
                                                        _activeImagePage =
                                                            index);
                                                  },
                                                  itemBuilder:
                                                      (context, index) {
                                                    return Padding(
                                                      padding:
                                                          const EdgeInsets.all(
                                                              8.0),
                                                      child: Image.network(
                                                        imageUrls[index],
                                                        fit: BoxFit.contain,
                                                        width: double.infinity,
                                                        height: double.infinity,
                                                        errorBuilder:
                                                            (_, __, ___) =>
                                                                Center(
                                                          child: Icon(
                                                              Icons
                                                                  .broken_image,
                                                              size: 60,
                                                              color: Colors
                                                                  .grey[400]),
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                ),

                                          // Page Dots
                                          if (imageUrls.length > 1)
                                            Positioned(
                                              bottom: 15,
                                              left: 0,
                                              right: 0,
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: imageUrls
                                                    .asMap()
                                                    .entries
                                                    .map((entry) {
                                                  return AnimatedContainer(
                                                    duration: const Duration(
                                                        milliseconds: 300),
                                                    width: _activeImagePage ==
                                                            entry.key
                                                        ? 24
                                                        : 8,
                                                    height: 8,
                                                    margin: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 4),
                                                    decoration: BoxDecoration(
                                                      color: _activeImagePage ==
                                                              entry.key
                                                          ? primaryColor
                                                          : Colors.grey[400],
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              4),
                                                    ),
                                                  );
                                                }).toList(),
                                              ),
                                            ),

                                          // Badge - Fixed size
                                          if (badge != null && badge.isNotEmpty)
                                            Positioned(
                                              top: 12,
                                              right: 12,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 12,
                                                        vertical: 5),
                                                decoration: BoxDecoration(
                                                  gradient:
                                                      const LinearGradient(
                                                          colors: [
                                                        accentGold,
                                                        Color(0xFFFFB800)
                                                      ]),
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color:
                                                          accentGold.withValues(
                                                              alpha: 0.3),
                                                      blurRadius: 8,
                                                    ),
                                                  ],
                                                ),
                                                child: Text(
                                                  badge,
                                                  style: const TextStyle(
                                                    color: Colors.black,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 12,
                                                    decoration:
                                                        TextDecoration.none,
                                                  ),
                                                ),
                                              ),
                                            ),

                                          // Discount Badge
                                          if (hasDiscount)
                                            Positioned(
                                              top: 12,
                                              left: 12,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: Colors.red,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Text(
                                                  '-$discountPercent%',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 11,
                                                    decoration:
                                                        TextDecoration.none,
                                                  ),
                                                ),
                                              ),
                                            ),

                                          // Favorite Button
                                          Positioned(
                                            bottom: 15,
                                            right: 15,
                                            child: GestureDetector(
                                              onTap: () => favorites
                                                  .toggleFavorite(productId),
                                              child: AnimatedContainer(
                                                duration: const Duration(
                                                    milliseconds: 300),
                                                padding:
                                                    const EdgeInsets.all(12),
                                                decoration: BoxDecoration(
                                                  color: isFavorite
                                                      ? Colors.red
                                                      : Colors.white,
                                                  shape: BoxShape.circle,
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: Colors.black
                                                          .withValues(
                                                              alpha: 0.15),
                                                      blurRadius: 10,
                                                    ),
                                                  ],
                                                ),
                                                child: AnimatedSwitcher(
                                                  duration: const Duration(
                                                      milliseconds: 200),
                                                  transitionBuilder:
                                                      (child, animation) {
                                                    return ScaleTransition(
                                                        scale: animation,
                                                        child: child);
                                                  },
                                                  child: Icon(
                                                    isFavorite
                                                        ? Icons.favorite
                                                        : Icons.favorite_border,
                                                    key: ValueKey(isFavorite),
                                                    color: isFavorite
                                                        ? Colors.white
                                                        : Colors.grey[600],
                                                    size: 24,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 25),

                                // Title
                                Text(
                                  title,
                                  style: GoogleFonts.tajawal(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.white
                                        : const Color(0xFF1A1A2E),
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // Price Section
                                Row(
                                  children: [
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        child: Text(
                                          '${_formatPrice(price)} د.ع',
                                          style: GoogleFonts.tajawal(
                                            fontSize: 28,
                                            fontWeight: FontWeight.bold,
                                            color: hasDiscount
                                                ? Colors.red
                                                : primaryColor,
                                            decoration: TextDecoration.none,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (hasDiscount) ...[
                                      const SizedBox(width: 15),
                                      Flexible(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            '${_formatPrice(originalPrice)} د.ع',
                                            style: GoogleFonts.tajawal(
                                              fontSize: 18,
                                              color: Colors.grey,
                                              decoration:
                                                  TextDecoration.lineThrough,
                                              decorationColor: Colors.grey,
                                              decorationThickness: 2,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 25),

                                // Description
                                Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).cardColor,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                        color:
                                            Colors.grey.withValues(alpha: 0.1)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(Icons.description_outlined,
                                              color: Theme.of(context)
                                                          .brightness ==
                                                      Brightness.dark
                                                  ? const Color(0xFF90CAF9)
                                                  : const Color(0xFF1A1A2E)),
                                          const SizedBox(width: 10),
                                          Text(
                                            'الوصف',
                                            style: GoogleFonts.tajawal(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              decoration: TextDecoration.none,
                                              color: Theme.of(context)
                                                          .brightness ==
                                                      Brightness.dark
                                                  ? Colors.white
                                                  : const Color(0xFF1A1A2E),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        description,
                                        style: GoogleFonts.tajawal(
                                          fontSize: 15,
                                          color: Colors.grey[600],
                                          height: 1.7,
                                          decoration: TextDecoration.none,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 25),

                                // Quantity Selector - Hide for Admin/Developer
                                if (!isPrivileged)
                                  Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).cardColor,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                          color: Colors.grey
                                              .withValues(alpha: 0.1)),
                                    ),
                                    child: Row(
                                      children: [
                                        Text(
                                          'الكمية:',
                                          style: GoogleFonts.tajawal(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            decoration: TextDecoration.none,
                                          ),
                                        ),
                                        const SizedBox(width: 20),
                                        Container(
                                          decoration: BoxDecoration(
                                            color: Colors.grey
                                                .withValues(alpha: 0.1),
                                            borderRadius:
                                                BorderRadius.circular(15),
                                          ),
                                          child: Row(
                                            children: [
                                              IconButton(
                                                icon: Icon(Icons.remove,
                                                    color: _quantity > 1
                                                        ? primaryColor
                                                        : Colors.grey),
                                                onPressed: () {
                                                  if (_quantity > 1) {
                                                    setState(() => _quantity--);
                                                  }
                                                },
                                              ),
                                              AnimatedSwitcher(
                                                duration: const Duration(
                                                    milliseconds: 200),
                                                transitionBuilder:
                                                    (child, animation) {
                                                  return ScaleTransition(
                                                      scale: animation,
                                                      child: child);
                                                },
                                                child: Text(
                                                  '$_quantity',
                                                  key: ValueKey(_quantity),
                                                  style: GoogleFonts.tajawal(
                                                    fontSize: 20,
                                                    fontWeight: FontWeight.bold,
                                                    decoration:
                                                        TextDecoration.none,
                                                  ),
                                                ),
                                              ),
                                              IconButton(
                                                icon: Icon(Icons.add,
                                                    color: primaryColor),
                                                onPressed: () {
                                                  setState(() => _quantity++);
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                        const Spacer(),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              'الإجمالي',
                                              style: GoogleFonts.tajawal(
                                                  fontSize: 12,
                                                  color: Colors.grey,
                                                  decoration:
                                                      TextDecoration.none),
                                            ),
                                            AnimatedSwitcher(
                                              duration: const Duration(
                                                  milliseconds: 200),
                                              child: Text(
                                                '${_formatPrice(price * _quantity)} د.ع',
                                                key:
                                                    ValueKey(price * _quantity),
                                                style: GoogleFonts.tajawal(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.bold,
                                                  color: primaryColor,
                                                  decoration:
                                                      TextDecoration.none,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                const SizedBox(height: 120),
                              ],
                            ),
                          ),
                        ),

                        // Add to Cart Button - Hide for Admin/Developer
                        if (!isPrivileged)
                          Container(
                            padding: const EdgeInsets.fromLTRB(20, 15, 20, 30),
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 15,
                                  offset: const Offset(0, -5),
                                ),
                              ],
                            ),
                            child: SizedBox(
                              width: double.infinity,
                              height: 60,
                              child: ElevatedButton(
                                onPressed: () {
                                  for (int i = 0; i < _quantity; i++) {
                                    cart.addItem(widget.product);
                                  }
                                  Navigator.pop(context);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          'تمت إضافة $_quantity × $title للسلة'),
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12)),
                                      backgroundColor: primaryColor,
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18)),
                                  elevation: 8,
                                  shadowColor:
                                      primaryColor.withValues(alpha: 0.4),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.shopping_cart_rounded,
                                        size: 24),
                                    const SizedBox(width: 12),
                                    Text(
                                      'أضف للسلة',
                                      style: GoogleFonts.tajawal(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
