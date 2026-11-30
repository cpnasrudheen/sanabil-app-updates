import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../main.dart'; // ഗ്ലോബൽ currentAdminIndex ലഭിക്കുന്നതിനായുള്ള ഇംപോർട്ട്
import '../widgets/premium_ui.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
// ============================================================
// COLORS
// ============================================================

// ആനിമേഷൻ ടെക്സ്ചർ തെളിഞ്ഞു കാണാൻ കാർഡുകൾ അല്പം ട്രാൻസ്ലൂസന്റ് ആക്കി
  static const Color cardColor = Color(0xF7FFFFFF);
  static const Color fieldColor = Color(0xFFFFFFFF);
  static const Color borderColor = Color(0x3326AFC0);

  static const Color cyan = Color(0xFF08AEBB);
  static const Color white = Color(0xFF10233F);
  static const Color muted = Color(0xFF52677C);

  final TextEditingController searchController = TextEditingController();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

// ============================================================
// NAVIGATION (SINGLE PAGE INDEX CONTROL)
// ============================================================

  void _navigateToTab(int index) {
    currentAdminIndex.value = index;
  }

// ============================================================
// NOTIFICATION DIALOG
// ============================================================

  void _showNotificationsDialog(
    BuildContext context,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> orders,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFD7EAF0)),
          ),
          title: Row(
            children: [
              const Icon(Icons.notifications_active_outlined,
                  color: cyan, size: 24),
              const SizedBox(width: 10),
              const Text(
                'New Book Orders',
                style: TextStyle(
                    color: Color(0xFF10233F),
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: cyan.withAlpha(30),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cyan.withAlpha(100)),
                ),
                child: Text(
                  '${orders.length} New',
                  style: const TextStyle(
                      color: cyan, fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: orders.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 30),
                    child: Center(
                      child: Text(
                        'പുതിയ ഓർഡറുകൾ ഒന്നും വന്നിട്ടില്ല!',
                        style: TextStyle(color: muted, fontSize: 14),
                      ),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: orders.length > 5 ? 5 : orders.length,
                    separatorBuilder: (_, __) =>
                        const Divider(color: Color(0xFFD8EAF0), height: 1),
                    itemBuilder: (context, index) {
                      final data = orders[index].data();
                      final customer =
                          (data['customerName'] ?? 'Customer').toString();
                      final orderId =
                          (data['orderNumber'] ?? orders[index].id).toString();
                      final amount = data['totalAmount']?.toString() ?? '0';

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            vertical: 6, horizontal: 8),
                        leading: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: cyan.withAlpha(25),
                            border: Border.all(color: cyan.withAlpha(80)),
                          ),
                          child: const Icon(Icons.shopping_bag_outlined,
                              color: cyan, size: 20),
                        ),
                        title: Text(
                          customer,
                          style: const TextStyle(
                              color: white,
                              fontWeight: FontWeight.w600,
                              fontSize: 15),
                        ),
                        subtitle: Text(
                          'Order ID: $orderId',
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                        trailing: Text(
                          '₹$amount',
                          style: const TextStyle(
                              color: cyan,
                              fontWeight: FontWeight.bold,
                              fontSize: 15),
                        ),
                        onTap: () {
                          Navigator.pop(dialogContext);
                          _navigateToTab(3); // Book Orders ടാബിലേക്ക് (Index 3)
                        },
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close', style: TextStyle(color: muted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: cyan,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () {
                Navigator.pop(dialogContext);
                _navigateToTab(3); // Book Orders ടാബിലേക്ക് (Index 3)
              },
              child: const Text('View All Orders',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

// ============================================================
// MAIN BUILD
// ============================================================

  String _money(double v) =>
      '₹${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2)}';

  DateTime? _readDate(Map<String, dynamic> d) {
    for (final k in ['createdAt', 'date', 'billDate', 'updatedAt']) {
      final v = d[k];
      if (v is Timestamp) return v.toDate();
      if (v is DateTime) return v;
      if (v is String) {
        final p = DateTime.tryParse(v);
        if (p != null) return p;
      }
    }
    return null;
  }

  double _readAmount(Map<String, dynamic> d, List<String> keys) {
    for (final k in keys) {
      final v = d[k];
      if (v is num) return v.toDouble();
      if (v is String) {
        final p =
            double.tryParse(v.replaceAll(',', '').replaceAll('₹', '').trim());
        if (p != null) return p;
      }
    }
    return 0;
  }

  _Finance _calcFinance(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> invoices,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> expenses,
  ) {
    final now = DateTime.now();
    double todaySales = 0, totalSales = 0, monthRevenue = 0, monthExpense = 0;
    int todayInvoices = 0, monthInvoices = 0;

    for (final doc in invoices) {
      final d = doc.data();
      final st = (d['status'] ?? '').toString().toLowerCase();
      if (st == 'cancelled' || st == 'canceled' || st == 'refunded') continue;
      final amt =
          _readAmount(d, ['grandTotal', 'totalAmount', 'total', 'amount']);
      final dt = _readDate(d);
      totalSales += amt;
      if (dt == null) continue;
      if (dt.year == now.year && dt.month == now.month) {
        monthRevenue += amt;
        monthInvoices++;
        if (dt.day == now.day) {
          todaySales += amt;
          todayInvoices++;
        }
      }
    }

    for (final doc in expenses) {
      final d = doc.data();
      if (d['type'] != 'expense' || d['unit'] != 'sanabil') continue;
      final dt = _readDate(d);
      if (dt != null && dt.year == now.year && dt.month == now.month) {
        monthExpense +=
            _readAmount(d, ['amount', 'totalAmount', 'expenseAmount', 'total']);
      }
    }

    return _Finance(
      todaySales: todaySales,
      todayInvoices: todayInvoices,
      totalSales: totalSales,
      monthRevenue: monthRevenue,
      monthInvoices: monthInvoices,
      monthExpense: monthExpense,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('books').snapshots(),
            builder: (context, booksSnapshot) {
              final books = booksSnapshot.data?.docs ?? [];
              final int totalBooks = books.length;

              final int lowStockCount = books.where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final int stock = (data['stock'] as num?)?.toInt() ?? 0;
                return stock <= 5;
              }).length;

              final Set<String> categories = books
                  .map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return (data['category'] ?? '').toString().trim();
                  })
                  .where((category) => category.isNotEmpty)
                  .toSet();

              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('invoices')
                    .snapshots(),
                builder: (context, invSnap) {
                  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('account_entries')
                        .snapshots(),
                    builder: (context, expSnap) {
                      final fin = _calcFinance(
                        invSnap.data?.docs ?? [],
                        expSnap.data?.docs ?? [],
                      );
                      return LayoutBuilder(
                        builder: (context, constraints) {
                          final bool compact = constraints.maxWidth < 1000;

                          return _buildMainContent(
                            totalBooks: totalBooks,
                            lowStockCount: lowStockCount,
                            categoryCount: categories.length,
                            compact: compact,
                            fin: fin,
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

// ============================================================
// MAIN CONTENT
// ============================================================

  // ------------------------------------------------------------
  // Light glass panel used by top bar, hero, quick actions, overview
  // ------------------------------------------------------------
  Widget _glass({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(20),
    double radius = 22,
    Color? border,
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xF2FFFFFF), Color(0xE6F0FAFB)],
        ),
        border: Border.all(color: border ?? borderColor),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F0AA6B2),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildMainContent({
    required int totalBooks,
    required int lowStockCount,
    required int categoryCount,
    required bool compact,
    required _Finance fin,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = MediaQuery.sizeOf(context).width < 600;
        return PremiumPageEntry(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(narrow ? 12 : (compact ? 18 : 26)),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: constraints.maxWidth,
                minHeight: constraints.maxHeight,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopBar(compact),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Icon(Icons.home_rounded, color: cyan, size: compact ? 34 : 46),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Dashboard',
                              style: TextStyle(
                                color: white,
                                fontSize: compact ? 28 : 38,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'Welcome back, ',
                                    style: TextStyle(
                                      color: white.withValues(alpha: 0.85),
                                      fontSize: compact ? 15 : 18,
                                    ),
                                  ),
                                  TextSpan(
                                    text: 'Admin',
                                    style: TextStyle(
                                      color: cyan,
                                      fontSize: compact ? 15 : 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _buildStatCards(
                    totalBooks: totalBooks,
                    lowStockCount: lowStockCount,
                    compact: compact,
                    fin: fin,
                  ),
                  const SizedBox(height: 22),
                  _buildHeroAndQuickActions(compact),
                  const SizedBox(height: 22),
                  _buildSystemOverview(
                    categoryCount: categoryCount,
                    compact: compact,
                    fin: fin,
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ------------------------------------------------------------
  // TOP BAR
  // ------------------------------------------------------------
  Widget _buildTopBar(bool compact) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final veryNarrow = screenWidth < 420;

    Widget searchField() => Container(
          height: 52,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: cyan.withValues(alpha: 0.30)),
            boxShadow: const [
              BoxShadow(color: Color(0x140AA6B2), blurRadius: 14, offset: Offset(0, 6)),
            ],
          ),
          child: TextField(
            controller: searchController,
            style: const TextStyle(color: white),
            decoration: const InputDecoration(
              hintText: 'Search books, authors or ISBN...',
              hintStyle: TextStyle(color: muted, fontSize: 13),
              prefixIcon: Icon(Icons.search_rounded, color: white),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        );

    Widget notificationButton() {
      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('book_orders')
            .where('status', isEqualTo: 'new')
            .snapshots(),
        builder: (context, snapshot) {
          final orders = snapshot.data?.docs ?? [];
          final unreadCount = orders.length;
          return InkWell(
            onTap: () => _showNotificationsDialog(context, orders),
            borderRadius: BorderRadius.circular(25),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                SizedBox(
                  width: 46,
                  height: 46,
                  child: Icon(
                    unreadCount > 0
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                    color: cyan,
                    size: 28,
                  ),
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: 2,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      constraints: const BoxConstraints(minWidth: 19, minHeight: 19),
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF14B8C8),
                      ),
                      child: Text(
                        '$unreadCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      );
    }

    Widget profile() {
      final showName = !compact && screenWidth >= 1100;
      return PopupMenuButton<int>(
        tooltip: 'Account',
        onSelected: _navigateToTab,
        color: Colors.white,
        itemBuilder: (context) => const [
          PopupMenuItem(value: 6, child: Text('Settings', style: TextStyle(color: white))),
          PopupMenuItem(value: 5, child: Text('Reports', style: TextStyle(color: white))),
          PopupMenuItem(value: 8, child: Text('Accounts', style: TextStyle(color: white))),
        ],
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color(0xFF19D9CF), Color(0xFF0AA6B2)],
                ),
              ),
              child: const Icon(Icons.person_rounded, color: Colors.white, size: 26),
            ),
            if (showName) ...[
              const SizedBox(width: 10),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Admin', style: TextStyle(color: white, fontSize: 15, fontWeight: FontWeight.w800)),
                  Text('Administrator', style: TextStyle(color: muted, fontSize: 12)),
                ],
              ),
            ],
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down_rounded, color: white),
          ],
        ),
      );
    }

    return _glass(
      padding: EdgeInsets.symmetric(horizontal: veryNarrow ? 10 : 14, vertical: 10),
      radius: 30,
      child: Column(
        children: [
          Row(
            children: [
              if (compact) ...[
                const PremiumAnimatedLogo(size: 40, glow: true),
                const SizedBox(width: 10),
              ],
              if (!veryNarrow)
                Expanded(child: searchField())
              else
                const Expanded(
                  child: Text(
                    'MARKAZ SANABILUL ULOOM',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: white, fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ),
              const SizedBox(width: 12),
              notificationButton(),
              if (!veryNarrow) ...[
                const SizedBox(width: 12),
                Container(width: 1, height: 34, color: borderColor),
                const SizedBox(width: 14),
                profile(),
              ],
            ],
          ),
          if (veryNarrow) ...[
            const SizedBox(height: 10),
            searchField(),
          ],
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // STAT CARDS (pastel)
  // ------------------------------------------------------------
  Widget _buildStatCards({
    required int totalBooks,
    required int lowStockCount,
    required bool compact,
    required _Finance fin,
  }) {
    final cards = [
      _statCard(
        icon: Icons.menu_book_rounded,
        mark: Icons.auto_stories_rounded,
        title: 'Total Books',
        value: '$totalBooks',
        subtitle: 'Available in system',
        c1: const Color(0xFFDDF7FA),
        c2: const Color(0xFFBDEBF2),
        accent: const Color(0xFF14B8C8),
        dark: const Color(0xFF0A8FA8),
      ),
      _statCard(
        icon: Icons.inventory_2_rounded,
        mark: Icons.inventory_2_rounded,
        title: 'Stock Status',
        value: '$lowStockCount',
        subtitle: 'Low stock items',
        c1: const Color(0xFFDFF9EA),
        c2: const Color(0xFFBFEFD2),
        accent: const Color(0xFF22C77A),
        dark: const Color(0xFF12A060),
      ),
      _statCard(
        icon: Icons.shopping_cart_outlined,
        mark: Icons.shopping_bag_rounded,
        title: "Today's Sales",
        value: _money(fin.todaySales),
        subtitle: '${fin.todayInvoices} Invoices',
        c1: const Color(0xFFF0E4FC),
        c2: const Color(0xFFDCC6F6),
        accent: const Color(0xFFA44DE8),
        dark: const Color(0xFF7B2CC8),
      ),
      _statCard(
        icon: Icons.trending_up_rounded,
        mark: Icons.bar_chart_rounded,
        title: 'Total Sales',
        value: _money(fin.totalSales),
        subtitle: 'All time sales',
        c1: const Color(0xFFFFF3D9),
        c2: const Color(0xFFFFE2AE),
        accent: const Color(0xFFF5A623),
        dark: const Color(0xFFE0861A),
      ),
    ];

    if (compact) {
      return Column(
        children: [
          Row(children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 10),
            Expanded(child: cards[1]),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: cards[2]),
            const SizedBox(width: 10),
            Expanded(child: cards[3]),
          ]),
        ],
      );
    }

    return Row(
      children: [
        for (var i = 0; i < cards.length; i++) ...[
          if (i > 0) const SizedBox(width: 18),
          Expanded(child: cards[i]),
        ],
      ],
    );
  }

  Widget _statCard({
    required IconData icon,
    required IconData mark,
    required String title,
    required String value,
    required String subtitle,
    required Color c1,
    required Color c2,
    required Color accent,
    required Color dark,
  }) {
    final narrow = MediaQuery.sizeOf(context).width < 600;
    return Container(
      constraints: BoxConstraints(minHeight: narrow ? 118 : 130),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c1, c2],
        ),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.18),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            Positioned(
              right: -6,
              bottom: -12,
              child: Icon(
                mark,
                size: narrow ? 72 : 104,
                color: accent.withValues(alpha: 0.28),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(narrow ? 12 : 18),
              child: Row(
                children: [
                  Container(
                    width: narrow ? 42 : 58,
                    height: narrow ? 42 : 58,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [accent, dark],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.40),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(icon, color: Colors.white, size: narrow ? 21 : 29),
                  ),
                  SizedBox(width: narrow ? 8 : 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: white,
                            fontSize: narrow ? 11 : 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            value,
                            maxLines: 1,
                            style: TextStyle(
                              color: white,
                              fontSize: narrow ? 22 : 30,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: white.withValues(alpha: 0.65),
                            fontSize: narrow ? 10 : 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // HERO + QUICK ACTIONS
  // ------------------------------------------------------------
  Widget _buildHeroAndQuickActions(bool compact) {
    if (compact) {
      return Column(
        children: [
          _buildHeroBanner(compact: true),
          const SizedBox(height: 18),
          _buildQuickActions(compact: true),
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 7, child: _buildHeroBanner(compact: false)),
          const SizedBox(width: 20),
          Expanded(flex: 3, child: _buildQuickActions(compact: false)),
        ],
      ),
    );
  }

  Widget _buildHeroBanner({required bool compact}) {
    return _glass(
      padding: EdgeInsets.zero,
      radius: 24,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _HeroWavePainter()),
              ),
            ),
            Container(
              constraints: BoxConstraints(minHeight: compact ? 300 : 350),
              padding: EdgeInsets.all(compact ? 24 : 36),
              child: Row(
                children: [
                  if (!compact) ...[
                    Expanded(
                      flex: 4,
                      child: Center(
                        child: ShaderMask(
                          blendMode: BlendMode.srcIn,
                          shaderCallback: (r) => const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF19D9CF), Color(0xFF0A7FA6)],
                          ).createShader(r),
                          child: const Icon(Icons.menu_book_rounded, size: 180),
                        ),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 210,
                      margin: const EdgeInsets.symmetric(horizontal: 28),
                      color: cyan.withValues(alpha: 0.45),
                    ),
                  ],
                  Expanded(
                    flex: 6,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MARKAZ SANABILUL ULOOM',
                          style: TextStyle(
                            color: white,
                            fontSize: compact ? 22 : 30,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Book Billing Software',
                          style: TextStyle(
                            color: cyan,
                            fontSize: compact ? 22 : 32,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: 70,
                          height: 3,
                          decoration: BoxDecoration(
                            color: cyan,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Manage your books, billing, customers and reports in one place with ease and efficiency.',
                          style: TextStyle(
                            color: white.withValues(alpha: 0.8),
                            fontSize: compact ? 14 : 17,
                            height: 1.55,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(40),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0AA6B2), Color(0xFF19D9CF)],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: cyan.withValues(alpha: 0.40),
                                blurRadius: 22,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: () => _navigateToTab(1),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 17),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.rocket_launch_rounded, size: 20),
                                SizedBox(width: 10),
                                Text(
                                  'Get Started',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                                ),
                                SizedBox(width: 8),
                                Icon(Icons.arrow_forward_ios_rounded, size: 15),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions({required bool compact}) {
    return _glass(
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bolt_rounded, color: cyan, size: 28),
              const SizedBox(width: 8),
              const Text(
                'Quick Actions',
                style: TextStyle(color: white, fontSize: 20, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _quickActionCard(
            icon: Icons.menu_book_rounded,
            title: 'Books',
            subtitle: 'Manage your books and stock',
            color: const Color(0xFF0AA6B2),
            tint: const Color(0xFFD6F4F8),
            edge: const Color(0xFF9ADFE8),
            onTap: () => _navigateToTab(1),
          ),
          const SizedBox(height: 12),
          _quickActionCard(
            icon: Icons.note_add_rounded,
            title: 'Billing',
            subtitle: 'Create new bill and invoices',
            color: const Color(0xFF8E3FD6),
            tint: const Color(0xFFEADFFB),
            edge: const Color(0xFFD0B5F3),
            onTap: () => _navigateToTab(2),
          ),
          const SizedBox(height: 12),
          _quickActionCard(
            icon: Icons.account_balance_wallet_rounded,
            title: 'Accounts',
            subtitle: 'Income, expenses and ledger',
            color: const Color(0xFFE0861A),
            tint: const Color(0xFFFFF1D2),
            edge: const Color(0xFFF3D391),
            onTap: () => _navigateToTab(8),
          ),
        ],
      ),
    );
  }

  Widget _quickActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required Color tint,
    required Color edge,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: tint,
            border: Border.all(color: edge),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [color.withValues(alpha: 0.85), color],
                  ),
                ),
                child: Icon(icon, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: white, fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: muted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: white),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // SYSTEM OVERVIEW
  // ------------------------------------------------------------
  Widget _buildSystemOverview({
    required int categoryCount,
    required bool compact,
    required _Finance fin,
  }) {
    final items = [
      _overviewItem(
        icon: Icons.layers_rounded,
        title: 'Total Categories',
        value: '$categoryCount',
        subtitle: 'Book Categories',
        color: const Color(0xFF1E8CF0),
      ),
      _overviewItem(
        icon: Icons.people_alt_rounded,
        title: 'Total Customers',
        value: '0',
        subtitle: 'Registered Customers',
        color: const Color(0xFF22C77A),
      ),
      _overviewItem(
        icon: Icons.receipt_long_rounded,
        title: 'Total Invoices',
        value: '${fin.monthInvoices}',
        subtitle: 'This Month',
        color: const Color(0xFFF5A623),
      ),
      _overviewItem(
        icon: Icons.currency_rupee_rounded,
        title: 'Total Revenue',
        value: _money(fin.monthRevenue),
        subtitle: 'This Month',
        color: const Color(0xFF9B3FE0),
      ),
      _overviewItem(
        icon: Icons.storefront_rounded,
        title: 'Shop Expenses',
        value: _money(fin.monthExpense),
        subtitle: 'This Month',
        color: const Color(0xFFEF476F),
      ),
    ];

    return _glass(
      radius: 24,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.layers_rounded, color: cyan, size: 26),
              const SizedBox(width: 10),
              const Text(
                'System Overview',
                style: TextStyle(color: white, fontSize: 20, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 22),
          if (compact)
            Column(
              children: [
                Row(children: [
                  Expanded(child: items[0]),
                  const SizedBox(width: 12),
                  Expanded(child: items[1]),
                ]),
                const SizedBox(height: 18),
                Row(children: [
                  Expanded(child: items[2]),
                  const SizedBox(width: 12),
                  Expanded(child: items[3]),
                ]),
                const SizedBox(height: 18),
                Row(children: [
                  Expanded(child: items[4]),
                  const SizedBox(width: 12),
                  const Expanded(child: SizedBox()),
                ]),
              ],
            )
          else
            Row(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) _verticalDivider(),
                  Expanded(child: items[i]),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _overviewItem({
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
    required Color color,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color.withValues(alpha: 0.80), color],
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.35),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 28),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: white, fontSize: 12.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value, style: const TextStyle(color: white, fontSize: 24, fontWeight: FontWeight.w900)),
              ),
              const SizedBox(height: 2),
              Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: muted, fontSize: 10.5)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 1,
      height: 70,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: borderColor,
    );
  }
}

/// Soft aqua waves inside the hero banner (light theme).
class _HeroWavePainter extends CustomPainter {
  const _HeroWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;

    Paint fill(List<Color> c) => Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: c,
      ).createShader(rect);

    // top-left wave
    final p1 = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.45, 0)
      ..cubicTo(w * 0.30, h * 0.04, w * 0.12, h * 0.10, 0, h * 0.30)
      ..close();
    canvas.drawPath(p1, fill(const [Color(0x5519D9CF), Color(0x1A19D9CF)]));

    // bottom-left wave (under the book)
    final p2 = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.78)
      ..cubicTo(w * 0.18, h * 0.70, w * 0.34, h * 0.92, w * 0.50, h * 0.84)
      ..cubicTo(w * 0.60, h * 0.80, w * 0.66, h * 0.90, w * 0.70, h)
      ..close();
    canvas.drawPath(p2, fill(const [Color(0x4014B8C8), Color(0x1A19D9CF)]));

    // bottom-right wave
    final p3 = Path()
      ..moveTo(w * 0.62, h)
      ..cubicTo(w * 0.78, h * 0.86, w * 0.90, h * 0.84, w, h * 0.74)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(p3, fill(const [Color(0x3314B8C8), Color(0x1A19D9CF)]));
  }

  @override
  bool shouldRepaint(covariant _HeroWavePainter old) => false;
}

class _Finance {
  final double todaySales;
  final int todayInvoices;
  final double totalSales;
  final double monthRevenue;
  final int monthInvoices;
  final double monthExpense;

  const _Finance({
    required this.todaySales,
    required this.todayInvoices,
    required this.totalSales,
    required this.monthRevenue,
    required this.monthInvoices,
    required this.monthExpense,
  });
}
