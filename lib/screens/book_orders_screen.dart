import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../main.dart'; // ഗ്ലോബൽ currentAdminIndex ലഭിക്കുന്നതിനായുള്ള ഇംപോർട്ട്
import '../widgets/premium_ui.dart';

enum _WhatsAppTarget { web, beta, desktop }

class BookOrdersScreen extends StatefulWidget {
  const BookOrdersScreen({super.key});

  @override
  State<BookOrdersScreen> createState() => _BookOrdersScreenState();
}

class _BookOrdersScreenState extends State<BookOrdersScreen> {
  static const Color darkBg = Color(0xFFF5FAFC);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color sidebarBg = Color(0xFFF2FAFC);
  static const Color borderBlue = Color(0xFFD8EAF0);
  static const Color cyan = Color(0xFF08AEBB);

  String selectedStatus = 'all';
  String searchText = '';

  final TextEditingController searchController = TextEditingController();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 650;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTopHeader(
                    'Book Orders', 'Manage and track customer book orders'),
                _buildFilterBar(),
                Expanded(child: _buildOrders()),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopHeader(String title, String subtitle) {
    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxWidth < 650;
      if (compact) {
        // Reflow the header information under the title on narrow windows;
        // keeping it in the trailing row caused a right-side overflow.
        return PremiumGlassCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF08AEBB), Color(0xFF35D5DF)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.shopping_bag_outlined,
                        color: Color(0xFF10233F), size: 24),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Color(0xFF10233F),
                                fontSize: 23,
                                fontWeight: FontWeight.w900)),
                        const SizedBox(height: 4),
                        Text(subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Color(0xFF607589), fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _headerInfoBox(
                    icon: Icons.shopping_bag_outlined,
                    title: 'Module',
                    value: 'Book Orders',
                    compact: true,
                  ),
                  _headerInfoBox(
                    icon: Icons.calendar_month_outlined,
                    title: 'Date',
                    value: DateTime.now().toString().substring(0, 10),
                    compact: true,
                  ),
                ],
              ),
            ],
          ),
        );
      }

      final info = Row(mainAxisSize: MainAxisSize.min, children: [
        _headerInfoBox(
          icon: Icons.shopping_bag_outlined,
          title: 'Module',
          value: 'Book Orders',
        ),
        const SizedBox(width: 8),
        _headerInfoBox(
          icon: Icons.calendar_month_outlined,
          title: 'Date',
          value: DateTime.now().toString().substring(0, 10),
        ),
      ]);
      return PremiumGlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        child: PremiumPageHeader(
          title: title,
          subtitle: subtitle,
          icon: Icons.shopping_bag_outlined,
          trailing: info,
        ),
      );
    });
  }

  Widget _headerInfoBox({
    required IconData icon,
    required String title,
    required String value,
    bool compact = false,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 18,
        vertical: compact ? 8 : 12,
      ),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: borderBlue,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: const Color(0xFF607589),
            size: 25,
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF607589),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  color: Color(0xFF10233F),
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return PremiumGlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Column(
        children: [
          TextField(
            controller: searchController,
            style: const TextStyle(color: Color(0xFF10233F)),
            onChanged: (value) {
              setState(() {
                searchText = value.trim().toLowerCase();
              });
            },
            decoration: InputDecoration(
              hintText: 'Search customer, phone or order number...',
              hintStyle: const TextStyle(color: Color(0xFF8296A8)),
              prefixIcon: const Icon(Icons.search, color: cyan),
              filled: true,
              fillColor: cardBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                _statusButton('all', 'All'),
                _statusButton('new', 'New'),
                _statusButton('accepted', 'Accepted'),
                _statusButton('completed', 'Completed'),
                _statusButton('cancelled', 'Cancelled'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusButton(String value, String title) {
    final bool selected = selectedStatus == value;

    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: ChoiceChip(
        label: Text(title),
        selected: selected,
        onSelected: (_) {
          setState(() {
            selectedStatus = value;
          });
        },
        selectedColor: cyan,
        backgroundColor: cardBg,
        labelStyle: TextStyle(
          color: selected ? const Color(0xFF02101D) : const Color(0xFF52677C),
          fontWeight: FontWeight.bold,
        ),
        side: const BorderSide(color: Color(0xFF17425A)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );
  }

  Widget _buildOrders() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('book_orders')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(
                  MediaQuery.sizeOf(context).width < 650 ? 12 : 30),
              child: Text(
                'Unable to load orders.\n${snapshot.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: cyan));
        }

        final docs = snapshot.data!.docs.where((doc) {
          final data = doc.data();
          final status = (data['status'] ?? 'new').toString().toLowerCase();

          if (selectedStatus != 'all' && status != selectedStatus) {
            return false;
          }

          if (searchText.isEmpty) {
            return true;
          }

          final customer =
          (data['customerName'] ?? '').toString().toLowerCase();
          final phone = (data['phone'] ?? '').toString().toLowerCase();
          final order = (data['orderNumber'] ?? '').toString().toLowerCase();

          return customer.contains(searchText) ||
              phone.contains(searchText) ||
              order.contains(searchText);
        }).toList();

        if (docs.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.inventory_2_outlined,
                    color: const Color(0xFFB7CBD6), size: 65),
                SizedBox(height: 15),
                Text('No Book Orders',
                    style: TextStyle(color: Color(0xFF607589), fontSize: 17)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(30),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            return _orderCard(docs[index]);
          },
        );
      },
    );
  }

  Widget _orderCard(QueryDocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data();

    final String orderNumber = (data['orderNumber'] ?? document.id).toString();
    final String customer = (data['customerName'] ?? '').toString();
    final String phone = (data['phone'] ?? '').toString();
    final String place = (data['place'] ?? '').toString();
    final String status = (data['status'] ?? 'new').toString().toLowerCase();
    final int quantity = _toInt(data['totalQuantity']);
    final double amount = _toDouble(data['totalAmount']);

    final String paymentStatus =
    (data['paymentStatus'] ?? 'not_recorded').toString().toLowerCase();
    final String paymentMethod =
    (data['paymentMethod'] ?? '').toString().toLowerCase();

    final String courier = (data['courier'] ?? '').toString();
    final String trackingId = (data['trackingId'] ?? '').toString();
    final String savedTrackingUrl = (data['trackingUrl'] ?? '').toString();
    final String trackingUrl = trackingId.trim().isNotEmpty
        ? _trackingUrl(courier, trackingId)
        : savedTrackingUrl;
    final double courierCharge = _toDouble(data['courierCharge']);
    final String courierPaymentStatus =
    (data['courierPaymentStatus'] ?? 'pending').toString().toLowerCase();

    final List<dynamic> items =
    data['items'] is List ? data['items'] as List : [];

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: PremiumGlassCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, cardConstraints) {
                final compact = cardConstraints.maxWidth < 560;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.start,
                  children: [
                    SizedBox(
                      width: compact
                          ? cardConstraints.maxWidth
                          : cardConstraints.maxWidth - 150,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            orderNumber,
                            style: const TextStyle(
                                color: cyan,
                                fontSize: 18,
                                fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 6),
                          _orderDateTime(data),
                          if ((data['orderSource'] ?? '').toString() == 'advertisement') ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE1F7F5),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: const Color(0xFF08AEBB)),
                              ),
                              child: Text(
                                'ADVERTISEMENT ORDER${(data['advertisementTitle'] ?? '').toString().trim().isNotEmpty ? ' • ${data['advertisementTitle']}' : ''}',
                                style: const TextStyle(
                                  color: Color(0xFF087F8C),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Text(
                            customer.isEmpty ? 'Customer' : customer,
                            style: const TextStyle(
                                color: const Color(0xFF10233F),
                                fontSize: 22,
                                fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 16,
                            runSpacing: 8,
                            children: [
                              _info(Icons.phone_outlined, phone),
                              _info(Icons.location_on_outlined, place),
                            ],
                          ),
                        ],
                      ),
                    ),
                    _statusBadge(status),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),
            ...items.map((item) {
              if (item is! Map) return const SizedBox.shrink();

              final name = (item['name'] ?? 'Book').toString();
              final qty = _toInt(item['quantity']);
              final price = _toDouble(item['price']);

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Icon(Icons.menu_book_rounded,
                        color: const Color(0xFF079EAA), size: 18),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: MediaQuery.sizeOf(context).width < 650 ? 180 : 320,
                      child: Text(name,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 2,
                          style: const TextStyle(
                              color: Color(0xFF52677C), fontSize: 15)),
                    ),
                    Text(
                      '$qty × ₹${price.toStringAsFixed(2)}',
                      style: const TextStyle(
                          color: Color(0xFF607589), fontSize: 15),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 16),
            Row(
              children: [
                Text('Qty: $quantity',
                    style: const TextStyle(
                        color: Color(0xFF607589), fontSize: 14)),
                const Spacer(),
                Text(
                  '₹${amount.toStringAsFixed(2)}',
                  style: const TextStyle(
                      color: cyan, fontSize: 24, fontWeight: FontWeight.w900),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _paymentPanel(
              documentId: document.id,
              paymentStatus: paymentStatus,
              paymentMethod: paymentMethod,
              amount: amount,
            ),
            if (trackingId.trim().isNotEmpty) ...[
              const SizedBox(height: 16),
              _dispatchPanel(
                documentId: document.id,
                courier: courier,
                trackingId: trackingId,
                trackingUrl: trackingUrl,
                phone: phone,
                orderNumber: orderNumber,
                courierCharge: courierCharge,
                courierPaymentStatus: courierPaymentStatus,
              ),
            ],
            const SizedBox(height: 24),
// Row മാറ്റിക്കൊണ്ട് സ്ക്രീൻ സൈസ് പ്രശ്നം വരാതിരിക്കാൻ Wrap ഉപയോഗിച്ചു
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                if (status == 'new')
                  _actionButton(
                    title: 'ACCEPT',
                    icon: Icons.check_circle_outline,
                    onPressed: () => _changeStatus(document.id, 'accepted'),
                  ),
                if (status == 'completed' || status == 'cancelled')
                  _actionButton(
                    title: 'REOPEN ORDER',
                    icon: Icons.refresh_rounded,
                    onPressed: () => _changeStatus(document.id, 'accepted'),
                  ),
                if (status == 'new' || status == 'accepted')
                  _actionButton(
                    title: 'CANCEL',
                    icon: Icons.cancel_outlined,
                    danger: true,
                    onPressed: () => _changeStatus(document.id, 'cancelled'),
                  ),
                if (status == 'accepted')
                  _actionButton(
                    title: 'COMPLETE',
                    icon: Icons.done_all_rounded,
                    onPressed: () => _changeStatus(document.id, 'completed'),
                  ),
// Dispatch / tracking can still be edited after completion.
                if (status != 'cancelled')
                  ElevatedButton.icon(
                    onPressed: () => _showDispatchDialog(document),
                    icon: const Icon(Icons.local_shipping_outlined),
                    label: Text(trackingId.trim().isEmpty
                        ? 'DISPATCH'
                        : 'EDIT TRACKING'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0B6687),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: () => _confirmDeleteOrder(document),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('DELETE'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFD83B45),
                    side: const BorderSide(color: Color(0xFFF2B8BD)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _showOrderDetails(document),
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('DETAILS'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0B6687),
                    side: const BorderSide(color: Color(0xFFB8D5E0)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
// 'textAlign' ഇവിടെ നിന്നും ഒഴിവാക്കിയിട്ടുണ്ട്
                  ),
                ),
                if (status == 'accepted')
                  ElevatedButton.icon(
                    onPressed: () => _convertToBill(document),
                    icon: const Icon(Icons.receipt_long_rounded),
                    label: const Text('CONVERT TO BILL'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: cyan,
                      foregroundColor: const Color(0xFF02101D),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _paymentPanel({
    required String documentId,
    required String paymentStatus,
    required String paymentMethod,
    required double amount,
  }) {
    if (paymentStatus == 'not_recorded' && paymentMethod.isEmpty) {
      return const SizedBox.shrink();
    }

    final bool verified =
        paymentStatus == 'verified' || paymentStatus == 'paid';
    final bool pending = paymentStatus == 'verification_pending';
    final Color color = verified
        ? Colors.greenAccent
        : (pending ? Colors.orangeAccent : Color(0xFF7A8EA0));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: color.withAlpha(18),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withAlpha(70)),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Icon(
            verified
                ? Icons.verified_rounded
                : Icons.account_balance_wallet_outlined,
            color: color,
            size: 22,
          ),
          const SizedBox(width: 12),
          Text(
            _paymentStatusLabel(paymentStatus),
            style: TextStyle(
                color: color, fontSize: 13, fontWeight: FontWeight.w900),
          ),
          const SizedBox(width: 12),
          Text(
            'UPI • ₹${amount.toStringAsFixed(2)}',
            style: const TextStyle(
                color: Color(0xFF52677C),
                fontSize: 13,
                fontWeight: FontWeight.w600),
          ),
          if (documentId.isNotEmpty)
            FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              future: FirebaseFirestore.instance
                  .collection('book_orders')
                  .doc(documentId)
                  .get(),
              builder: (context, snapshot) {
                final data = snapshot.data?.data();
                final screenshotBase64 =
                (data?['paymentScreenshotBase64'] ?? '').toString();
                final screenshotUrl =
                (data?['paymentScreenshotUrl'] ?? '').toString();

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  );
                }
                if (screenshotBase64.isEmpty && screenshotUrl.isEmpty) {
                  return const Text(
                    'No payment screenshot uploaded',
                    style: TextStyle(
                      color: Color(0xFF7A8EA0),
                      fontSize: 12,
                    ),
                  );
                }
                return OutlinedButton.icon(
                  onPressed: () {
                    if (screenshotBase64.isNotEmpty) {
                      _showPaymentScreenshotBase64(screenshotBase64);
                    } else {
                      _showPaymentScreenshot(screenshotUrl);
                    }
                  },
                  icon: const Icon(Icons.image_outlined, size: 18),
                  label: const Text('VIEW PAYMENT SCREENSHOT'),
                );
              },
            ),
          if (pending)
            ElevatedButton.icon(
              onPressed: () => _verifyPayment(documentId),
              icon: const Icon(Icons.verified_outlined, size: 18),
              label: const Text('VERIFY PAYMENT'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6)),
              ),
            ),
        ],
      ),
    );
  }

  String _paymentStatusLabel(String status) {
    switch (status) {
      case 'verified':
      case 'paid':
        return 'PAYMENT VERIFIED';
      case 'verification_pending':
        return 'PAYMENT TO VERIFY';
      case 'failed':
        return 'PAYMENT FAILED';
      default:
        return 'PAYMENT NOT RECORDED';
    }
  }

  void _showPaymentScreenshotBase64(String encodedImage) {
    try {
// Supports both plain Base64 and data:image/...;base64,... values.
      final cleanBase64 = encodedImage.contains(',')
          ? encodedImage.substring(encodedImage.indexOf(',') + 1).trim()
          : encodedImage.trim();
      final bytes = base64Decode(base64.normalize(cleanBase64));
      _showPaymentScreenshotDialog(
        image: Image.memory(
          bytes,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Center(
            child: Text(
              'Unable to load payment screenshot.',
              style: TextStyle(color: Color(0xFF10233F)),
            ),
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payment screenshot is invalid or could not be opened.'),
        ),
      );
    }
  }

  void _showPaymentScreenshot(String imageUrl) {
    _showPaymentScreenshotDialog(
      image: Image.network(
        imageUrl,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(child: CircularProgressIndicator());
        },
        errorBuilder: (_, __, ___) => const Center(
          child: Text(
            'Unable to load payment screenshot.',
            style: TextStyle(color: Color(0xFF10233F)),
          ),
        ),
      ),
    );
  }

  void _showPaymentScreenshotDialog({required Widget image}) {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        final screenSize = MediaQuery.sizeOf(dialogContext);
        final dialogWidth = screenSize.width < 700
            ? screenSize.width - 24
            : 680.0;
        final dialogHeight = screenSize.height * 0.82;

        return Dialog(
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
          child: SizedBox(
            width: dialogWidth,
            height: dialogHeight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
              child: Column(
                children: [
                  const Text(
                    'Payment Screenshot',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF10233F),
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ClipRect(
                      child: InteractiveViewer(
                        minScale: 0.8,
                        maxScale: 4,
                        child: SizedBox(
                          width: double.infinity,
                          height: double.infinity,
                          child: image,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text(
                        'CLOSE',
                        style: TextStyle(
                          color: Color(0xFF087F8C),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _verifyPayment(String documentId) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: cardBg,
        title: const Text('Verify Payment', style: TextStyle(color: cyan)),
        content: const Text(
          'Have you checked the bank account and confirmed that this payment was received?',
          style: TextStyle(color: Color(0xFF52677C), height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('CANCEL'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.verified_rounded),
            label: const Text('YES, VERIFIED'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('book_orders')
          .doc(documentId)
          .update({
        'paymentStatus': 'verified',
        'paymentVerifiedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.green,
          content: Text('Payment verified successfully.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red,
          content: Text('Unable to verify payment: $e'),
        ),
      );
    }
  }

  Future<void> _showDispatchDialog(
      QueryDocumentSnapshot<Map<String, dynamic>> document) async {
    final data = document.data();
    String courier = _normalizeCourier(
      (data['courier'] ?? 'Speed and Safe').toString(),
    );
    final controller =
    TextEditingController(text: (data['trackingId'] ?? '').toString());
    final courierChargeController =
    TextEditingController(text: (data['courierCharge'] ?? '').toString());

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 12),
          contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFD8EAF0)),
          ),
          title: const Text(
            'Dispatch Order',
            style: TextStyle(
              color: Color(0xFF08AEBB),
              fontSize: 23,
              fontWeight: FontWeight.w600,
            ),
          ),
          content: SizedBox(
            width: MediaQuery.sizeOf(dialogContext).width < 600
                ? MediaQuery.sizeOf(dialogContext).width * 0.78
                : 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: courier,
                    dropdownColor: Colors.white,
                    style: const TextStyle(
                      color: Color(0xFF10233F),
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF3FAFC),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 15),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(9),
                        borderSide:
                        const BorderSide(color: Color(0xFFD5E5EA)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(9),
                        borderSide: const BorderSide(
                            color: Color(0xFF08AEBB), width: 1.5),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'India Post',
                        child: Text('India Post',
                            style: TextStyle(color: Color(0xFF10233F))),
                      ),
                      DropdownMenuItem(
                        value: 'Professional Couriers',
                        child: Text('Professional Couriers',
                            style: TextStyle(color: Color(0xFF10233F))),
                      ),
                      DropdownMenuItem(
                        value: 'DTDC',
                        child: Text('DTDC',
                            style: TextStyle(color: Color(0xFF10233F))),
                      ),
                      DropdownMenuItem(
                        value: 'Trackon',
                        child: Text('Trackon',
                            style: TextStyle(color: Color(0xFF10233F))),
                      ),
                      DropdownMenuItem(
                        value: 'Speed and Safe',
                        child: Text('Speed and Safe',
                            style: TextStyle(color: Color(0xFF10233F))),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => courier = v);
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    style: const TextStyle(
                      color: Color(0xFF10233F),
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Tracking ID',
                      labelStyle: const TextStyle(
                        color: Color(0xFF607589),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF3FAFC),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 17),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(9),
                        borderSide:
                        const BorderSide(color: Color(0xFFD5E5EA)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(9),
                        borderSide: const BorderSide(
                            color: Color(0xFF08AEBB), width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: courierChargeController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(
                      color: Color(0xFF10233F),
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Courier Charge',
                      labelStyle: const TextStyle(
                        color: Color(0xFF607589),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                      prefixText: '₹ ',
                      prefixStyle: const TextStyle(
                        color: Color(0xFF08AEBB),
                        fontWeight: FontWeight.w600,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF3FAFC),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 17),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(9),
                        borderSide:
                        const BorderSide(color: Color(0xFFD5E5EA)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(9),
                        borderSide: const BorderSide(
                            color: Color(0xFF08AEBB), width: 1.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 4, 20, 16),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF607589),
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE7F7F8),
                foregroundColor: const Color(0xFF087F8C),
                elevation: 0,
                padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                  side: const BorderSide(color: Color(0xFFD5E5EA)),
                ),
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: () {
                final id = controller.text.trim();
                if (id.isEmpty) return;
                Navigator.pop(dialogContext, {
                  'courier': courier,
                  'trackingId': id,
                  'courierCharge': courierChargeController.text.trim(),
                });
              },
              child: const Text('CONFIRM DISPATCH'),
            ),
          ],
        ),
      ),
    );

    controller.dispose();
    courierChargeController.dispose();

    if (result == null) return;

    final selectedCourier = result['courier']!;
    final trackingId = result['trackingId']!;
    final trackingUrl = _trackingUrl(selectedCourier, trackingId);

    await FirebaseFirestore.instance
        .collection('book_orders')
        .doc(document.id)
        .update({
      'courier': selectedCourier,
      'trackingId': trackingId,
      'trackingUrl': trackingUrl,
      'courierCharge': double.tryParse(result['courierCharge'] ?? '') ?? 0,
      'courierPaymentStatus': 'pending',
      'dispatchedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  String _normalizeCourier(String value) {
    final normalized = value.trim().toLowerCase().replaceAll('&', 'and');
    switch (normalized) {
      case 'india post':
        return 'India Post';
      case 'professional couriers':
      case 'professional courier':
        return 'Professional Couriers';
      case 'dtdc':
        return 'DTDC';
      case 'trackon':
      case 'track on':
        return 'Trackon';
      case 'speed and safe':
      case 'speedandsafe':
        return 'Speed and Safe';
      default:
        return 'Speed and Safe';
    }
  }

  String _trackingUrl(String courier, String trackingId) {
    final id = trackingId.trim();
    switch (_normalizeCourier(courier)) {
      case 'India Post':
        return Uri.https(
          'www.indiapost.gov.in',
          '/_layouts/15/DOP.Portal.Tracking/TrackConsignment.aspx',
          id.isNotEmpty ? {'ArticleNumber': id} : null,
        ).toString();
      case 'Professional Couriers':
        return 'https://www.tpcindia.com/default.aspx';
      case 'DTDC':
        return 'https://www.dtdc.com/track-your-shipment/';
      case 'Trackon':
        return 'https://www.trackon.in/';
      case 'Speed and Safe':
      default:
        return 'https://www.gokulamspeedandsafe.com/speedandsafe-tracking/';
    }
  }

  Widget _dispatchPanel({
    required String documentId,
    required String courier,
    required String trackingId,
    required String trackingUrl,
    required String phone,
    required String orderNumber,
    required double courierCharge,
    required String courierPaymentStatus,
  }) {
    final bool isPaid = courierPaymentStatus == 'paid';
    final Color badgeColor = isPaid ? Colors.greenAccent : Colors.orangeAccent;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9).withAlpha(220),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFB7DCC0).withAlpha(220)),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        alignment: WrapAlignment.start,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.local_shipping_rounded,
                  color: const Color(0xFF237A45)),
              const SizedBox(width: 10),
              const Text('DISPATCHED',
                  style: TextStyle(
                      color: const Color(0xFF237A45),
                      fontWeight: FontWeight.w900,
                      fontSize: 13)),
            ],
          ),
          Text(courier,
              style: const TextStyle(color: Color(0xFF52677C), fontSize: 14)),
          SelectableText(trackingId,
              style: const TextStyle(
                  color: cyan, fontWeight: FontWeight.bold, fontSize: 14)),
          Text(
            'Charge: ₹${courierCharge.toStringAsFixed(2)}',
            style: const TextStyle(
                color: Color(0xFF52677C),
                fontWeight: FontWeight.w600,
                fontSize: 14),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: badgeColor.withAlpha(30),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: badgeColor.withAlpha(100)),
            ),
            child: Text(
              isPaid ? 'COURIER PAID' : 'COURIER PENDING',
              style: TextStyle(
                  color: badgeColor, fontSize: 10, fontWeight: FontWeight.bold),
            ),
          ),
          if (!isPaid)
            ElevatedButton.icon(
              onPressed: () => _verifyCourierPayment(documentId),
              icon: const Icon(Icons.check_circle_outlined, size: 16),
              label: const Text('VERIFY COURIER PAYMENT',
                  style: TextStyle(fontSize: 12)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
                padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6)),
              ),
            ),
          ElevatedButton.icon(
            onPressed: () async {
              final url = trackingUrl.trim().isNotEmpty
                  ? trackingUrl
                  : _trackingUrl(courier, trackingId);
              final opened = await launchUrl(
                Uri.parse(url),
                mode: LaunchMode.externalApplication,
              );
              if (!opened && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Unable to open courier tracking page.'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.local_shipping_outlined, size: 18),
            label: const Text('TRACK ORDER'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF237A45),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(7)),
              textStyle: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () => _sendWhatsApp(
              phone: phone,
              orderNumber: orderNumber,
              courier: courier,
              trackingId: trackingId,
              trackingUrl: trackingUrl,
              courierCharge: courierCharge,
            ),
            icon: const Icon(Icons.chat, size: 16),
            label: const Text('SEND WHATSAPP'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _verifyCourierPayment(String documentId) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: cardBg,
        title:
        const Text('Verify Courier Payment', style: TextStyle(color: cyan)),
        content: const Text(
          'Confirm that the courier delivery charge has been settled/paid?',
          style: TextStyle(color: Color(0xFF52677C), height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('CANCEL'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.check_circle_rounded),
            label: const Text('YES, PAID'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('book_orders')
          .doc(documentId)
          .update({
        'courierPaymentStatus': 'paid',
        'courierPaymentVerifiedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.green,
          content: Text('Courier payment marked as paid successfully.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red,
          content: Text('Unable to update courier payment: $e'),
        ),
      );
    }
  }

  Future<void> _sendWhatsApp({
    required String phone,
    required String orderNumber,
    required String courier,
    required String trackingId,
    required String trackingUrl,
    required double courierCharge,
  }) async {
    String digits = phone.replaceAll(RegExp(r'[^0-9]'), '');

    if (digits.length == 10) {
      digits = '91$digits';
    } else if (digits.length == 11 && digits.startsWith('0')) {
      digits = '91${digits.substring(1)}';
    }

    if (digits.length < 12) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid customer phone number')),
        );
      }
      return;
    }

    final target = await showDialog<_WhatsAppTarget>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text(
          'Choose WhatsApp',
          style: TextStyle(
            color: Color(0xFF10233F),
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.language, color: Color(0xFF087F8C)),
              title: const Text('WhatsApp Web',
                  style: TextStyle(color: Color(0xFF10233F))),
              onTap: () => Navigator.pop(dialogContext, _WhatsAppTarget.web),
            ),
            ListTile(
              leading: const Icon(Icons.chat_bubble_outline,
                  color: Color(0xFF087F8C)),
              title: const Text('WhatsApp Beta',
                  style: TextStyle(color: Color(0xFF10233F))),
              subtitle: const Text(
                'Opens if Beta is registered as the WhatsApp app on Windows',
                style: TextStyle(color: Color(0xFF607589), fontSize: 12),
              ),
              onTap: () => Navigator.pop(dialogContext, _WhatsAppTarget.beta),
            ),
            ListTile(
              leading: const Icon(Icons.desktop_windows_outlined,
                  color: Color(0xFF087F8C)),
              title: const Text('WhatsApp Desktop',
                  style: TextStyle(color: Color(0xFF10233F))),
              onTap: () => Navigator.pop(dialogContext, _WhatsAppTarget.desktop),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('CANCEL'),
          ),
        ],
      ),
    );

    if (target == null) return;

    final message = '''
*MARKAZ SANABILUL ULOOM*

ASSALAMU ALAIKKUM,

Your book order has been *DISPATCHED* successfully.

━━━━━━━━━━━━━━━━━━
Order ID
$orderNumber

Courier
$courier

Tracking ID
$trackingId

Courier Charge
₹${courierCharge.toStringAsFixed(2)}
━━━━━━━━━━━━━━━━━━

Track your shipment

${trackingUrl.isNotEmpty ? trackingUrl : _trackingUrl(courier, trackingId)}

Thank you for ordering with

*MARKAZ SANABILUL ULOOM*
''';

    final query = {'phone': digits, 'text': message};
    Uri uri;
    switch (target) {
      case _WhatsAppTarget.web:
        uri = Uri.https('web.whatsapp.com', '/send', query);
        break;
      case _WhatsAppTarget.beta:
      case _WhatsAppTarget.desktop:
      // Windows has one registered whatsapp:// handler. Beta will open only
      // if WhatsApp Beta is the app registered for this URI scheme.
        uri = Uri(
          scheme: 'whatsapp',
          host: 'send',
          queryParameters: query,
        );
        break;
    }

    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(target == _WhatsAppTarget.web
              ? 'Unable to open WhatsApp Web.'
              : 'Unable to open WhatsApp app. Check that WhatsApp is installed and registered in Windows.'),
        ),
      );
    }
  }

  Widget _actionButton({
    required String title,
    required IconData icon,
    required VoidCallback onPressed,
    bool danger = false,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(title),
      style: ElevatedButton.styleFrom(
        backgroundColor:
        danger ? const Color(0xFFD32F2F) : const Color(0xFF0B6687),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Widget _orderDateTime(Map<String, dynamic> data) {
// Orders are created with createdAt. The fallbacks support older records
// that may use a different date field name.
    final dynamic rawDate = data['createdAt'] ??
        data['orderDate'] ??
        data['created_at'] ??
        data['timestamp'];

    DateTime? dateTime;
    if (rawDate is Timestamp) {
      dateTime = rawDate.toDate().toLocal();
    } else if (rawDate is DateTime) {
      dateTime = rawDate.toLocal();
    } else if (rawDate is String && rawDate.trim().isNotEmpty) {
      dateTime = DateTime.tryParse(rawDate.trim())?.toLocal();
    }

    if (dateTime == null) {
      return const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.access_time_rounded,
              size: 14, color: Color(0xFF8296A8)),
          SizedBox(width: 6),
          Text('Date not available',
              style: TextStyle(color: Color(0xFF8296A8), fontSize: 12)),
        ],
      );
    }

    final day = dateTime.day.toString().padLeft(2, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    final year = dateTime.year.toString();
    final hour = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';
    final formatted = '$day-$month-$year  •  $hour:$minute $period';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.calendar_today_outlined,
            size: 14, color: Color(0xFF607589)),
        const SizedBox(width: 6),
        Text(formatted,
            style: const TextStyle(
                color: Color(0xFF607589),
                fontSize: 12,
                fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _statusBadge(String status) {
    Color color;
    switch (status) {
      case 'accepted':
        color = Colors.blueAccent;
        break;
      case 'completed':
        color = Colors.green;
        break;
      case 'cancelled':
        color = Colors.redAccent;
        break;
      default:
        color = Colors.orange;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withAlpha(33),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(115)),
      ),
      child: Text(
        status.toUpperCase(),
        style:
        TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _info(IconData icon, String value) {
    if (value.isEmpty) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: const Color(0xFF079EAA), size: 18),
        const SizedBox(width: 6),
        Text(value,
            style: const TextStyle(color: Color(0xFF52677C), fontSize: 14)),
      ],
    );
  }

  Future<void> _confirmDeleteOrder(
      QueryDocumentSnapshot<Map<String, dynamic>> document,
      ) async {
    final data = document.data();
    final orderNumber = (data['orderNumber'] ?? document.id).toString();
    final customerName = (data['customerName'] ?? 'this customer').toString();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Delete book order?',
            style: TextStyle(color: Color(0xFF10233F), fontWeight: FontWeight.w800)),
        content: Text(
          'Order $orderNumber for $customerName will be permanently removed. '
              'Any separately created bill or sales record will not be deleted.',
          style: const TextStyle(color: Color(0xFF52677C), height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('KEEP ORDER'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('DELETE',
                style: TextStyle(color: Color(0xFFD83B45))),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('book_orders')
          .doc(document.id)
          .delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order $orderNumber deleted')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete order: $error')),
      );
    }
  }

  Future<void> _changeStatus(String documentId, String status) async {
    try {
      await FirebaseFirestore.instance
          .collection('book_orders')
          .doc(documentId)
          .update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF0B6687),
          content: Text('Order changed to ${status.toUpperCase()}'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text('Unable to update order: $e'),
        ),
      );
    }
  }

  void _showOrderDetails(QueryDocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data();
    final String address = [
      data['houseBuilding'],
      data['place'],
      data['postOffice'],
      data['district'],
      data['state'],
      data['pinCode'],
    ]
        .where((value) => value != null && value.toString().trim().isNotEmpty)
        .join(', ');

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardBg,
          title: Text((data['orderNumber'] ?? 'Order Details').toString(),
              style: const TextStyle(color: cyan)),
          content: SizedBox(
            width: MediaQuery.sizeOf(dialogContext).width * 0.85,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _detailLine('Customer', data['customerName']),
                  _detailLine('Phone', data['phone']),
                  _detailLine('Alternative Phone', data['alternativePhone']),
                  _detailLine('Address', address),
                  _detailLine('Notes', data['notes']),
                  _detailLine('Total Quantity', data['totalQuantity']),
                  _detailLine('Total Amount',
                      '₹${_toDouble(data['totalAmount']).toStringAsFixed(2)}'),
                  _detailLine('Payment Method',
                      (data['paymentMethod'] ?? '').toString().toUpperCase()),
                  _detailLine(
                      'Payment Status',
                      _paymentStatusLabel(
                          (data['paymentStatus'] ?? 'not_recorded')
                              .toString()
                              .toLowerCase())),
                  _detailLine('UPI ID', data['upiId']),
                  _detailLine('Courier', data['courier']),
                  _detailLine('Tracking ID', data['trackingId']),
                  _detailLine('Tracking Link', data['trackingUrl']),
                ],
              ),
            ),
          ),
          actions: [
            TextButton.icon(
              onPressed: () => _copyOrderDetails(document.id, data, address),
              icon: const Icon(Icons.copy_rounded),
              label: const Text('COPY DETAILS'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('CLOSE'),
            ),
          ],
        );
      },
    );
  }


  Future<void> _copyOrderDetails(
      String documentId, Map<String, dynamic> data, String address) async {
    final items = data['items'] is List ? data['items'] as List : <dynamic>[];
    final itemLines = items.whereType<Map>().map((item) {
      final name = (item['name'] ?? 'Book').toString();
      final qty = _toInt(item['quantity']);
      final price = _toDouble(item['price']);
      return '- $name | Qty: $qty | Price: ₹${price.toStringAsFixed(2)}';
    }).join('\n');

    final text = <String>[
      'ORDER DETAILS',
      'Order ID: ${(data['orderNumber'] ?? documentId)}',
      'Customer: ${(data['customerName'] ?? '')}',
      'Phone: ${(data['phone'] ?? '')}',
      'Alternative Phone: ${(data['alternativePhone'] ?? '')}',
      'Address: $address',
      'Notes: ${(data['notes'] ?? '')}',
      'Books:',
      if (itemLines.isNotEmpty) itemLines,
      'Total Quantity: ${(data['totalQuantity'] ?? '')}',
      'Total Amount: ₹${_toDouble(data['totalAmount']).toStringAsFixed(2)}',
      'Payment Method: ${(data['paymentMethod'] ?? '').toString().toUpperCase()}',
      'Payment Status: ${_paymentStatusLabel((data['paymentStatus'] ?? 'not_recorded').toString().toLowerCase())}',
      'UPI ID: ${(data['upiId'] ?? '')}',
      'Courier: ${(data['courier'] ?? '')}',
      'Tracking ID: ${(data['trackingId'] ?? '')}',
      'Tracking Link: ${(data['trackingUrl'] ?? '')}',
    ].where((line) => line.trim().isNotEmpty).join('\n');

    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Order details copied')),
    );
  }

  Widget _detailLine(String title, dynamic value) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(color: Color(0xFF8296A8), fontSize: 11)),
          const SizedBox(height: 3),
          SelectableText(text,
              style: const TextStyle(color: Color(0xFF10233F), fontSize: 14)),
        ],
      ),
    );
  }

  void _convertToBill(QueryDocumentSnapshot<Map<String, dynamic>> document) {
// Pass this order to Billing before opening the Billing tab.
    pendingBookOrderId = document.id;
    currentAdminIndex.value = 2;
  }

  int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}
