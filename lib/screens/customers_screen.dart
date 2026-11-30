import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../main.dart'; // ഗ്ലോബൽ currentAdminIndex ലഭിക്കുന്നതിനായുള്ള ഇംപോർട്ട്
import '../widgets/premium_ui.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  static const Color bgColor = Color(0xFFF5FAFC);
  static const Color cardColor = Color(0xFFFFFFFF);
  static const Color borderColor = Color(0xFFD8EAF0);
  static const Color cyan = Color(0xFF08AEBB);
  static const Color white = Color(0xFF10233F);
  static const Color muted = Color(0xFF607589);

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Padding(
          padding:
              EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 12 : 24),
          child: PremiumPageEntry(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 18),
                _buildSearchBar(),
                const SizedBox(height: 18),
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('book_orders')
                        .orderBy('createdAt', descending: true)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return _messagePanel(
                          Icons.cloud_off_rounded,
                          'Could not load customers',
                          'Check Firestore access and the book_orders collection.',
                        );
                      }
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(color: cyan),
                        );
                      }

                      final Map<String, Map<String, dynamic>> customers = {};
                      for (final doc in snapshot.data?.docs ?? []) {
                        final data = doc.data();
                        final phone = (data['phone'] ?? '').toString().trim();
                        final name =
                            (data['customerName'] ?? '').toString().trim();
                        if (phone.isEmpty && name.isEmpty) continue;
                        final key =
                            phone.isNotEmpty ? phone : name.toLowerCase();
                        final amount = _asDouble(data['totalAmount']);
                        if (!customers.containsKey(key)) {
                          customers[key] = {
                            'key': key,
                            'name': name.isEmpty ? 'Unnamed customer' : name,
                            'phone': phone,
                            'alternativePhone':
                                (data['alternativePhone'] ?? '').toString(),
                            'houseBuilding':
                                (data['houseBuilding'] ?? '').toString(),
                            'place': (data['place'] ?? '').toString(),
                            'postOffice': (data['postOffice'] ?? '').toString(),
                            'district': (data['district'] ?? '').toString(),
                            'state': (data['state'] ?? '').toString(),
                            'pinCode': (data['pinCode'] ?? '').toString(),
                            'orders': 0,
                            'totalSpent': 0.0,
                            'lastOrder': data['createdAt'],
                            'orderNumbers': <String>[],
                            'orderIds': <String>[],
                          };
                        }
                        final customer = customers[key]!;
                        customer['orders'] = (customer['orders'] as int) + 1;
                        customer['totalSpent'] =
                            (customer['totalSpent'] as double) + amount;
                        final orderNo =
                            (data['orderNumber'] ?? doc.id).toString();
                        (customer['orderNumbers'] as List<String>).add(orderNo);
                        (customer['orderIds'] as List<String>).add(doc.id);
                      }

                      final allCustomers = customers.values.toList()
                        ..sort((a, b) => (a['name'] as String)
                            .toLowerCase()
                            .compareTo((b['name'] as String).toLowerCase()));
                      final query = _searchQuery.trim().toLowerCase();
                      final filtered = allCustomers.where((customer) {
                        return query.isEmpty ||
                            (customer['name'] as String)
                                .toLowerCase()
                                .contains(query) ||
                            (customer['phone'] as String)
                                .toLowerCase()
                                .contains(query) ||
                            (customer['place'] as String)
                                .toLowerCase()
                                .contains(query) ||
                            (customer['district'] as String)
                                .toLowerCase()
                                .contains(query);
                      }).toList();

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final compact = constraints.maxWidth < 430;
                              if (compact) {
                                return Column(
                                  children: [
                                    _statCard(
                                        'TOTAL CUSTOMERS',
                                        '${allCustomers.length}',
                                        Icons.people_alt_rounded),
                                    const SizedBox(height: 10),
                                    _statCard(
                                        'TOTAL ORDERS',
                                        '${snapshot.data?.docs.length ?? 0}',
                                        Icons.receipt_long_rounded),
                                  ],
                                );
                              }
                              return Row(
                                children: [
                                  Expanded(
                                      child: _statCard(
                                          'TOTAL CUSTOMERS',
                                          '${allCustomers.length}',
                                          Icons.people_alt_rounded)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                      child: _statCard(
                                          'TOTAL ORDERS',
                                          '${snapshot.data?.docs.length ?? 0}',
                                          Icons.receipt_long_rounded)),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          Expanded(
                            child: filtered.isEmpty
                                ? _messagePanel(
                                    Icons.person_search_rounded,
                                    query.isEmpty
                                        ? 'No customers yet'
                                        : 'No matching customers',
                                    query.isEmpty
                                        ? 'Customers will appear here after they submit an order through the customer order page.'
                                        : 'Try searching with another name, phone number, or place.',
                                  )
                                : ListView.separated(
                                    itemCount: filtered.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 10),
                                    itemBuilder: (context, index) =>
                                        _customerTile(filtered[index]),
                                  ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  Widget _buildSearchBar() {
    return PremiumGlassCard(
      padding: EdgeInsets.symmetric(
          horizontal: MediaQuery.sizeOf(context).width < 600 ? 8 : 16,
          vertical: 4),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() => _searchQuery = value),
        style: const TextStyle(color: white),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: 'Search customer name, phone, or place...',
          hintStyle: const TextStyle(color: muted),
          prefixIcon: const Icon(Icons.search_rounded, color: cyan),
          suffixIcon: _searchQuery.isEmpty
              ? null
              : IconButton(
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                  icon: const Icon(Icons.close_rounded, color: muted),
                ),
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon) {
    return PremiumGlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
              color: cyan.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: cyan),
        ),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(
                  color: muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .8)),
          const SizedBox(height: 5),
          Text(value,
              style: const TextStyle(
                  color: white, fontSize: 24, fontWeight: FontWeight.w900)),
        ])),
      ]),
    );
  }

  Widget _customerTile(Map<String, dynamic> customer) {
    final location = [customer['place'], customer['district']]
        .where((v) => v != null && v.toString().trim().isNotEmpty)
        .join(', ');

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 520;
        final name = (customer['name'] as String).trim();
        final phone = (customer['phone'] as String).trim();
        final identity = Container(
          width: 46,
          height: 46,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [Color(0xFF08AEBB), Color(0xFF087A9A)],
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            name.isEmpty ? '?' : name[0].toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 19,
            ),
          ),
        );

        final details = Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name.isEmpty ? 'Unnamed customer' : name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  )),
              const SizedBox(height: 5),
              Text(phone.isEmpty ? 'No phone number' : phone,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: muted, fontSize: 12)),
              if (location.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(location,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: muted, fontSize: 11)),
              ],
            ],
          ),
        );

        final totals = Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${customer['orders']} order${customer['orders'] == 1 ? '' : 's'}',
              style: const TextStyle(
                color: cyan,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              '₹${(customer['totalSpent'] as double).toStringAsFixed(2)}',
              style: const TextStyle(
                color: white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        );

        return PremiumGlassCard(
          padding: EdgeInsets.all(compact ? 12 : 16),
          child: compact
              ? Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        identity,
                        const SizedBox(width: 11),
                        details,
                        const SizedBox(width: 6),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'View customer details',
                          onPressed: () => _showCustomerDetails(customer),
                          icon: const Icon(Icons.chevron_right_rounded,
                              color: cyan),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        totals,
                        const SizedBox(width: 8),
                        Flexible(
                          child: TextButton.icon(
                            onPressed: () => _showCustomerDetails(customer),
                            icon:
                                const Icon(Icons.visibility_outlined, size: 17),
                            label: const Text('View details'),
                            style: TextButton.styleFrom(foregroundColor: cyan),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Delete customer and associated orders',
                          onPressed: () => _confirmDeleteCustomer(customer),
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: Color(0xFFD83B45)),
                        ),
                      ],
                    ),
                  ],
                )
              : Row(
                  children: [
                    identity,
                    const SizedBox(width: 14),
                    details,
                    const SizedBox(width: 10),
                    totals,
                    IconButton(
                      tooltip: 'View customer details',
                      onPressed: () => _showCustomerDetails(customer),
                      icon:
                          const Icon(Icons.chevron_right_rounded, color: cyan),
                    ),
                    IconButton(
                      tooltip: 'Delete customer and associated orders',
                      onPressed: () => _confirmDeleteCustomer(customer),
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: Color(0xFFD83B45)),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _messagePanel(IconData icon, String title, String subtitle) {
    return Center(
        child: PremiumGlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
      child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: cyan),
              const SizedBox(height: 16),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: white, fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: muted, height: 1.5)),
            ],
          )),
    ));
  }

  Future<void> _confirmDeleteCustomer(
    Map<String, dynamic> customer,
  ) async {
    final name = (customer['name'] ?? 'Customer').toString();
    final phone = (customer['phone'] ?? '').toString();
    final orderIds = (customer['orderIds'] as List<dynamic>? ?? [])
        .map((id) => id.toString())
        .toList();

    if (orderIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No associated orders were found.')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Delete customer?',
            style: TextStyle(color: Color(0xFF10233F), fontWeight: FontWeight.w800)),
        content: Text(
          'This customer ($name${phone.isEmpty ? '' : ', $phone'}) has '
          '${orderIds.length} associated order(s). Deleting the customer '
          'will permanently delete those book orders. Separate bills and '
          'sales records will remain unchanged.',
          style: const TextStyle(color: Color(0xFF52677C), height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('DELETE CUSTOMER',
                style: TextStyle(color: Color(0xFFD83B45))),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      // Firestore batches allow up to 500 writes; use safe 450-write chunks.
      for (var start = 0; start < orderIds.length; start += 450) {
        final batch = FirebaseFirestore.instance.batch();
        for (final id in orderIds.skip(start).take(450)) {
          batch.delete(
            FirebaseFirestore.instance.collection('book_orders').doc(id),
          );
        }
        await batch.commit();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Customer $name and related orders deleted')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete customer: $error')),
      );
    }
  }

  void _showCustomerDetails(Map<String, dynamic> customer) {
    final address = [
      customer['houseBuilding'],
      customer['place'],
      customer['postOffice'],
      customer['district'],
      customer['state'],
      customer['pinCode'],
    ].where((v) => v != null && v.toString().trim().isNotEmpty).join(', ');
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: cardColor,
        title: Text(customer['name'] as String,
            style: const TextStyle(color: white, fontWeight: FontWeight.w800)),
        content: SizedBox(
            width: MediaQuery.sizeOf(dialogContext).width < 600
                ? double.maxFinite
                : 440,
            child: SingleChildScrollView(
                child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detailRow(
                    Icons.phone_rounded,
                    'Phone',
                    (customer['phone'] as String).isEmpty
                        ? 'Not provided'
                        : customer['phone'] as String),
                _detailRow(
                    Icons.phone_android_rounded,
                    'Alternative phone',
                    (customer['alternativePhone'] as String).isEmpty
                        ? 'Not provided'
                        : customer['alternativePhone'] as String),
                _detailRow(Icons.location_on_rounded, 'Address',
                    address.isEmpty ? 'Not provided' : address),
                _detailRow(Icons.shopping_bag_rounded, 'Orders',
                    '${customer['orders']}'),
                _detailRow(Icons.currency_rupee_rounded, 'Total order value',
                    '₹${(customer['totalSpent'] as double).toStringAsFixed(2)}'),
                const SizedBox(height: 8),
                const Text('Order numbers',
                    style: TextStyle(color: cyan, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text((customer['orderNumbers'] as List<String>).join(', '),
                    style: const TextStyle(color: white, height: 1.5)),
              ],
            ))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('CLOSE'))
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 13),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: cyan, size: 18),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(label, style: const TextStyle(color: muted, fontSize: 11)),
                const SizedBox(height: 3),
                Text(value,
                    style: const TextStyle(
                        color: white, fontSize: 13, height: 1.4)),
              ])),
        ]),
      );

  Widget _buildHeader() {
    final compact = MediaQuery.sizeOf(context).width < 600;
    return PremiumGlassCard(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 22,
        vertical: compact ? 12 : 14,
      ),
      child: const PremiumPageHeader(
        title: 'Customers',
        subtitle: 'View and manage registered customers',
        icon: Icons.people_alt_rounded,
      ),
    );
  }
}
