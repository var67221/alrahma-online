import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import '../../providers/app_config_provider.dart';

class AdminSupportPage extends StatefulWidget {
  const AdminSupportPage({super.key});

  @override
  State<AdminSupportPage> createState() => _AdminSupportPageState();
}

class _AdminSupportPageState extends State<AdminSupportPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> _tickets = [];
  bool _isLoading = true;
  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _filterByTab(_tabController.index);
      }
    });
    _loadTickets();
  }

  void _filterByTab(int index) {
    switch (index) {
      case 0:
        _selectedFilter = 'all';
        break;
      case 1:
        _selectedFilter = 'open';
        break;
      case 2:
        _selectedFilter = 'in_progress';
        break;
      case 3:
        _selectedFilter = 'resolved';
        break;
    }
    _loadTickets();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadTickets() async {
    setState(() => _isLoading = true);
    try {
      var query = Supabase.instance.client
          .from('support_tickets')
          .select('*, ticket_replies(*)');

      if (_selectedFilter != 'all') {
        query = query.eq('status', _selectedFilter);
      }

      final response = await query.order('created_at', ascending: false);

      setState(() {
        _tickets = List<Map<String, dynamic>>.from(response);
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في تحميل التذاكر: $e')),
        );
      }
    }
  }

  Future<void> _updateTicketStatus(
      Map<String, dynamic> ticket, String newStatus) async {
    try {
      await Supabase.instance.client.from('support_tickets').update({
        'status': newStatus,
        'updated_at': DateTime.now().toIso8601String()
      }).eq('id', ticket['id']);

      _loadTickets();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم تحديث الحالة إلى ${_getStatusText(newStatus)}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e')),
        );
      }
    }
  }

  void _openTicketDetails(Map<String, dynamic> ticket) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminTicketDetailsPage(
          ticket: ticket,
          onUpdate: _loadTickets,
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'open':
        return Colors.blue;
      case 'in_progress':
        return Colors.orange;
      case 'resolved':
        return Colors.green;
      case 'closed':
        return Colors.grey;
      default:
        return Colors.blue;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'open':
        return 'مفتوحة';
      case 'in_progress':
        return 'قيد المعالجة';
      case 'resolved':
        return 'تم الحل';
      case 'closed':
        return 'مغلقة';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = Provider.of<AppConfigProvider>(context);
    final primaryColor = config.parseColor(config.settings['primary_color']);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'إدارة الدعم الفني',
          style: GoogleFonts.tajawal(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelStyle: GoogleFonts.tajawal(fontWeight: FontWeight.bold),
          tabs: [
            Tab(
              child: Row(
                children: [
                  const Icon(Icons.all_inbox),
                  const SizedBox(width: 8),
                  const Text('الكل'),
                  const SizedBox(width: 4),
                  _buildBadge(_tickets.length, Colors.grey),
                ],
              ),
            ),
            Tab(
              child: Row(
                children: [
                  const Icon(Icons.fiber_new),
                  const SizedBox(width: 8),
                  const Text('جديدة'),
                  const SizedBox(width: 4),
                  _buildBadge(
                    _tickets.where((t) => t['status'] == 'open').length,
                    Colors.blue,
                  ),
                ],
              ),
            ),
            const Tab(
              child: Row(
                children: [
                  Icon(Icons.pending_actions),
                  SizedBox(width: 8),
                  Text('قيد المعالجة'),
                ],
              ),
            ),
            const Tab(
              child: Row(
                children: [
                  Icon(Icons.check_circle_outline),
                  SizedBox(width: 8),
                  Text('تم الحل'),
                ],
              ),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _tickets.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadTickets,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _tickets.length,
                    itemBuilder: (context, index) {
                      final ticket = _tickets[index];
                      return _buildTicketCard(ticket, primaryColor);
                    },
                  ),
                ),
    );
  }

  Widget _buildBadge(int count, Color color) {
    if (count == 0) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$count',
        style: const TextStyle(color: Colors.white, fontSize: 12),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 80,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 20),
          Text(
            'لا توجد تذاكر',
            style: GoogleFonts.tajawal(
              fontSize: 20,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTicketCard(Map<String, dynamic> ticket, Color primaryColor) {
    final createdAt = DateTime.parse(ticket['created_at']);
    final formattedDate = DateFormat('yyyy/MM/dd - HH:mm').format(createdAt);
    final repliesCount = (ticket['ticket_replies'] as List?)?.length ?? 0;
    final userId = ticket['user_id']?.toString() ?? '';
    final userName =
        userId.isNotEmpty ? 'مستخدم #${userId.substring(0, 8)}' : 'مستخدم';
    final status = ticket['status'] ?? 'open';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      elevation: 2,
      child: InkWell(
        onTap: () => _openTicketDetails(ticket),
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ticket['subject'],
                          style: GoogleFonts.tajawal(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.person_outline,
                                size: 14, color: Colors.grey[500]),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                userName,
                                style: GoogleFonts.tajawal(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) => _updateTicketStatus(ticket, value),
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'open',
                        child: Row(
                          children: [
                            Icon(Icons.fiber_new,
                                color: _getStatusColor('open')),
                            const SizedBox(width: 8),
                            const Text('مفتوحة'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'in_progress',
                        child: Row(
                          children: [
                            Icon(Icons.pending_actions,
                                color: _getStatusColor('in_progress')),
                            const SizedBox(width: 8),
                            const Text('قيد المعالجة'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'resolved',
                        child: Row(
                          children: [
                            Icon(Icons.check_circle,
                                color: _getStatusColor('resolved')),
                            const SizedBox(width: 8),
                            const Text('تم الحل'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'closed',
                        child: Row(
                          children: [
                            Icon(Icons.close, color: _getStatusColor('closed')),
                            const SizedBox(width: 8),
                            const Text('مغلقة'),
                          ],
                        ),
                      ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getStatusColor(status).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _getStatusText(status),
                            style: GoogleFonts.tajawal(
                              fontSize: 12,
                              color: _getStatusColor(status),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Icon(Icons.arrow_drop_down,
                              color: _getStatusColor(status), size: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Message preview
              Text(
                ticket['message'],
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.tajawal(color: Colors.grey[600]),
              ),

              const SizedBox(height: 12),

              // Footer
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.access_time,
                          size: 14, color: Colors.grey[400]),
                      const SizedBox(width: 4),
                      Text(
                        formattedDate,
                        style: GoogleFonts.tajawal(
                          fontSize: 12,
                          color: Colors.grey[400],
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Icon(Icons.chat_bubble_outline,
                          size: 14, color: primaryColor),
                      const SizedBox(width: 4),
                      Text(
                        '$repliesCount رد',
                        style: GoogleFonts.tajawal(
                          fontSize: 12,
                          color: primaryColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================
// صفحة تفاصيل التذكرة للأدمن
// =====================================================
class AdminTicketDetailsPage extends StatefulWidget {
  final Map<String, dynamic> ticket;
  final VoidCallback onUpdate;

  const AdminTicketDetailsPage({
    super.key,
    required this.ticket,
    required this.onUpdate,
  });

  @override
  State<AdminTicketDetailsPage> createState() => _AdminTicketDetailsPageState();
}

class _AdminTicketDetailsPageState extends State<AdminTicketDetailsPage> {
  final _replyController = TextEditingController();
  List<Map<String, dynamic>> _replies = [];
  bool _isLoading = true;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _loadReplies();
  }

  Future<void> _loadReplies() async {
    setState(() => _isLoading = true);
    try {
      final response = await Supabase.instance.client
          .from('ticket_replies')
          .select()
          .eq('ticket_id', widget.ticket['id'])
          .order('created_at', ascending: true);

      setState(() {
        _replies = List<Map<String, dynamic>>.from(response);
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _sendReply() async {
    if (_replyController.text.isEmpty) return;

    setState(() => _isSending = true);
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      await Supabase.instance.client.from('ticket_replies').insert({
        'ticket_id': widget.ticket['id'],
        'user_id': user.id,
        'message': _replyController.text,
        'is_admin': true, // هذا الرد من الأدمن
      });

      // تحديث حالة التذكرة إلى "قيد المعالجة" إذا كانت جديدة
      if (widget.ticket['status'] == 'open') {
        await Supabase.instance.client
            .from('support_tickets')
            .update({'status': 'in_progress'}).eq('id', widget.ticket['id']);
      }

      _replyController.clear();
      _loadReplies();
      widget.onUpdate();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e')),
        );
      }
    } finally {
      setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = Provider.of<AppConfigProvider>(context);
    final primaryColor = config.parseColor(config.settings['primary_color']);
    final userId = widget.ticket['user_id']?.toString() ?? '';
    final userName =
        userId.isNotEmpty ? 'مستخدم #${userId.substring(0, 8)}' : 'مستخدم';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.ticket['subject'],
              style: GoogleFonts.tajawal(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Text(
              userName,
              style: GoogleFonts.tajawal(
                fontSize: 12,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // الرسالة الأصلية
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'رسالة العميل:',
                      style: GoogleFonts.tajawal(
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    Text(
                      DateFormat('yyyy/MM/dd - HH:mm').format(
                        DateTime.parse(widget.ticket['created_at']),
                      ),
                      style: GoogleFonts.tajawal(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  widget.ticket['message'],
                  style: GoogleFonts.tajawal(),
                ),
              ],
            ),
          ),

          // الردود
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _replies.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.chat_bubble_outline,
                                size: 60, color: Colors.grey[300]),
                            const SizedBox(height: 10),
                            Text(
                              'لم يتم الرد بعد',
                              style: GoogleFonts.tajawal(color: Colors.grey),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _replies.length,
                        itemBuilder: (context, index) {
                          final reply = _replies[index];
                          return _buildReplyBubble(reply, primaryColor);
                        },
                      ),
          ),

          // حقل الرد
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _replyController,
                    decoration: InputDecoration(
                      hintText: 'اكتب رداً للعميل...',
                      hintStyle: GoogleFonts.tajawal(),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.grey.withValues(alpha: 0.1),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                    ),
                    maxLines: null,
                  ),
                ),
                const SizedBox(width: 10),
                CircleAvatar(
                  backgroundColor: primaryColor,
                  radius: 24,
                  child: _isSending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : IconButton(
                          icon: const Icon(Icons.send, color: Colors.white),
                          onPressed: _sendReply,
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReplyBubble(Map<String, dynamic> reply, Color primaryColor) {
    final isAdmin = reply['is_admin'] == true;
    final createdAt = DateTime.parse(reply['created_at']);
    final formattedTime = DateFormat('HH:mm - MM/dd').format(createdAt);

    return Align(
      alignment: isAdmin ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isAdmin ? primaryColor : Colors.grey[200],
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isAdmin ? Icons.support_agent : Icons.person,
                  size: 14,
                  color: isAdmin ? Colors.white70 : Colors.grey[600],
                ),
                const SizedBox(width: 4),
                Text(
                  isAdmin ? 'أنت (الدعم)' : 'العميل',
                  style: GoogleFonts.tajawal(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isAdmin ? Colors.white70 : Colors.grey[600],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              reply['message'],
              style: GoogleFonts.tajawal(
                color: isAdmin ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              formattedTime,
              style: GoogleFonts.tajawal(
                fontSize: 10,
                color: isAdmin ? Colors.white60 : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
