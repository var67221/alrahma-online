import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminOrdersPage extends StatefulWidget {
  const AdminOrdersPage({super.key});

  @override
  State<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends State<AdminOrdersPage> {
  List<Map<String, dynamic>> _orders = [];
  bool _isLoading = true;
  String _filterStatus = 'الكل';

  final List<String> _statusOptions = [
    'الكل',
    'جديد',
    'قيد التجهيز',
    'في الطريق',
    'تم التوصيل',
    'ملغي'
  ];

  @override
  void initState() {
    super.initState();
    _fetchOrders();
  }

  Future<void> _fetchOrders() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final response = await Supabase.instance.client
          .from('orders')
          .select()
          .order('created_at', ascending: false);
      if (!mounted) return;
      setState(() {
        _orders = List<Map<String, dynamic>>.from(response);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching orders: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateOrderStatus(int orderId, String newStatus,
      {String? cancellationReason}) async {
    try {
      final updates = {'status': newStatus};
      if (cancellationReason != null) {
        updates['cancellation_reason'] = cancellationReason;
      }

      await Supabase.instance.client
          .from('orders')
          .update(updates)
          .eq('id', orderId);
      _fetchOrders();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('تم تحديث الحالة إلى: $newStatus'),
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

  void _showCancellationDialog(int orderId) {
    final reasons = [
      'المنتج غير متوفر',
      'العنوان غير واضح / بعيد',
      'الزبون لم يرد على الهاتف',
      'بناءً على طلب الزبون',
      'أخرى'
    ];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('سبب الإلغاء',
            style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: reasons
              .map((r) => ListTile(
                    title: Text(r, style: GoogleFonts.tajawal(fontSize: 14)),
                    onTap: () {
                      Navigator.pop(context, r);
                    },
                  ))
              .toList(),
        ),
      ),
    ).then((reason) {
      if (reason != null) {
        _updateOrderStatus(orderId, 'ملغي', cancellationReason: reason);
      }
    });
  }

  List<Map<String, dynamic>> get _filteredOrders {
    if (_filterStatus == 'الكل') {
      return _orders.where((o) => o['status'] != 'ملغي').toList();
    }
    return _orders.where((o) => o['status'] == _filterStatus).toList();
  }

  Color _getStatusColor(String? status) {
    switch (status) {
      case 'جديد':
        return Colors.blue;
      case 'قيد التجهيز':
        return Colors.orange;
      case 'في الطريق':
        return Colors.purple;
      case 'تم التوصيل':
        return Colors.green;
      case 'ملغي':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('إدارة الطلبات',
            style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchOrders,
          ),
        ],
      ),
      body: Column(
        children: [
          // Statistics Dashboard
          _buildDashboard(),

          // Filter Chips
          Container(
            height: 50,
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _statusOptions.length,
              itemBuilder: (context, index) {
                final status = _statusOptions[index];
                final isSelected = status == _filterStatus;

                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: FilterChip(
                    label: Text(status),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _filterStatus = status),
                    selectedColor:
                        _getStatusColor(status == 'الكل' ? null : status),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : null,
                      fontWeight: isSelected ? FontWeight.bold : null,
                      fontSize: 12,
                    ),
                    checkmarkColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),

          // Orders List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredOrders.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: _fetchOrders,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
                          itemCount: _filteredOrders.length,
                          itemBuilder: (context, index) {
                            return _buildOrderCard(
                                _filteredOrders[index], index);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    final newOrders = _orders.where((o) => o['status'] == 'جديد').length;
    final inProgress =
        _orders.where((o) => o['status'] == 'قيد التجهيز').length;
    final deliveries = _orders.where((o) => o['status'] == 'تم التوصيل').length;
    final canceled = _orders.where((o) => o['status'] == 'ملغي').length;

    double totalRevenue = 0;
    for (var o in _orders) {
      if (o['status'] == 'تم التوصيل') {
        totalRevenue +=
            double.tryParse(o['total_price']?.toString() ?? '0') ?? 0;
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).primaryColor.withValues(alpha: 0.1),
            Theme.of(context).primaryColor.withValues(alpha: 0.02),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            _buildStatCard(
                'إجمالي المبيعات',
                '${totalRevenue.toStringAsFixed(0)} د.ع',
                Icons.payments,
                Colors.green),
            _buildStatCard('جديدة', newOrders.toString(),
                Icons.notification_important, Colors.blue),
            _buildStatCard('قيد التجهيز', inProgress.toString(), Icons.sync,
                Colors.orange),
            _buildStatCard('تم التجيز', deliveries.toString(),
                Icons.check_circle, Colors.teal),
            _buildStatCard(
                'ملغية', canceled.toString(), Icons.cancel, Colors.red),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      width: 140,
      margin: const EdgeInsets.only(left: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: color.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: GoogleFonts.tajawal(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            label,
            style: GoogleFonts.tajawal(
              fontSize: 11,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long_outlined, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 20),
          Text('لا توجد طلبات',
              style: GoogleFonts.tajawal(fontSize: 20, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order, int index) {
    final rawStatus = order['status'] ?? 'جديد';
    // Ensure status is a valid option, default to 'جديد' if not
    final validStatuses = _statusOptions.where((s) => s != 'الكل').toList();
    final status = validStatuses.contains(rawStatus) ? rawStatus : 'جديد';
    final statusColor = _getStatusColor(status);
    final createdAt = DateTime.tryParse(order['created_at'] ?? '');
    final dateStr = createdAt != null
        ? '${createdAt.day}/${createdAt.month}/${createdAt.year} - ${createdAt.hour}:${createdAt.minute.toString().padLeft(2, '0')}'
        : 'غير محدد';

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
        margin: const EdgeInsets.only(bottom: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 3,
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.receipt, color: statusColor),
          ),
          title: Row(
            children: [
              Text('طلب جديد',
                  style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(dateStr,
                style: TextStyle(color: Colors.grey[600], fontSize: 12)),
          ),
          children: [
            const Divider(height: 1),
            const SizedBox(height: 8),
            _buildInfoRow(
                Icons.person, 'الاسم', order['customer_name'] ?? 'غير محدد'),
            _buildInfoRow(Icons.phone, 'الهاتف', order['phone'] ?? 'غير محدد'),
            _buildInfoRow(
                Icons.location_on, 'العنوان', order['address'] ?? 'غير محدد'),

            // Display Order Items
            if (order['items'] != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.shopping_bag_outlined,
                      size: 18, color: Colors.grey),
                  const SizedBox(width: 10),
                  Text('المنتجات:',
                      style: GoogleFonts.tajawal(
                          fontWeight: FontWeight.bold, fontSize: 13)),
                ],
              ),
              const SizedBox(height: 5),
              ...(order['items'] as List).map((item) {
                return Padding(
                  padding: const EdgeInsets.only(right: 28, bottom: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item['title']} (${item['quantity']}x)',
                          style: GoogleFonts.tajawal(fontSize: 13),
                        ),
                      ),
                      Text(
                        '${((num.tryParse(item['price'].toString()) ?? 0) * (num.tryParse(item['quantity'].toString()) ?? 0)).toStringAsFixed(0)} د.ع',
                        style:
                            const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                );
              }),
            ],

            if (order['status'] == 'ملغي' &&
                order['cancellation_reason'] != null)
              _buildInfoRow(Icons.error_outline, 'سبب الإلغاء',
                  order['cancellation_reason'],
                  valueColor: Colors.red),

            const SizedBox(height: 10),
            _buildInfoRow(Icons.attach_money, 'الإجمالي',
                '${(num.tryParse(order['total_price'].toString()) ?? 0).toStringAsFixed(0)} د.ع',
                isBold: true),
            const SizedBox(height: 10),

            // Status Update Dropdown
            Row(
              children: [
                const Text('الحالة: ',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                const SizedBox(width: 5),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: status,
                    isDense: true,
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    dropdownColor: Theme.of(context).cardColor,
                    items: _statusOptions
                        .where((s) => s != 'الكل')
                        .map((s) => DropdownMenuItem(
                            value: s,
                            child: Text(s,
                                style: TextStyle(
                                    fontSize: 13,
                                    color: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.color))))
                        .toList(),
                    onChanged: (val) {
                      if (val != null && val != status) {
                        if (val == 'ملغي') {
                          _showCancellationDialog(order['id']);
                        } else {
                          _updateOrderStatus(order['id'], val);
                        }
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value,
      {bool isBold = false, Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: valueColor ?? Colors.grey[600]),
          const SizedBox(width: 10),
          Text('$label: ', style: TextStyle(color: Colors.grey[600])),
          Expanded(
              child: Text(value,
                  style: TextStyle(
                    fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
                    color: valueColor,
                  ))),
        ],
      ),
    );
  }
}
