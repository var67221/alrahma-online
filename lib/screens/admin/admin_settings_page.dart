import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:provider/provider.dart';
import '../../providers/app_config_provider.dart';
import '../../providers/theme_provider.dart';
import '../../constants/constants.dart';

class AdminSettingsPage extends StatefulWidget {
  const AdminSettingsPage({super.key});

  @override
  State<AdminSettingsPage> createState() => _AdminSettingsPageState();
}

class _AdminSettingsPageState extends State<AdminSettingsPage> {
  final _appNameController = TextEditingController();
  final _bannerTextController = TextEditingController();
  final _bannerImageController = TextEditingController();
  final _introTitleController = TextEditingController();
  final _introSubtitleController = TextEditingController();
  final _appLogoController = TextEditingController();
  final _newCategoryController = TextEditingController();
  final _deliveryFeeController = TextEditingController();
  final _welcomeTitleController = TextEditingController();
  final _welcomeSubtitleController = TextEditingController();
  bool _allowGuestCheckout = true;
  bool _isLoading = false;
  String? _newCategoryImageUrl;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() {
    final config = Provider.of<AppConfigProvider>(context, listen: false);
    _appNameController.text = config.settings['app_name'] ?? defaultAppName;
    _bannerTextController.text = config.settings['banner_text'] ?? '';
    _bannerImageController.text = config.settings['banner_image_url'] ?? '';
    _introTitleController.text =
        config.settings['intro_title'] ?? 'الرحمة أونلاين';
    _introSubtitleController.text =
        config.settings['intro_subtitle'] ?? 'تسوق بسهولة وراحة';
    _appLogoController.text = config.settings['app_logo_url'] ?? '';
    _allowGuestCheckout = config.settings['allow_guest_checkout'] ?? true;
    _deliveryFeeController.text =
        config.settings['delivery_fee']?.toString() ?? '0';
    _welcomeTitleController.text = config.settings['welcome_title'] ??
        'أهلاً بكم في عالم مجمع تنزيلات الرحمة';
    _welcomeSubtitleController.text = config.settings['welcome_subtitle'] ??
        'حيث تنوع البضاعة والأسعار المناسبة';
  }

