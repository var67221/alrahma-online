import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants/constants.dart';
import 'my_orders_page.dart';
import 'auth_gate.dart';
import 'support_screen.dart';
import 'order_management_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final isGuest = user == null;
    final isAdmin = user?.email == adminEmail;

    return Scaffold(
      appBar: AppBar(
        title: Text('حسابي',
            style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          // أيقونة الدعم الفني
          if (!isGuest)
            IconButton(
              icon: const Icon(Icons.support_agent_rounded),
              tooltip: 'الدعم الفني',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SupportScreen()),
                );
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
        child: Column(
          children: [
            // Profile Header with Animation
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 600),
              builder: (context, value, child) {
                return Transform.scale(
                  scale: value,
                  child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
                );
              },
              child: Column(
                children: [
                  // Avatar
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [primaryBlue, Color(0xFF0066FF)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: primaryBlue.withValues(alpha: 0.4),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Icon(
                      isGuest ? Icons.person_outline : Icons.person,
                      size: 50,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    isGuest ? 'مرحباً ضيفنا الكريم' : (user.email ?? ''),
                    style: GoogleFonts.tajawal(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),

            // Guest: Show Login Button
            if (isGuest) ...[
              _buildAnimatedTile(
                index: 0,
                child: _buildActionCard(
                  context,
                  icon: Icons.login,
                  title: 'تسجيل الدخول',
                  subtitle: 'سجل دخولك للاستمتاع بكافة المميزات',
                  color: primaryBlue,
                  onTap: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      PageRouteBuilder(
                        pageBuilder: (_, __, ___) => const AuthGate(),
                        transitionsBuilder: (_, a, __, c) =>
                            FadeTransition(opacity: a, child: c),
                      ),
                      (route) => false,
                    );
                  },
                ),
              ),
            ] else ...[
              // User: Show Profile Options
              if (!isAdmin)
                _buildAnimatedTile(
                  index: 0,
                  child: _buildActionCard(
                    context,
                    icon: Icons.shopping_bag,
                    title: 'طلباتي',
                    subtitle: 'عرض ومتابعة طلباتك السابقة',
                    color: Colors.orange,
                    onTap: () {
                      Navigator.push(
                        context,
                        _createRoute(const MyOrdersPage()),
                      );
                    },
                  ),
                ),

              // إدارة الطلبات - تعديل وإلغاء
              if (!isAdmin)
                _buildAnimatedTile(
                  index: 1,
                  child: _buildActionCard(
                    context,
                    icon: Icons.edit_document,
                    title: 'تعديل طلباتي',
                    subtitle: 'تعديل أو إلغاء الطلبات المعلقة',
                    color: Colors.purple,
                    onTap: () {
                      Navigator.push(
                        context,
                        _createRoute(const OrderManagementScreen()),
                      );
                    },
                  ),
                ),

              // الدعم الفني
              if (!isAdmin)
                _buildAnimatedTile(
                  index: 2,
                  child: _buildActionCard(
                    context,
                    icon: Icons.support_agent,
                    title: 'الدعم الفني',
                    subtitle: 'تواصل مع فريق الدعم',
                    color: Colors.indigo,
                    onTap: () {
                      Navigator.push(
                        context,
                        _createRoute(const SupportScreen()),
                      );
                    },
                  ),
                ),

              _buildAnimatedTile(
                index: 3,
                child: _buildActionCard(
                  context,
                  icon: Icons.edit_location_alt,
                  title: 'تعديل البيانات',
                  subtitle: 'العنوان ورقم الهاتف',
                  color: Colors.teal,
                  onTap: () => _editProfile(context),
                ),
              ),

              _buildAnimatedTile(
                index: 4,
                child: _buildActionCard(
                  context,
                  icon: Icons.logout,
                  title: 'تسجيل الخروج',
                  subtitle: 'الخروج من حسابك',
                  color: Colors.red,
                  onTap: () async {
                    await Supabase.instance.client.auth.signOut();
                    if (context.mounted) {
                      Navigator.of(context).pushAndRemoveUntil(
                        PageRouteBuilder(
                          pageBuilder: (_, __, ___) => const AuthGate(),
                          transitionsBuilder: (_, a, __, c) =>
                              FadeTransition(opacity: a, child: c),
                        ),
                        (route) => false,
                      );
                    }
                  },
                ),
              ),
            ],

            const SizedBox(height: 30),
            const Divider(),
            const SizedBox(height: 20),

            // Store Location
            _buildAnimatedTile(
              index: 3,
              child: _buildActionCard(
                context,
                icon: Icons.location_on,
                title: 'فروعنا',
                subtitle: 'عرض مواقع فروعنا على الخريطة',
                color: Colors.green,
                onTap: () => _showBranchesDialog(context),
              ),
            ),

            // Social Media
            const SizedBox(height: 20),
            Text(
              'تواصل معنا',
              style: GoogleFonts.tajawal(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 15),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // TikTok Button
                _buildSocialButton(
                  imageUrl:
                      'https://cdn-icons-png.flaticon.com/512/3046/3046121.png',
                  color: Colors.black,
                  onTap: () => _launchUrl(tiktokUrl),
                ),
                const SizedBox(width: 20),
                // Facebook Button
                _buildSocialButton(
                  icon: Icons.facebook,
                  color: Colors.blue,
                  onTap: () => _launchUrl(facebookUrl),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedTile({required int index, required Widget child}) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 400 + (index * 100)),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 30 * (1 - value)),
          child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
        );
      },
      child: child,
    );
  }

  Widget _buildActionCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: GoogleFonts.tajawal(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    Text(subtitle,
                        style:
                            TextStyle(color: Colors.grey[600], fontSize: 13)),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSocialButton(
      {IconData? icon,
      String? imageUrl,
      required Color color,
      required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(50),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: imageUrl != null
            ? Image.network(imageUrl, width: 34, height: 34)
            : Icon(icon, color: color, size: 28),
      ),
    );
  }

  Route _createRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(1.0, 0.0);
        const end = Offset.zero;
        const curve = Curves.easeInOutCubic;
        var tween =
            Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
        return SlideTransition(position: animation.drive(tween), child: child);
      },
      transitionDuration: const Duration(milliseconds: 400),
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _editProfile(BuildContext context) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final addressController = TextEditingController();

    try {
      final data = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (data != null) {
        nameController.text = data['full_name'] ?? '';
        phoneController.text = data['phone'] ?? '';
        addressController.text = data['address'] ?? '';
      }
    } catch (e) {
      debugPrint('Error fetching profile: $e');
    }

    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(
            20, 25, 20, MediaQuery.of(ctx).viewInsets.bottom + 25),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'تعديل البيانات',
              style: GoogleFonts.tajawal(
                  fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 25),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: 'الاسم الكامل',
                prefixIcon: const Icon(Icons.person),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'رقم الهاتف',
                prefixIcon: const Icon(Icons.phone),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: addressController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'العنوان',
                prefixIcon: const Icon(Icons.location_on),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: () async {
                  try {
                    await Supabase.instance.client.from('profiles').upsert({
                      'id': user.id,
                      'full_name': nameController.text.trim(),
                      'phone': phoneController.text.trim(),
                      'address': addressController.text.trim(),
                    });
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('تم حفظ البيانات بنجاح'),
                            backgroundColor: Colors.green),
                      );
                    }
                  } catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text('حدث خطأ: $e'),
                            backgroundColor: Colors.red),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text('حفظ التغييرات',
                    style: GoogleFonts.tajawal(
                        fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBranchTile(BuildContext context, String title, String url) {
    return ListTile(
      leading: const Icon(Icons.store, color: primaryBlue),
      title: Text(title, style: GoogleFonts.tajawal()),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: () {
        Navigator.pop(context);
        _launchUrl(url);
      },
    );
  }

  void _showBranchesDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'اختر الفرع',
              style: GoogleFonts.tajawal(
                  fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            _buildBranchTile(
                context, 'مجمع تنزيلات الرحمة (الفرع الرئيسي)', branch1Url),
            _buildBranchTile(
                context, 'مجمع البركات (الفرع الثاني)', branch2Url),
            _buildBranchTile(context, 'مجمع الامير (فرع بلد)', branch3Url),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
