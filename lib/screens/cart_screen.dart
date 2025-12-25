import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import '../providers/cart_provider.dart';
import '../providers/app_config_provider.dart';

import 'order_success_page.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);
    final config = Provider.of<AppConfigProvider>(context);
    final primaryColor = config.parseColor(config.settings['primary_color']);

    return Scaffold(
      appBar: AppBar(
        title: Text('سلة التسوق',
            style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: cart.items.isEmpty
          ? _buildEmptyCart()
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                    itemCount: cart.items.length,
                    itemBuilder: (context, index) {
                      final item = cart.items[index];
                      return _buildCartItem(
                          context, item, index, cart, primaryColor);
                    },
                  ),
                ),
                _buildCheckoutSection(context, cart, primaryColor),
              ],
            ),
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.shopping_cart_outlined,
                size: 80, color: Colors.grey),
          ),
          const SizedBox(height: 20),
          Text(
            'سلتك فارغة',
            style: GoogleFonts.tajawal(
                fontSize: 24, fontWeight: FontWeight.bold, color: Colors.grey),
          ),
          const SizedBox(height: 10),
          Text(
            'ابدأ بإضافة منتجات لسلتك',
            style: GoogleFonts.tajawal(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItem(BuildContext context, Map<String, dynamic> item,
      int index, CartProvider cart, Color primaryColor) {
    final price = double.tryParse(item['price']?.toString() ?? '0') ?? 0;
    final qty = item['quantity'] ?? 1;

    return Dismissible(
      key: Key(item['id'].toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(15),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => cart.removeItem(index),
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Product Image
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  item['image_url'] ?? '',
                  width: 80,
                  height: 80,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 80,
                    height: 80,
                    color: Colors.grey[200],
                    child: const Icon(Icons.image, color: Colors.grey),
                  ),
                ),
              ),
              const SizedBox(width: 15),

              // Product Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['title'] ?? item['name'] ?? 'منتج',
                      style: GoogleFonts.tajawal(
                          fontWeight: FontWeight.bold, fontSize: 16),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${_formatPrice(price)} د.ع',
                      style: TextStyle(
                          color: primaryColor, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),

              // Quantity Controls
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove, size: 18),
                      onPressed: () {
                        if (qty > 1) {
                          cart.updateQuantity(index, qty - 1);
                        } else {
                          cart.removeItem(index);
                        }
                      },
                    ),
                    Text('$qty',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: const Icon(Icons.add, size: 18),
                      onPressed: () => cart.updateQuantity(index, qty + 1),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatPrice(double price) {
    // تنسيق الرقم مع فواصل للآلاف
    final formatter = NumberFormat("#,##0.###", "en_US");
    return formatter.format(price);
  }

  Widget _buildCheckoutSection(
      BuildContext context, CartProvider cart, Color primaryColor) {
    final config = Provider.of<AppConfigProvider>(context);
    final deliveryFee =
        double.tryParse(config.settings['delivery_fee']?.toString() ?? '0') ??
            0;
    final subtotal = cart.totalPrice;
    final total = subtotal + deliveryFee;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('المنتجات:', style: GoogleFonts.tajawal(fontSize: 16)),
              Text('${cart.itemCount} منتجات',
                  style: const TextStyle(color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('المجموع الفرعي:', style: GoogleFonts.tajawal(fontSize: 16)),
              Text(
                '${_formatPrice(subtotal)} د.ع',
                style: GoogleFonts.tajawal(fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text('رسوم التوصيل:',
                      style: GoogleFonts.tajawal(fontSize: 16)),
                  const SizedBox(width: 5),
                  Icon(Icons.delivery_dining,
                      size: 18, color: Colors.grey[600]),
                ],
              ),
              Text(
                deliveryFee > 0 ? '${_formatPrice(deliveryFee)} د.ع' : 'مجاني',
                style: GoogleFonts.tajawal(
                  fontSize: 16,
                  color: deliveryFee > 0 ? null : Colors.green,
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'الإجمالي:',
                style: GoogleFonts.tajawal(
                    fontSize: 20, fontWeight: FontWeight.bold),
              ),
              Text(
                '${_formatPrice(total)} د.ع',
                style: GoogleFonts.tajawal(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton(
              onPressed: () => _showCheckoutDialog(context, cart, primaryColor),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15)),
                elevation: 5,
              ),
              child: Text(
                'إتمام الشراء',
                style: GoogleFonts.tajawal(
                    fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showCheckoutDialog(
      BuildContext context, CartProvider cart, Color primaryColor) {
    final user = Supabase.instance.client.auth.currentUser;
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final addressController = TextEditingController();

    // Get delivery fee from config
    final config = Provider.of<AppConfigProvider>(context, listen: false);
    final deliveryFee =
        double.tryParse(config.settings['delivery_fee']?.toString() ?? '0') ??
            0;
    final subtotal = cart.totalPrice;
    final total = subtotal + deliveryFee;

    // Auto-fill data if user is logged in
    if (user != null) {
      Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle()
          .then((data) {
        if (data != null) {
          if (data['full_name'] != null && nameController.text.isEmpty) {
            nameController.text = data['full_name'];
          }
          if (data['phone'] != null && phoneController.text.isEmpty) {
            phoneController.text = data['phone'];
          }
          if (data['address'] != null && addressController.text.isEmpty) {
            addressController.text = data['address'];
          }
        }
      });
    }

    bool isLoading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Container(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'بيانات التوصيل',
                style: GoogleFonts.tajawal(
                    fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: 'الاسم الكامل',
                  prefixIcon: const Icon(Icons.person),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'رقم الهاتف',
                  prefixIcon: const Icon(Icons.phone),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: addressController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'العنوان بالتفصيل',
                  prefixIcon: const Icon(Icons.location_on),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 25),
              SizedBox(
                height: 55,
                child: ElevatedButton(
                  onPressed: isLoading
                      ? null
                      : () async {
                          if (nameController.text.isEmpty ||
                              phoneController.text.isEmpty ||
                              addressController.text.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('يرجى ملء جميع الحقول')),
                            );
                            return;
                          }

                          setSheetState(() => isLoading = true);

                          try {
                            await Supabase.instance.client
                                .from('orders')
                                .insert({
                              'user_id': user?.id,
                              'customer_name': nameController.text,
                              'phone': phoneController.text,
                              'address': addressController.text,
                              'items': cart.items,
                              'subtotal': subtotal,
                              'delivery_fee': deliveryFee,
                              'total_price': total,
                              'status': 'جديد',
                            });

                            cart.clearCart();

                            if (ctx.mounted) {
                              Navigator.of(ctx).pop(); // Close BottomSheet
                            }

                            // Use the parent context to navigate
                            // Wait a tiny bit to ensure pop animation starts/finishes or doesn't conflict
                            await Future.delayed(
                                const Duration(milliseconds: 100));

                            // ignore: use_build_context_synchronously
                            if (context.mounted) {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) => const OrderSuccessPage()),
                              );
                            }
                          } catch (e) {
                            debugPrint('Error placing order: $e');
                            if (sheetContext.mounted) {
                              showDialog(
                                context: sheetContext,
                                builder: (c) => AlertDialog(
                                  title: const Text('خطأ'),
                                  content:
                                      Text('حدث خطأ أثناء إرسال الطلب:\n$e'),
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
                          // Move Navigation outside catch/finally to insure it happens on success
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text('تأكيد الطلب',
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
}
