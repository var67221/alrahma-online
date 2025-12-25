import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/app_config_provider.dart';

class AdminProductsPage extends StatefulWidget {
  const AdminProductsPage({super.key});

  @override
  State<AdminProductsPage> createState() => _AdminProductsPageState();
}

class _AdminProductsPageState extends State<AdminProductsPage> {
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
      if (mounted) {
        setState(() {
          _products = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching products: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _deleteProduct(int productId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: const Text('هل أنت متأكد من حذف هذا المنتج؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await Supabase.instance.client
            .from('products')
            .delete()
            .eq('id', productId);
        _fetchProducts();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('تم حذف المنتج'), backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = Provider.of<AppConfigProvider>(context);
    final primaryColor = config.parseColor(config.settings['primary_color']);

    return Scaffold(
      appBar: AppBar(
        title: Text('إدارة المنتجات',
            style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 100),
        child: FloatingActionButton.extended(
          onPressed: () => _showAddProductDialog(context, primaryColor),
          icon: const Icon(Icons.add),
          label: const Text('إضافة منتج'),
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _products.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _fetchProducts,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 140),
                    itemCount: _products.length,
                    itemBuilder: (context, index) {
                      return _buildProductCard(
                          _products[index], index, primaryColor);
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
          Icon(Icons.inventory_2_outlined, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 20),
          Text('لا توجد منتجات',
              style: GoogleFonts.tajawal(fontSize: 20, color: Colors.grey)),
          const SizedBox(height: 10),
          const Text('اضغط على الزر لإضافة منتج جديد',
              style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildProductCard(
      Map<String, dynamic> product, int index, Color primaryColor) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + (index * 50)),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        child: ListTile(
          contentPadding: const EdgeInsets.all(12),
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              product['image_url'] ?? '',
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
          title: Text(product['title'] ?? '',
              style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
          subtitle:
              Text('${product['price']} د.ع | ${product['category'] ?? ''}'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.blue),
                onPressed: () =>
                    _showEditProductDialog(context, product, primaryColor),
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => _deleteProduct(product['id']),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddProductDialog(BuildContext context, Color primaryColor) {
    _showProductForm(context, null, primaryColor);
  }

  void _showEditProductDialog(
      BuildContext context, Map<String, dynamic> product, Color primaryColor) {
    _showProductForm(context, product, primaryColor);
  }

  void _showProductForm(
      BuildContext context, Map<String, dynamic>? product, Color primaryColor) {
    final isEditing = product != null;
    final titleController =
        TextEditingController(text: product?['title'] ?? '');
    final priceController =
        TextEditingController(text: product?['price']?.toString() ?? '');
    final originalPriceController = TextEditingController(
        text: product?['original_price']?.toString() ?? '');
    final descController =
        TextEditingController(text: product?['description'] ?? '');
    final badgeController =
        TextEditingController(text: product?['badge'] ?? '');

    // Manage Images
    List<String> imageUrls = [];
    if (product != null) {
      if (product['images'] != null) {
        imageUrls = List<String>.from(product['images']);
      } else if (product['image_url'] != null) {
        imageUrls.add(product['image_url']);
      }
    }

    final config = Provider.of<AppConfigProvider>(context, listen: false);

    // Get valid categories (excluding 'الكل')
    List<String> validCategories = config.categories
        .where((c) => c['name'] != 'الكل')
        .map<String>((c) => c['name'].toString())
        .toList();

    // Fallback if no categories exist
    if (validCategories.isEmpty) {
      validCategories = ['عام'];
    }

    // Ensure selectedCategory exists in the list
    String selectedCategory = product?['category'] ?? '';
    if (!validCategories.contains(selectedCategory)) {
      selectedCategory = validCategories.first;
    }

    bool isLoading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Container(
          height: MediaQuery.of(context).size.height * 0.9,
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 20),
              Text(
                isEditing ? 'تعديل المنتج' : 'إضافة منتج جديد',
                style: GoogleFonts.tajawal(
                    fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Images Section
                      Text('صور المنتج',
                          style: GoogleFonts.tajawal(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 100,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            GestureDetector(
                              onTap: () => _pickAndUploadImages(
                                  imageUrls, setSheetState),
                              child: Container(
                                width: 100,
                                height: 100,
                                margin: const EdgeInsets.only(left: 10),
                                decoration: BoxDecoration(
                                  color: Colors.grey.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(color: Colors.grey),
                                ),
                                child: const Icon(Icons.add_a_photo, size: 30),
                              ),
                            ),
                            ...imageUrls.asMap().entries.map((entry) {
                              final index = entry.key;
                              final url = entry.value;
                              return Stack(
                                children: [
                                  Container(
                                    width: 100,
                                    height: 100,
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 5),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(15),
                                      image: DecorationImage(
                                        image: NetworkImage(url),
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 5,
                                    right: 10,
                                    child: GestureDetector(
                                      onTap: () {
                                        setSheetState(() {
                                          imageUrls.removeAt(index);
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: const BoxDecoration(
                                          color: Colors.red,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.close,
                                            size: 16, color: Colors.white),
                                      ),
                                    ),
                                  ),
                                  if (index == 0)
                                    Positioned(
                                      bottom: 5,
                                      left: 10,
                                      right: 10,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.black
                                              .withValues(alpha: 0.6),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: const Text(
                                          'الرئيسية',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      TextField(
                        controller: titleController,
                        decoration: InputDecoration(
                          labelText: 'اسم المنتج',
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 15),
                      TextField(
                        controller: priceController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          labelText: 'السعر الحالي (د.ع)',
                          hintText: 'مثال: 25.500 أو 243.750',
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 15),
                      // Original Price for Discount
                      TextField(
                        controller: originalPriceController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          labelText: 'السعر الأصلي قبل الخصم (اختياري)',
                          hintText: 'اتركه فارغاً إذا لم يكن هناك خصم',
                          prefixIcon: const Icon(Icons.discount_outlined),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 15),
                      TextField(
                        controller: descController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'الوصف',
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 15),
                      DropdownButtonFormField<String>(
                        value: selectedCategory,
                        decoration: InputDecoration(
                          labelText: 'القسم',
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        items: validCategories
                            .map((c) =>
                                DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (val) =>
                            selectedCategory = val ?? selectedCategory,
                      ),
                      const SizedBox(height: 15),
                      TextField(
                        controller: badgeController,
                        decoration: InputDecoration(
                          labelText: 'الشارة (اختياري: جديد، خصم...)',
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: isLoading
                      ? null
                      : () async {
                          if (titleController.text.isEmpty ||
                              priceController.text.isEmpty ||
                              imageUrls.isEmpty) {
                            ScaffoldMessenger.of(sheetContext).showSnackBar(
                              // Use sheetContext
                              const SnackBar(
                                  content: Text(
                                      'يرجى ملء الحقول وإضافة صورة واحدة على الأقل')),
                            );
                            return;
                          }

                          setSheetState(
                              () => isLoading = true); // Use setSheetState

                          try {
                            // Ensure badge is null if empty string to be cleaner (optional)
                            final badge = badgeController.text.trim();

                            final Map<String, dynamic> data = {
                              'title': titleController.text.trim(),
                              'price': double.tryParse(
                                      priceController.text.trim()) ??
                                  0,
                              'original_price':
                                  originalPriceController.text.trim().isNotEmpty
                                      ? double.tryParse(
                                          originalPriceController.text.trim())
                                      : null,
                              'description': descController.text.trim(),
                              'image_url': imageUrls.first,
                              'images': imageUrls,
                              'category': selectedCategory,
                              'badge': badge.isEmpty ? null : badge,
                            };

                            if (isEditing) {
                              await Supabase.instance.client
                                  .from('products')
                                  .update(data)
                                  .eq('id', product['id']);
                            } else {
                              await Supabase.instance.client
                                  .from('products')
                                  .insert(data);
                            }

                            if (ctx.mounted) Navigator.pop(ctx);
                            _fetchProducts();
                            if (ctx.mounted) {
                              // Use global scaffold messenger if possible, or just print success?
                              // ctx is unmounted now.
                              // But _fetchProducts calls setState on the parent widget.
                              // We can show SnackBar on parent context if mounted.
                              // Since we are inside the builder, accessing parent 'context' (which is shadowed)
                              // We need the outer context. But wait, we are closing the sheet.
                              // So we should just let _fetchProducts update the UI.
                            }
                          } catch (e) {
                            debugPrint('Error saving product: $e');
                            if (sheetContext.mounted) {
                              showDialog(
                                context: sheetContext,
                                builder: (c) => AlertDialog(
                                  title: const Text('خطأ'),
                                  content:
                                      Text('حدث خطأ أثناء حفظ المنتج:\n$e'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(c),
                                      child: const Text('حسناً'),
                                    ),
                                  ],
                                ),
                              );
                            }
                          } finally {
                            if (sheetContext.mounted) {
                              setSheetState(() => isLoading = false);
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(isEditing ? 'حفظ التعديلات' : 'إضافة المنتج',
                          style: GoogleFonts.tajawal(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickAndUploadImages(
      List<String> imageUrls, StateSetter setState) async {
    final picker = ImagePicker();
    final List<XFile> images = await picker.pickMultiImage();

    if (images.isNotEmpty) {
      try {
        for (var image in images) {
          final bytes = await image.readAsBytes();
          final fileName =
              '${DateTime.now().millisecondsSinceEpoch}_${image.name}';

          await Supabase.instance.client.storage
              .from('images')
              .uploadBinary(fileName, bytes);
          final url = Supabase.instance.client.storage
              .from('images')
              .getPublicUrl(fileName);

          setState(() {
            imageUrls.add(url);
          });
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('تم رفع الصور بنجاح'),
                backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('خطأ في رفع الصور: $e'),
                backgroundColor: Colors.red),
          );
        }
      }
    }
  }
}