  Future<void> _saveSettings() async {
    setState(() => _isLoading = true);
    try {
      final config = Provider.of<AppConfigProvider>(context, listen: false);
      await config.updateSettings({
        'app_name': _appNameController.text.trim(),
        'banner_text': _bannerTextController.text.trim(),
        'banner_image_url': _bannerImageController.text.trim(),
        'intro_title': _introTitleController.text.trim(),
        'intro_subtitle': _introSubtitleController.text.trim(),
        'app_logo_url': _appLogoController.text.trim(),
        'allow_guest_checkout': _allowGuestCheckout,
        'delivery_fee':
            double.tryParse(_deliveryFeeController.text.trim()) ?? 0,
        'welcome_title': _welcomeTitleController.text.trim(),
        'welcome_subtitle': _welcomeSubtitleController.text.trim(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('تم حفظ الإعدادات'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _addCategory() async {
    final name = _newCategoryController.text.trim();
    if (name.isEmpty) return;

    try {
      final config = Provider.of<AppConfigProvider>(context, listen: false);
      await config.addCategory(name, imageUrl: _newCategoryImageUrl);
      _newCategoryController.clear();
      setState(() => _newCategoryImageUrl = null);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('تم إضافة القسم: $name'),
              backgroundColor: Colors.green),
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

  Future<void> _deleteCategory(Map<String, dynamic> category) async {
    final name = category['name'];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text('هل تريد حذف قسم "$name"؟'),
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
      if (!mounted) return;
      final configProvider =
          Provider.of<AppConfigProvider>(context, listen: false);
      try {
        await configProvider.removeCategory(name);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('تم حذف القسم'), backgroundColor: Colors.green),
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

  void _showEditCategoryDialog(Map<String, dynamic> category) {
    if (category['name'] == 'الكل') return;

    final imgController = TextEditingController(text: category['image_url']);
    final b1Controller = TextEditingController(text: category['banner_1_url']);
    final b2Controller = TextEditingController(text: category['banner_2_url']);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDialogState) {
        return AlertDialog(
          title: Text('تعديل القسم: ${category['name']}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: imgController,
                  decoration:
                      const InputDecoration(labelText: 'رابط صورة القسم'),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () async {
                    final url = await _pickAndUploadImage();
                    if (url != null) {
                      setDialogState(() => imgController.text = url);
                    }
                  },
                  child: const Text('رفع صورة القسم'),
                ),
                const Divider(),
                TextField(
                  controller: b1Controller,
                  decoration:
                      const InputDecoration(labelText: 'رابط البانر الأول'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final url = await _pickAndUploadImage();
                    if (url != null) {
                      setDialogState(() => b1Controller.text = url);
                    }
                  },
                  child: const Text('رفع البانر الأول'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: b2Controller,
                  decoration:
                      const InputDecoration(labelText: 'رابط البانر الثاني'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final url = await _pickAndUploadImage();
                    if (url != null) {
                      setDialogState(() => b2Controller.text = url);
                    }
                  },
                  child: const Text('رفع البانر الثاني'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                final config =
                    Provider.of<AppConfigProvider>(context, listen: false);
                await config.updateCategory(category['id'], {
                  'image_url': imgController.text.trim(),
                  'banner_1_url': b1Controller.text.trim(),
                  'banner_2_url': b2Controller.text.trim(),
                });
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                }
              },
              child: const Text('حفظ'),
            ),
          ],
        );
      }),
    );
  }

  Future<String?> _pickAndUploadImage() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return null;

    try {
      final bytes = await image.readAsBytes();
      final fileName =
          'cat_${DateTime.now().millisecondsSinceEpoch}_${image.name}';
      await Supabase.instance.client.storage
          .from('images')
          .uploadBinary(fileName, bytes);
      return Supabase.instance.client.storage
          .from('images')
          .getPublicUrl(fileName);
    } catch (e) {
      debugPrint('Upload error: $e');
      return null;
    }
  }

  @override
  void dispose() {
    _appNameController.dispose();
    _bannerTextController.dispose();
    _bannerImageController.dispose();
    _introTitleController.dispose();
    _introSubtitleController.dispose();
    _appLogoController.dispose();
    _newCategoryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = Provider.of<AppConfigProvider>(context);
    final theme = Provider.of<ThemeProvider>(context);
    final primaryColor = config.parseColor(config.settings['primary_color']);

    return Scaffold(
      appBar: AppBar(
        title: Text('إعدادات التطبيق',
            style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // App Settings Section
            _buildSectionTitle('إعدادات التطبيق'),
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      controller: _appNameController,
                      decoration: InputDecoration(
                        labelText: 'اسم التطبيق',
                        prefixIcon: const Icon(Icons.app_settings_alt),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 15),
                    TextField(
                      controller: _bannerTextController,
                      decoration: InputDecoration(
                        labelText: 'نص البانر الرئيسي',
                        prefixIcon: const Icon(Icons.text_fields),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 15),
                    TextField(
                      controller: _bannerImageController,
                      decoration: InputDecoration(
                        labelText: 'رابط صورة البانر',
                        prefixIcon: const Icon(Icons.image),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Divider(),
                    const SizedBox(height: 10),
                    Text('إعدادات شاشة الترحيب',
                        style: GoogleFonts.tajawal(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 15),
                    TextField(
                      controller: _welcomeTitleController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'عنوان الترحيب',
                        hintText: 'أهلاً بكم في عالم مجمع تنزيلات الرحمة',
                        prefixIcon: const Icon(Icons.title),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 15),
                    TextField(
                      controller: _welcomeSubtitleController,
                      decoration: InputDecoration(
                        labelText: 'النص الذهبي (العنوان الفرعي)',
                        hintText: 'حيث تنوع البضاعة والأسعار المناسبة',
                        prefixIcon: const Icon(Icons.text_snippet),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 15),
                    _buildIntroScreenSettings(),
                    const SizedBox(height: 15),
                    _buildLogoSettings(primaryColor),
                    const SizedBox(height: 15),
                    const SizedBox(height: 15),
                    SwitchListTile(
                      title: const Text('السماح بالشراء للضيوف'),
                      subtitle: const Text('تمكين الطلب بدون تسجيل'),
                      value: _allowGuestCheckout,
                      onChanged: (val) =>
                          setState(() => _allowGuestCheckout = val),
                      activeColor: primaryColor,
                    ),
                    const SizedBox(height: 15),
                    // Delivery Fee
                    TextField(
                      controller: _deliveryFeeController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'رسوم التوصيل (د.ع)',
                        hintText: 'مثال: 5000 أو 0 للتوصيل المجاني',
                        prefixIcon: const Icon(Icons.delivery_dining),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _saveSettings,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white)
                            : const Text('حفظ الإعدادات',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 30),

            // Theme Section
            _buildSectionTitle('المظهر'),
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15)),
              child: SwitchListTile(
                title: const Text('الوضع الليلي'),
                subtitle: Text(theme.isDark ? 'مفعل' : 'غير مفعل'),
                value: theme.isDark,
                onChanged: (_) => theme.toggleTheme(),
                activeColor: primaryColor,
                secondary:
                    Icon(theme.isDark ? Icons.dark_mode : Icons.light_mode),
              ),
            ),

            const SizedBox(height: 30),

            // Color Theme Section
            _buildSectionTitle('لون التطبيق الرئيسي'),
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 15,
                  runSpacing: 15,
                  children: [
                    '0xFF0044CC', // Blue (Default)
                    '0xFFE91E63', // Pink
                    '0xFF9C27B0', // Purple
                    '0xFF673AB7', // Deep Purple
                    '0xFF3F51B5', // Indigo
                    '0xFF009688', // Teal
                    '0xFF4CAF50', // Green
                    '0xFFFF9800', // Orange
                    '0xFFFF5722', // Deep Orange
                    '0xFF795548', // Brown
                    '0xFF607D8B', // Blue Grey
                  ].map((colorStr) {
                    final color = Color(int.parse(colorStr));
                    final isSelected = config.settings['primary_color'] ==
                        colorStr
                            .toString(); // Simple check, might need better string comparison logic

                    // Direct check might vary if string format differs, let's ensure consistency
                    // but for now, we assume stored format matches list format

                    return GestureDetector(
                      onTap: () async {
                        setState(() => _isLoading = true);
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          final configProvider = Provider.of<AppConfigProvider>(
                              context,
                              listen: false);
                          await configProvider
                              .updateSettings({'primary_color': colorStr});
                          if (mounted) {
                            messenger.showSnackBar(
                              const SnackBar(
                                  content: Text('تم تحديث لون التطبيق'),
                                  backgroundColor: Colors.green),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            messenger.showSnackBar(
                              SnackBar(
                                  content: Text('حدث خطأ: $e'),
                                  backgroundColor: Colors.red),
                            );
                          }
                        } finally {
                          if (mounted) {
                            setState(() => _isLoading = false);
                          }
                        }
                      },
                      child: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(
                                  color: theme.isDark
                                      ? Colors.white
                                      : Colors.black,
                                  width: 3)
                              : null,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 5,
                            )
                          ],
                        ),
                        child: isSelected
                            ? const Icon(Icons.check, color: Colors.white)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

            const SizedBox(height: 30),

            // Categories Section
            _buildSectionTitle('إدارة الأقسام'),
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Add Category
                    // Add Category UI Improved
                    Column(
                      children: [
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () async {
                                final url = await _pickAndUploadImage();
                                if (url != null) {
                                  setState(() => _newCategoryImageUrl = url);
                                }
                              },
                              child: Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _newCategoryImageUrl != null
                                        ? primaryColor
                                        : Colors.grey[300]!,
                                  ),
                                ),
                                child: _newCategoryImageUrl != null
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(11),
                                        child: Image.network(
                                          _newCategoryImageUrl!,
                                          fit: BoxFit.cover,
                                        ),
                                      )
                                    : const Icon(Icons.add_a_photo_outlined,
                                        color: Colors.grey),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _newCategoryController,
                                decoration: InputDecoration(
                                  labelText: 'اسم القسم الجديد',
                                  hintText: 'مثلاً: رجالي، أحذية...',
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(
                              onPressed: _addCategory,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(50, 60),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                              child: const Icon(Icons.add),
                            ),
                          ],
                        ),
                        if (_newCategoryImageUrl != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8.0, right: 72),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle,
                                    color: Colors.green, size: 16),
                                const SizedBox(width: 4),
                                Text(
                                  'تم رفع الصورة بنجاح',
                                  style: GoogleFonts.tajawal(
                                      fontSize: 12, color: Colors.green),
                                ),
                                const Spacer(),
                                TextButton(
                                  onPressed: () => setState(
                                      () => _newCategoryImageUrl = null),
                                  child: const Text('حذف الصورة',
                                      style: TextStyle(
                                          color: Colors.red, fontSize: 12)),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    const Divider(),
                    const SizedBox(height: 10),

                    // Categories List
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: config.categories
                          .where((c) => c['name'] != 'الكل')
                          .map((category) => InputChip(
                                avatar: category['image_url'] != null
                                    ? CircleAvatar(
                                        backgroundImage:
                                            NetworkImage(category['image_url']),
                                      )
                                    : null,
                                label: Text(category['name']),
                                onPressed: () =>
                                    _showEditCategoryDialog(category),
                                onDeleted: () => _deleteCategory(category),
                                deleteIcon: const Icon(Icons.close, size: 18),
                                backgroundColor:
                                    primaryColor.withValues(alpha: 0.1),
                                deleteIconColor: Colors.red,
                              ))
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 30),

            // Banners Section
            _buildSectionTitle('إدارة البانرات'),
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Add Banner Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _showAddBannerDialog(primaryColor),
                        icon: const Icon(Icons.add_photo_alternate),
                        label: const Text('إضافة بانر جديد'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    const Divider(),
                    const SizedBox(height: 10),

                    // Banners List
                    if (config.banners.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('لا توجد بانرات',
                              style: TextStyle(color: Colors.grey)),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: config.banners.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final banner = config.banners[index];
                          return _buildBannerItem(banner, primaryColor);
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBannerItem(Map<String, dynamic> banner, Color primaryColor) {
    final placementLabels = {
      'home_top': 'أعلى الرئيسية',
      'home_middle': 'وسط الرئيسية',
      'category': 'داخل القسم',
    };
    final actionLabels = {
      'none': 'بدون إجراء',
      'category': 'فتح قسم',
      'product': 'فتح منتج',
      'url': 'فتح رابط',
    };

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          // Banner Image
          ClipRRect(
            borderRadius:
                const BorderRadius.horizontal(right: Radius.circular(12)),
            child: Image.network(
              banner['image_url'] ?? '',
              width: 100,
              height: 70,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 100,
                height: 70,
                color: Colors.grey[200],
                child: const Icon(Icons.image, color: Colors.grey),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Banner Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    placementLabels[banner['placement']] ?? banner['placement'],
                    style: TextStyle(
                        fontSize: 11,
                        color: primaryColor,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  actionLabels[banner['action_type']] ?? 'بدون إجراء',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                if (banner['action_value'] != null)
                  Text(
                    banner['action_value'],
                    style: const TextStyle(fontSize: 11),
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          // Delete Button
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: () => _deleteBanner(banner['id']),
          ),
        ],
      ),
    );
  }

  void _showAddBannerDialog(Color primaryColor) {
    String? imageUrl;
    String placement = 'home_top';
    String actionType = 'none';
    String actionValue = '';

    final config = Provider.of<AppConfigProvider>(context, listen: false);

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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'إضافة بانر جديد',
                  style: GoogleFonts.tajawal(
                      fontSize: 20, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),

                // Image Upload
                GestureDetector(
                  onTap: () async {
                    final url = await _uploadBannerImage();
                    if (url != null) {
                      setSheetState(() => imageUrl = url);
                    }
                  },
                  child: Container(
                    height: 150,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: imageUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: Image.network(imageUrl!,
                                fit: BoxFit.cover, width: double.infinity),
                          )
                        : const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.cloud_upload,
                                  size: 50, color: Colors.grey),
                              SizedBox(height: 10),
                              Text('اضغط لرفع صورة البانر',
                                  style: TextStyle(color: Colors.grey)),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 20),

                // Placement Dropdown
                DropdownButtonFormField<String>(
                  value: placement,
                  decoration: InputDecoration(
                    labelText: 'مكان البانر',
                    prefixIcon: const Icon(Icons.place),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  items: const [
                    DropdownMenuItem(
                        value: 'home_top', child: Text('أعلى الصفحة الرئيسية')),
                    DropdownMenuItem(
                        value: 'home_middle',
                        child: Text('وسط الصفحة الرئيسية')),
                    DropdownMenuItem(
                        value: 'category', child: Text('داخل القسم')),
                  ],
                  onChanged: (val) =>
                      setSheetState(() => placement = val ?? placement),
                ),
                const SizedBox(height: 15),

                // Action Type Dropdown
                DropdownButtonFormField<String>(
                  value: actionType,
                  decoration: InputDecoration(
                    labelText: 'عند الضغط على البانر',
                    prefixIcon: const Icon(Icons.touch_app),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'none', child: Text('بدون إجراء')),
                    DropdownMenuItem(
                        value: 'category', child: Text('فتح قسم معين')),
                    DropdownMenuItem(
                        value: 'product', child: Text('فتح منتج معين')),
                    DropdownMenuItem(
                        value: 'url', child: Text('فتح رابط خارجي')),
                  ],
                  onChanged: (val) {
                    setSheetState(() {
                      actionType = val ?? actionType;
                      actionValue = '';
                    });
                  },
                ),
                const SizedBox(height: 15),

                // Action Value based on type
                if (actionType == 'category')
                  DropdownButtonFormField<String>(
                    value: actionValue.isEmpty ? null : actionValue,
                    decoration: InputDecoration(
                      labelText: 'اختر القسم',
                      prefixIcon: const Icon(Icons.category),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    items: config.categories
                        .where((c) => c['name'] != 'الكل')
                        .map((c) => DropdownMenuItem(
                            value: c['name'].toString(),
                            child: Text(c['name'].toString())))
                        .toList(),
                    onChanged: (val) =>
                        setSheetState(() => actionValue = val ?? ''),
                  )
                else if (actionType == 'product' || actionType == 'url')
                  TextField(
                    onChanged: (val) => actionValue = val,
                    decoration: InputDecoration(
                      labelText: actionType == 'product'
                          ? 'معرف المنتج (ID)'
                          : 'الرابط',
                      prefixIcon: Icon(actionType == 'product'
                          ? Icons.inventory
                          : Icons.link),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),

                const SizedBox(height: 25),

                // Save Button
                SizedBox(
                  height: 55,
                  child: ElevatedButton(
                    onPressed: imageUrl == null
                        ? null
                        : () async {
                            try {
                              await config.addBanner(
                                imageUrl: imageUrl!,
                                placement: placement,
                                actionType: actionType,
                                actionValue:
                                    actionValue.isEmpty ? null : actionValue,
                              );
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('تم إضافة البانر'),
                                      backgroundColor: Colors.green),
                                );
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text('خطأ: $e'),
                                      backgroundColor: Colors.red),
                                );
                              }
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text('حفظ البانر',
                        style: GoogleFonts.tajawal(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<String?> _uploadBannerImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (pickedFile == null) return null;

      final bytes = await pickedFile.readAsBytes();
      final fileName =
          'banner_${DateTime.now().millisecondsSinceEpoch}.${pickedFile.path.split('.').last}';

      await Supabase.instance.client.storage
          .from('banners')
          .uploadBinary(fileName, bytes);

      final url = Supabase.instance.client.storage
          .from('banners')
          .getPublicUrl(fileName);

      return url;
    } catch (e) {
      debugPrint('Error uploading banner image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في رفع الصورة: $e')),
        );
      }
      return null;
    }
  }

  Future<void> _deleteBanner(int id) async {
    final config = Provider.of<AppConfigProvider>(context, listen: false);

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف البانر'),
        content: const Text('هل أنت متأكد من حذف هذا البانر؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('لا'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('نعم، احذف'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await config.deleteBanner(id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('تم حذف البانر'), backgroundColor: Colors.green),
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

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildIntroScreenSettings() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        const SizedBox(height: 10),
        Text('إعدادات شاشة المقدمة',
            style:
                GoogleFonts.tajawal(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 15),
        TextField(
          controller: _introTitleController,
          decoration: InputDecoration(
            labelText: 'عنوان شاشة المقدمة',
            prefixIcon: const Icon(Icons.title),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 15),
        TextField(
          controller: _introSubtitleController,
          decoration: InputDecoration(
            labelText: 'الوصف الفرعي لشاشة المقدمة',
            prefixIcon: const Icon(Icons.subtitles),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }

  Widget _buildLogoSettings(Color primaryColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        const SizedBox(height: 10),
        Text('شعار التطبيق',
            style:
                GoogleFonts.tajawal(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 15),
        Row(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(12),
                image: _appLogoController.text.isNotEmpty
                    ? DecorationImage(
                        image: NetworkImage(_appLogoController.text),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: _appLogoController.text.isEmpty
                  ? const Icon(Icons.logo_dev, color: Colors.grey)
                  : null,
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                children: [
                  TextField(
                    controller: _appLogoController,
                    decoration: InputDecoration(
                      labelText: 'رابط الشعار',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onChanged: (val) => setState(() {}),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: _pickAndUploadLogo,
                    icon: const Icon(Icons.upload),
                    label: const Text('رفع شعار جديد'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor.withValues(alpha: 0.1),
                      foregroundColor: primaryColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _pickAndUploadLogo() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() => _isLoading = true);
      try {
        final bytes = await image.readAsBytes();
        final fileName =
            'logo_${DateTime.now().millisecondsSinceEpoch}_${image.name}';

        await Supabase.instance.client.storage
            .from('images')
            .uploadBinary(fileName, bytes);
        final url = Supabase.instance.client.storage
            .from('images')
            .getPublicUrl(fileName);

        setState(() {
          _appLogoController.text = url;
          _isLoading = false;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('تم رفع الشعار بنجاح'),
                backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        setState(() => _isLoading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('خطأ في رفع الشعار: $e'),
                backgroundColor: Colors.red),
          );
        }
      }
    }
  }
}
