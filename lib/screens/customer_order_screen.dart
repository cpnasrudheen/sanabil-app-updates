import 'dart:typed_data';
import 'dart:convert';
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:url_launcher/url_launcher.dart';

class CustomerOrderScreen extends StatefulWidget {
  const CustomerOrderScreen({super.key});

  @override
  State<CustomerOrderScreen> createState() => _CustomerOrderScreenState();
}

class _CustomerOrderScreenState extends State<CustomerOrderScreen> {
  static const Color primary = Color(0xFF16CFE0);
  static const Color dark = Color(0xFF10233F);
  static const Color lightBg = Color(0xFFF1F7FB);
  static const Color borderColor = Color(0xFFD4E4ED);

  final ScrollController _pageScrollController = ScrollController();
  final PageController _adsPageController =
  PageController(viewportFraction: 0.96);
  Timer? _adsTimer;
  int _adsCount = 0;
  final GlobalKey _booksSectionKey = GlobalKey();
  final GlobalKey _customerDetailsSectionKey = GlobalKey();

  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final alternativePhoneController = TextEditingController();

  final houseController = TextEditingController();
  final placeController = TextEditingController();
  final postOfficeController = TextEditingController();
  final districtController = TextEditingController();
  final stateController = TextEditingController();
  final pinCodeController = TextEditingController();

  final notesController = TextEditingController();
  final searchController = TextEditingController();

  final Map<String, int> selectedBooks = {};
  final Map<String, Map<String, dynamic>> selectedBookData = {};
  bool showValidationErrors = false;

  String searchText = '';
  String selectedMainCategory = 'ALL';
  String selectedSubCategory = 'ALL';
  bool isSubmitting = false;
  bool _advertisementOrderMode = false;
  bool confirmDetails = false;
  bool paymentCompleted = false;
  Uint8List? paymentScreenshotBytes;
  bool isCompressingPaymentScreenshot = false;
  String? _sourceAdvertisementId;
  String? _sourceAdvertisementTitle;
  DateTime? _advertisementClickedAt;


  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    alternativePhoneController.dispose();

    houseController.dispose();
    placeController.dispose();
    postOfficeController.dispose();
    districtController.dispose();
    stateController.dispose();
    pinCodeController.dispose();

    notesController.dispose();
    searchController.dispose();
    _pageScrollController.dispose();
    _adsTimer?.cancel();
    _adsPageController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 900,
            ),
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _pageScrollController,
                    padding: EdgeInsets.all(
                        MediaQuery.sizeOf(context).width < 600 ? 16 : 20),
                    child: Column(
                      children: [
                        _buildAdvertisementsBanner(),
                        const SizedBox(height: 16),
                        if (!_advertisementOrderMode) ...[
                          _buildWelcomeCard(),
                          const SizedBox(height: 18),
                        ],
                        Container(
                          key: _customerDetailsSectionKey,
                          child: _buildCustomerDetails(),
                        ),
                        const SizedBox(height: 18),
                        _buildAddressDetails(),
// When an ad is clicked, the ad already determines the
// basket. Hide category/class/book selection completely.
                        if (!_advertisementOrderMode) ...[
                          const SizedBox(height: 18),
                          Container(
                            key: _booksSectionKey,
                            child: _buildBooksSection(),
                          ),
                        ],
                        const SizedBox(height: 18),
                        _buildOrderSummary(),
                        const SizedBox(height: 18),
                        _buildPaymentSection(),
                        const SizedBox(height: 18),
                        _buildNotes(),
                        const SizedBox(height: 18),
                        _buildConfirmation(),
                        const SizedBox(height: 20),
                        _buildSubmitButton(),
                        const SizedBox(height: 15),
                        const Text(
                          'We will contact you by phone or WhatsApp '
                              'to confirm your order.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: const Color(0xFF52677C),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

// ============================================================
// HEADER
// ============================================================

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.sizeOf(context).width < 600 ? 18 : 28,
        vertical: MediaQuery.sizeOf(context).width < 600 ? 16 : 20,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          bottom: BorderSide(
            color: Color(0xFFD9E7F0),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFFFFF).withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: MediaQuery.sizeOf(context).width < 600 ? 58 : 68,
            height: MediaQuery.sizeOf(context).width < 600 ? 58 : 68,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F8FC),
              shape: BoxShape.circle,
              border: Border.all(
                color: primary.withValues(alpha: 0.35),
                width: 1.5,
              ),
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/logo.png',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.menu_book_rounded,
                    color: primary,
                    size: 34,
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MARKAZ SANABILUL ULOOM',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: dark,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Container(
                      width: 26,
                      height: 3,
                      decoration: BoxDecoration(
                        color: primary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Flexible(
                      child: Text(
                        'BOOK ORDER PORTAL',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFF60758A),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (MediaQuery.sizeOf(context).width >= 700)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFE9FAFC),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: primary.withValues(alpha: 0.30),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    color: Color(0xFF087A86),
                    size: 18,
                  ),
                  SizedBox(width: 7),
                  Text(
                    'Secure Book Ordering',
                    style: TextStyle(
                      color: dark,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

// ============================================================
// WELCOME
// ============================================================

  Widget _buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: primary.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
              color: dark.withValues(alpha: 0.12),
              blurRadius: 18,
              offset: const Offset(0, 6))
        ],
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: primary,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Fill in your details, select the books you need '
                  'and submit your order. We will contact you to '
                  'confirm the order.',
              style: TextStyle(
                color: dark,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

// ============================================================
// CUSTOMER DETAILS
// ============================================================

  Widget _buildCustomerDetails() {
    return _card(
      title: 'Customer Details',
      subtitle: 'Enter your contact information',
      icon: Icons.person_outline_rounded,
      child: Column(
        children: [
          _field(
            controller: nameController,
            label: 'Full Name *',
            icon: Icons.person_outline_rounded,
          ),
          const SizedBox(height: 14),
          _field(
            controller: phoneController,
            label: 'WhatsApp / Mobile Number *',
            icon: Icons.phone_android_rounded,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 14),
          _field(
            controller: alternativePhoneController,
            label: 'Alternative Phone Number',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
          ),
        ],
      ),
    );
  }

// ============================================================
// ADDRESS
// ============================================================

  Widget _buildAddressDetails() {
    return _card(
      title: 'Address Details',
      subtitle: 'Enter your address information',
      icon: Icons.location_on_outlined,
      child: Column(
        children: [
          _field(
            controller: houseController,
            label: 'House / Building Name *',
            icon: Icons.home_outlined,
          ),

          const SizedBox(height: 14),

          _field(
            controller: placeController,
            label: 'Place *',
            icon: Icons.place_outlined,
          ),

          const SizedBox(height: 14),

          _field(
            controller: postOfficeController,
            label: 'Post Office *',
            icon: Icons.local_post_office_outlined,
          ),

          const SizedBox(height: 14),

          _field(
            controller: districtController,
            label: 'District *',
            icon: Icons.location_city_outlined,
          ),

          const SizedBox(height: 14),

// Normal typing field - no dropdown
          _field(
            controller: stateController,
            label: 'State *',
            icon: Icons.map_outlined,
          ),

          const SizedBox(height: 14),

          _field(
            controller: pinCodeController,
            label: 'PIN Code *',
            icon: Icons.pin_drop_outlined,
            keyboardType: TextInputType.number,
          ),
        ],
      ),
    );
  }

// ============================================================
// BOOK SECTION
// ============================================================

// Active advertisements are managed from the admin dashboard.
  Widget _buildAdvertisementsBanner() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('advertisements')
          .where('active', isEqualTo: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }
        final ads = snapshot.data!.docs;
        if (_adsCount != ads.length) {
          _adsCount = ads.length;
          _adsTimer?.cancel();
          if (ads.length > 1) {
            _adsTimer = Timer.periodic(const Duration(seconds: 4), (_) {
              if (!mounted || !_adsPageController.hasClients) return;
              final next =
                  ((_adsPageController.page ?? 0).round() + 1) % ads.length;
              _adsPageController.animateToPage(next,
                  duration: const Duration(milliseconds: 550),
                  curve: Curves.easeInOut);
            });
          }
        }
        final firstAd = ads.first.data();
        final width = MediaQuery.sizeOf(context).width.clamp(280.0, 900.0);
        final bannerHeight =
        (width / _adAspectRatio(firstAd)).clamp(130.0, 520.0);
        return SizedBox(
          height: bannerHeight,
          child: PageView.builder(
            itemCount: ads.length,
            controller: _adsPageController,
            itemBuilder: (context, index) {
              final ad = ads[index].data();
              final imageUrl = (ad['imageUrl'] ?? '').toString();
              final imageBase64 = (ad['imageBase64'] ?? '').toString();
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _selectAdvertisedBook(ad, ads[index].id),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (imageBase64.isNotEmpty)
                          _adBase64Image(imageBase64, fallback: _adFallback(ad))
                        else if (imageUrl.isNotEmpty)
                          Image.network(imageUrl,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => _adFallback(ad))
                        else
                          _adFallback(ad),
                        if (ad['offerEnabled'] == true)
                          Positioned(
                            top: 10,
                            right: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE53935),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${(ad['offerLabel'] ?? '').toString().trim().isNotEmpty ? '${ad['offerLabel']} • ' : ''}${((ad['offerType'] ?? 'percentage') == 'fixed' ? '₹${_toDouble(ad['offerValue']).toStringAsFixed(0)} OFF' : '${_toDouble(ad['offerValue']).toStringAsFixed(0)}% OFF')}',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
                              ),
                            ),
                          ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(14, 25, 14, 12),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Color(0xDD071B34)],
                              ),
                            ),
                            child: Row(children: [
                              Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                          (ad['title'] ?? 'Featured Book')
                                              .toString(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 17)),
                                      if ((ad['description'] ?? '')
                                          .toString()
                                          .isNotEmpty)
                                        Text(ad['description'].toString(),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                color: Colors.white70,
                                                fontSize: 12)),
                                    ],
                                  )),
                              const Icon(Icons.arrow_forward_rounded,
                                  color: Colors.white),
                            ]),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  double _adAspectRatio(Map<String, dynamic> ad) {
    final encoded = (ad['imageBase64'] ?? '').toString();
    if (encoded.isNotEmpty) {
      try {
        final bytes = _decodeBase64Image(encoded);
        final decoded = img.decodeImage(bytes);
        if (decoded != null && decoded.width > 0 && decoded.height > 0) {
          return decoded.width / decoded.height;
        }
      } catch (_) {}
    }
    return 16 / 7;
  }

  Uint8List _decodeBase64Image(String value) {
    var encoded = value.trim();
    if (encoded.startsWith('data:')) {
      final comma = encoded.indexOf(',');
      if (comma >= 0) encoded = encoded.substring(comma + 1);
    }
    encoded = encoded.replaceAll(RegExp(r'\\s+'), '');
    final remainder = encoded.length % 4;
    if (remainder != 0) encoded += '=' * (4 - remainder);
    return base64Decode(encoded);
  }

  Widget _adBase64Image(String encoded, {required Widget fallback}) {
    try {
      return Image.memory(_decodeBase64Image(encoded),
          fit: BoxFit.contain,
          width: double.infinity,
          height: double.infinity,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => fallback);
    } catch (_) {
      return fallback;
    }
  }

  Widget _adFallback(Map<String, dynamic> ad) => Container(
    color: const Color(0xFFE3F5F4),
    alignment: Alignment.center,
    child: const Icon(Icons.menu_book_rounded,
        size: 58, color: Color(0xFF087A72)),
  );

  Future<void> _selectAdvertisedBook(
      Map<String, dynamic> ad, String advertisementId) async {
    try {
      final List<String> bookIds = <String>[];
      if (ad['selectAllBooks'] == true) {
// Dynamic selection: include books added after the ad was created.
        final allBooks = await FirebaseFirestore.instance
            .collection('books')
            .get();
        bookIds.addAll(allBooks.docs.map((doc) => doc.id));
      } else {
        if (ad['bookIds'] is List) {
          bookIds.addAll((ad['bookIds'] as List).map((e) => e.toString()));
        }
        final legacyBookId = (ad['bookId'] ?? '').toString();
        if (legacyBookId.isNotEmpty) bookIds.add(legacyBookId);
      }

      final uniqueBookIds = bookIds.toSet().toList();
      if (uniqueBookIds.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('This advertisement has no books linked.')),
          );
        }
        return;
      }

      final Map<String, Map<String, dynamic>> loaded =
      <String, Map<String, dynamic>>{};
      double originalBasketTotal = 0;

      for (final bookId in uniqueBookIds) {
        final doc = await FirebaseFirestore.instance
            .collection('books')
            .doc(bookId)
            .get();
        if (!doc.exists) continue;

        final data = Map<String, dynamic>.from(doc.data()!);
        data['id'] = doc.id;
        final stock = _toInt(data['stock']);
        if (stock <= 0) continue;

        final originalPrice = _toDouble(data['price']);
        data['originalPrice'] = originalPrice;
        data['offerDiscount'] = 0.0;
        data['price'] = originalPrice;
        data['advertisementId'] = advertisementId;
        loaded[bookId] = data;
        originalBasketTotal += originalPrice;
      }

      if (loaded.isEmpty || !mounted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('The advertised books are currently out of stock.')),
          );
        }
        return;
      }

// Percentage offer is applied to each book. A fixed-amount offer is
// deducted once from the combined basket and allocated proportionally.
      if (ad['offerEnabled'] == true && originalBasketTotal > 0) {
        final value = _toDouble(ad['offerValue']);
        final isFixed = (ad['offerType'] ?? 'percentage').toString() == 'fixed';
        final ids = loaded.keys.toList();
        final originalTotalCents = (originalBasketTotal * 100).round();
        final fixedDiscountCents = (value.clamp(0.0, originalBasketTotal) * 100).round();
        int allocatedDiscountCents = 0;

        for (var i = 0; i < ids.length; i++) {
          final id = ids[i];
          final data = loaded[id]!;
          final originalPrice = _toDouble(data['originalPrice']);
          final originalCents = (originalPrice * 100).round();
          int discountCents;

          if (!isFixed) {
            discountCents = (originalCents * value.clamp(0.0, 100.0) / 100.0).round();
          } else if (i == ids.length - 1) {
            discountCents = fixedDiscountCents - allocatedDiscountCents;
          } else {
            discountCents = originalTotalCents <= 0
                ? 0
                : (fixedDiscountCents * originalCents / originalTotalCents).round();
            allocatedDiscountCents += discountCents;
          }

          discountCents = discountCents.clamp(0, originalCents).toInt();
          final discount = discountCents / 100.0;
          data['offerDiscount'] = discount;
          data['price'] = (originalCents - discountCents) / 100.0;
        }
      }

      setState(() {
        selectedBooks.clear();
        selectedBookData.clear();
        for (final entry in loaded.entries) {
          selectedBooks[entry.key] = 1;
          selectedBookData[entry.key] = entry.value;
        }
        _advertisementOrderMode = true;
        _sourceAdvertisementId = advertisementId;
        _sourceAdvertisementTitle = (ad['title'] ?? '').toString();
        _advertisementClickedAt = DateTime.now();
        selectedMainCategory = 'ALL';
        selectedSubCategory = 'ALL';
        searchText = '';
        searchController.clear();
      });

// Do not send the customer to the category/book picker. Advertisement
// already identifies the basket, so jump straight to customer details.
// Wait for the advertisement-mode layout to rebuild, then scroll the
// customer name/mobile form to the top of the viewport.
      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (!mounted) return;
      final detailsContext = _customerDetailsSectionKey.currentContext;
      if (detailsContext != null) {
        await Scrollable.ensureVisible(
          detailsContext,
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeInOut,
          alignment: 0.0,
        );
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${loaded.length} advertised book(s) added. Enter your details to continue.')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to open this advertisement: $e')),
        );
      }
    }
  }

  Widget _buildBooksSection() {
    return _card(
      title: 'Choose Your Books',
      subtitle: 'Select category, class and the books you need',
      icon: Icons.menu_book_rounded,
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('books').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Text(
              'Unable to load books.\n${snapshot.error}',
              style: const TextStyle(color: Colors.redAccent),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: CircularProgressIndicator(color: primary),
              ),
            );
          }

          final docs = snapshot.data!.docs;
          final allData = docs.map((doc) {
            final d = Map<String, dynamic>.from(doc.data());
            d['id'] = doc.id;
            return d;
          }).toList();

          final mainCategories = allData
              .map((d) => (d['mainCategory'] ?? '').toString().trim())
              .where((v) => v.isNotEmpty)
              .toSet()
              .toList()
            ..sort();

          if (mainCategories.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(30),
              child: Center(
                child: Text(
                  'No books available right now.',
                  style: TextStyle(color: const Color(0xFF52677C)),
                ),
              ),
            );
          }

          final effectiveMain = mainCategories.contains(selectedMainCategory)
              ? selectedMainCategory
              : mainCategories.first;

          final subCategories = allData
              .where(
                  (d) => (d['mainCategory'] ?? '').toString() == effectiveMain)
              .map((d) => (d['subCategory'] ?? '').toString().trim())
              .where((v) => v.isNotEmpty)
              .toSet()
              .toList()
            ..sort();

          final effectiveSub = subCategories.contains(selectedSubCategory)
              ? selectedSubCategory
              : (subCategories.isNotEmpty ? subCategories.first : '');

          final items = allData.where((data) {
            final main = (data['mainCategory'] ?? '').toString();
            final sub = (data['subCategory'] ?? '').toString().trim();

            if (main != effectiveMain) return false;
            if (effectiveSub.isNotEmpty && sub != effectiveSub) return false;

            if (searchText.isEmpty) return true;

            final name = (data['name'] ?? '').toString().toLowerCase();
            final author = (data['author'] ?? '').toString().toLowerCase();
            return name.contains(searchText) || author.contains(searchText);
          }).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _stepTitle(1, 'Select Category'),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, c) {
                  final mobile = c.maxWidth < 600;
                  final width =
                  mobile ? (c.maxWidth - 10) / 2 : (c.maxWidth - 30) / 4;

                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: mainCategories.map((category) {
                      final selected = category == effectiveMain;

                      return InkWell(
                        onTap: () => setState(() {
                          selectedMainCategory = category;
                          selectedSubCategory = 'ALL';
                        }),
                        borderRadius: BorderRadius.circular(14),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: width,
                          constraints: const BoxConstraints(minHeight: 92),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: selected
                                ? primary.withValues(alpha: 0.10)
                                : const Color(0xFFF8FBFD),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected ? primary : borderColor,
                              width: selected ? 1.6 : 1,
                            ),
                          ),
                          child: Stack(
                            children: [
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? primary
                                          : const Color(0xFFE8F3F8),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.menu_book_rounded,
                                      color: selected ? dark : primary,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(height: 9),
                                  Text(
                                    category,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: dark,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                              if (selected)
                                const Positioned(
                                  right: 0,
                                  top: 0,
                                  child: Icon(
                                    Icons.check_circle_rounded,
                                    color: primary,
                                    size: 19,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              if (subCategories.isNotEmpty) ...[
                const SizedBox(height: 24),
                _stepTitle(2, 'Select Class / Sub Category'),
                const SizedBox(height: 11),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: subCategories.map((sub) {
                    final selected = sub == effectiveSub;
                    return ChoiceChip(
                      selected: selected,
                      label: Text(sub),
                      onSelected: (_) => setState(() {
                        selectedMainCategory = effectiveMain;
                        selectedSubCategory = sub;
                      }),
                      selectedColor: primary.withValues(alpha: 0.14),
                      backgroundColor: const Color(0xFFF8FBFD),
                      side: BorderSide(
                        color: selected ? primary : borderColor,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      labelStyle: TextStyle(
                        color: dark,
                        fontWeight:
                        selected ? FontWeight.w800 : FontWeight.w600,
                        fontSize: 12,
                      ),
                      showCheckmark: false,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 7,
                      ),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 24),
              _stepTitle(3, 'Choose Books'),
              const SizedBox(height: 11),
              TextField(
                controller: searchController,
                onChanged: (value) => setState(() {
                  searchText = value.trim().toLowerCase();
                }),
                decoration: InputDecoration(
                  hintText: 'Search books...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: primary,
                  ),
                  suffixIcon: searchText.isEmpty
                      ? null
                      : IconButton(
                    onPressed: () {
                      searchController.clear();
                      setState(() => searchText = '');
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF6FAFC),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: primary, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: Center(
                    child: Text(
                      'No books found',
                      style: TextStyle(color: const Color(0xFF52677C)),
                    ),
                  ),
                )
              else
                LayoutBuilder(
                  builder: (context, c) {
                    final columns = c.maxWidth < 360
                        ? 1
                        : (c.maxWidth < 650 ? 2 : (c.maxWidth < 900 ? 3 : 4));
                    const gap = 10.0;
                    final cardWidth =
                        (c.maxWidth - (gap * (columns - 1))) / columns;

                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: items.map((data) {
                        return SizedBox(
                          width: cardWidth,
                          child: _mockupBookCard(
                            id: data['id'].toString(),
                            data: data,
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _stepTitle(int number, String title) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(
            color: dark,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            '$number',
            style: const TextStyle(
              color: primary,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 9),
        Text(
          title,
          style: const TextStyle(
            color: dark,
            fontSize: 15,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  Future<void> _showBookImagesDialog(
      String bookName,
      List<dynamic> images,
      Widget Function(dynamic) imageWidget,
      ) async {
    final available = images
        .where((value) => value != null && value.toString().trim().isNotEmpty)
        .toList();
    if (available.isEmpty || !mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final width = MediaQuery.sizeOf(dialogContext).width;
        final maxImageWidth = width < 600 ? width * 0.72 : 230.0;
        return AlertDialog(
          backgroundColor: Colors.white,
          titlePadding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
          contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          title: Row(
            children: [
              const Icon(Icons.photo_library_outlined, color: primary),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  bookName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: dark,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          content: SizedBox(
            width: width < 600 ? width : 560,
            child: SingleChildScrollView(
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: List.generate(available.length, (index) {
                  return SizedBox(
                    width: maxImageWidth,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          height: width < 600 ? 230 : 280,
                          width: double.infinity,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F7FB),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: borderColor),
                          ),
                          child: imageWidget(available[index]),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Image ${index + 1}',
                          style: const TextStyle(
                            color: dark,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _mockupBookCard({
    required String id,
    required Map<String, dynamic> data,
  }) {
    final name = (data['name'] ?? 'Untitled Book').toString();
    final author = (data['author'] ?? '').toString();
    final price = _toDouble(data['price']);
    final stock = _toInt(data['stock']);
    final quantity = selectedBooks[id] ?? 0;
    final selected = quantity > 0;

    final images = <dynamic>[
      data['image1'],
      data['image2'],
      data['image3'],
    ];

    Widget imageWidget(dynamic value) {
      try {
        if (value is Blob && value.bytes.isNotEmpty) {
          return Image.memory(value.bytes,
              fit: BoxFit.contain,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (_, __, ___) => const Icon(Icons.menu_book_rounded,
                  color: primary, size: 32));
        }
        if (value is Uint8List && value.isNotEmpty) {
          return Image.memory(value,
              fit: BoxFit.contain,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (_, __, ___) => const Icon(Icons.menu_book_rounded,
                  color: primary, size: 32));
        }
        if (value is String && value.trim().isNotEmpty) {
          return Image.memory(_decodeBase64Image(value),
              fit: BoxFit.contain,
              width: double.infinity,
              height: double.infinity,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => const Icon(Icons.menu_book_rounded,
                  color: primary, size: 32));
        }
        if (value is List<int> && value.isNotEmpty) {
          return Image.memory(Uint8List.fromList(value),
              fit: BoxFit.contain,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (_, __, ___) => const Icon(Icons.menu_book_rounded,
                  color: primary, size: 32));
        }
      } catch (e) {
        debugPrint('Could not decode book cover: $e');
      }
      return const Icon(Icons.menu_book_rounded, color: primary, size: 32);
    }

    return InkWell(
      onTap: stock <= 0
          ? null
          : () => setState(() {
        _advertisementOrderMode = false;
        _sourceAdvertisementId = null;
        _sourceAdvertisementTitle = null;
        _advertisementClickedAt = null;
        if (selected) {
          selectedBooks.remove(id);
          selectedBookData.remove(id);
        } else {
          selectedBooks[id] = 1;
          selectedBookData[id] = Map<String, dynamic>.from(data);
        }
      }),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(11),
        constraints: const BoxConstraints(minHeight: 250),
        decoration: BoxDecoration(
          color: selected ? primary.withValues(alpha: 0.055) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? primary : borderColor,
            width: selected ? 1.6 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: dark.withValues(alpha: selected ? 0.08 : 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: Icon(
                selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                color: selected ? primary : borderColor,
                size: 20,
              ),
            ),
            GestureDetector(
              onTap: images
                  .where((e) => e != null && e.toString().trim().isNotEmpty)
                  .isEmpty
                  ? null
                  : () => _showBookImagesDialog(name, images, imageWidget),
              child: Container(
                height: 110,
                width: double.infinity,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF5F8),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
// Keep one cover visible on the book card; open it to see all uploaded images.
                    imageWidget(images.firstWhere(
                          (e) => e != null && e.toString().trim().isNotEmpty,
                      orElse: () => null,
                    )),
                    if (images
                        .where((e) =>
                    e != null && e.toString().trim().isNotEmpty)
                        .length >
                        1)
                      Positioned(
                        right: 7,
                        bottom: 7,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(
                            color: dark.withValues(alpha: 0.82),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.photo_library_outlined,
                                  color: Colors.white, size: 14),
                              const SizedBox(width: 4),
                              Text(
                                '${images.where((e) => e != null && e.toString().trim().isNotEmpty).length} photos · View',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 9),
            Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: dark,
                fontSize: 12,
                height: 1.25,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (author.trim().isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                author,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: const Color(0xFF52677C),
                  fontSize: 10,
                ),
              ),
            ],
            const SizedBox(height: 7),
            Text(
              '₹${price.toStringAsFixed(2)}',
              style: const TextStyle(
                color: dark,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              stock > 0 ? '$stock available' : 'Out of Stock',
              style: TextStyle(
                color: stock > 0 ? Colors.green : Colors.red,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            if (stock > 0)
              Container(
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F9FC),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: selected ? primary : borderColor,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        iconSize: 17,
                        onPressed: !selected
                            ? null
                            : () => setState(() {
                          if (quantity <= 1) {
                            selectedBooks.remove(id);
                            selectedBookData.remove(id);
                          } else {
                            selectedBooks[id] = quantity - 1;
                          }
                        }),
                        icon: const Icon(Icons.remove_rounded),
                        color: primary,
                      ),
                    ),
                    Text(
                      '$quantity',
                      style: const TextStyle(
                        color: dark,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Expanded(
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        iconSize: 17,
                        onPressed: quantity >= stock
                            ? null
                            : () => setState(() {
                          if (!selected) {
                            selectedBookData[id] =
                            Map<String, dynamic>.from(data);
                          }
                          selectedBooks[id] = quantity + 1;
                        }),
                        icon: const Icon(Icons.add_rounded),
                        color: primary,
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

// ============================================================
// ORDER SUMMARY
// ============================================================

  Widget _buildOrderSummary() {
    int selectedTitles = 0;
    int totalQuantity = 0;
    double totalAmount = 0;
    final List<Widget> itemWidgets = [];

    for (final entry in selectedBooks.entries) {
      final String id = entry.key;
      final int qty = entry.value;
      final data = selectedBookData[id];
      if (qty <= 0 || data == null) continue;

      final String name = (data['name'] ?? 'Book').toString();
      final double price = _toDouble(data['price']);
      final int stock = _toInt(data['stock']);
      final double lineTotal = price * qty;

      selectedTitles++;
      totalQuantity += qty;
      totalAmount += lineTotal;

      itemWidgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F9FC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: const TextStyle(
                        color: dark,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '₹${lineTotal.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: primary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    '₹${price.toStringAsFixed(2)} each',
                    style: const TextStyle(
                      color: const Color(0xFF52677C),
                      fontSize: 11,
                    ),
                  ),
                  const Spacer(),
                  _summaryQtyButton(
                    icon: Icons.remove_rounded,
                    onPressed: () {
                      setState(() {
                        final current = selectedBooks[id] ?? 0;
                        if (current <= 1) {
                          selectedBooks.remove(id);
                          selectedBookData.remove(id);
                        } else {
                          selectedBooks[id] = current - 1;
                        }
                      });
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      '$qty',
                      style: const TextStyle(
                        color: dark,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  _summaryQtyButton(
                    icon: Icons.add_rounded,
                    onPressed: qty >= stock
                        ? null
                        : () {
                      setState(() {
                        selectedBooks[id] = (selectedBooks[id] ?? 0) + 1;
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () {
                      setState(() {
                        selectedBooks.remove(id);
                        selectedBookData.remove(id);
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.red,
                        size: 19,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    if (totalQuantity == 0) {
      return _card(
        title: 'Order Summary',
        subtitle: 'Your selected books will appear here',
        icon: Icons.shopping_cart_outlined,
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 15),
          child: Center(
            child: Text(
              'No books selected',
              style: TextStyle(color: const Color(0xFF52677C)),
            ),
          ),
        ),
      );
    }

    return _card(
      title: 'Order Summary',
      subtitle: 'You can change quantity or remove books here',
      icon: Icons.shopping_cart_outlined,
      child: Column(
        children: [
          ...itemWidgets,
          const Divider(height: 25, color: borderColor),
          Row(
            children: [
              _summaryBox(
                title: 'Book Titles',
                value: '$selectedTitles',
              ),
              const SizedBox(width: 10),
              _summaryBox(
                title: 'Total Quantity',
                value: '$totalQuantity',
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Text(
                'Estimated Total',
                style: TextStyle(
                  color: dark,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                '₹${totalAmount.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: primary,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryQtyButton({
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: onPressed == null
              ? const Color(0xFF52677C).withOpacity(0.08)
              : primary.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: onPressed == null
                ? const Color(0xFFD1D5DB)
                : primary.withOpacity(0.25),
          ),
        ),
        child: Icon(
          icon,
          size: 18,
          color: onPressed == null ? const Color(0xFF52677C) : primary,
        ),
      ),
    );
  }

  Widget _summaryBox({
    required String title,
    required String value,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: primary,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: const Color(0xFF52677C),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

// ============================================================
// PAYMENT
// ============================================================

  Widget _buildPaymentSection() {
    double totalAmount = 0;
    for (final entry in selectedBooks.entries) {
      final data = selectedBookData[entry.key];
      if (data == null || entry.value <= 0) continue;
      totalAmount += _toDouble(data['price']) * entry.value;
    }

    return _card(
      title: 'Payment',
      subtitle: 'Pay using any UPI app',
      icon: Icons.account_balance_wallet_outlined,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: primary.withValues(alpha: 0.18)),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Total Payable',
                    style: TextStyle(
                      color: dark,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '₹${totalAmount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: primary,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed:
              totalAmount <= 0 ? null : () => _openUpiPayment(totalAmount),
              icon: const Icon(Icons.account_balance_wallet_rounded),
              label: const Text(
                'PAY WITH UPI',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: dark,
                disabledBackgroundColor: primary.withValues(alpha: 0.35),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
            ),
          ),
          const SizedBox(height: 9),
          const Text(
            'On mobile, tap the button above to open a UPI app.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: const Color(0xFF52677C),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(child: Divider(color: borderColor)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'OR',
                  style: TextStyle(
                    color: const Color(0xFF52677C),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Expanded(child: Divider(color: borderColor)),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Scan QR & Pay using any UPI App',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: dark,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Google Pay • PhonePe • Paytm • BHIM • Bank UPI Apps',
            textAlign: TextAlign.center,
            style: TextStyle(color: const Color(0xFF52677C), fontSize: 11),
          ),
          const SizedBox(height: 16),
          Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor),
              ),
              child: Image.asset(
                'assets/images/payment_qr.jpg',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Padding(
                    padding: EdgeInsets.all(25),
                    child: Text(
                      'Payment QR not found. Add payment_qr.jpg to assets/images/.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.red),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'UPI ID: markaz1@fbl',
            style: TextStyle(
              color: dark,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFEAFBFD),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFF16CFE0),
                width: 1.4,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.receipt_long_rounded,
                      color: Color(0xFF087A86),
                      size: 22,
                    ),
                    SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'PAYMENT SCREENSHOT',
                        style: TextStyle(
                          color: Color(0xFF10233F),
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'After making the payment, attach your payment screenshot here.',
                  style: TextStyle(
                    color: Color(0xFF52677C),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: isCompressingPaymentScreenshot
                        ? null
                        : _pickAndCompressPaymentScreenshot,
                    icon: isCompressingPaymentScreenshot
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(
                      isCompressingPaymentScreenshot
                          ? 'COMPRESSING IMAGE...'
                          : paymentScreenshotBytes == null
                          ? 'ADD PAYMENT SCREENSHOT'
                          : 'CHANGE PAYMENT SCREENSHOT',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF087F8C),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFF9BBCC0),
                      disabledForegroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                if (paymentScreenshotBytes != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      color: Colors.white,
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      child: Image.memory(
                        paymentScreenshotBytes!,
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () =>
                          setState(() => paymentScreenshotBytes = null),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('REMOVE IMAGE'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.red.shade700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: paymentCompleted
                  ? Colors.green.withValues(alpha: 0.07)
                  : const Color(0xFFF5F9FC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: paymentCompleted
                    ? Colors.green.withValues(alpha: 0.30)
                    : borderColor,
              ),
            ),
            child: CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: paymentCompleted,
              activeColor: Colors.green,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text(
                'I have completed the payment',
                style: TextStyle(
                  color: dark,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: const Text(
                'Payment will be verified by Markaz Sanabilul Uloom.',
                style: TextStyle(color: const Color(0xFF52677C), fontSize: 11),
              ),
              onChanged: totalAmount <= 0
                  ? null
                  : (value) {
                setState(() {
                  paymentCompleted = value ?? false;
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndCompressPaymentScreenshot() async {
    try {
      setState(() => isCompressingPaymentScreenshot = true);
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 100,
      );
      if (picked == null) return;

      final originalBytes = await picked.readAsBytes();
      final decoded = img.decodeImage(originalBytes);
      if (decoded == null) {
        _message('Could not read the selected image.', error: true);
        return;
      }

// Resize and reduce JPEG quality until the stored image is compact.
      img.Image resized = decoded;
      if (resized.width > 1400 || resized.height > 1400) {
        resized = img.copyResize(
          resized,
          width: resized.width >= resized.height ? 1400 : null,
          height: resized.height > resized.width ? 1400 : null,
        );
      }

      Uint8List? compressed;
      for (final quality in [78, 68, 58, 48, 38, 30]) {
        final encoded = img.encodeJpg(resized, quality: quality);
        if (encoded.length <= 300 * 1024) {
          compressed = Uint8List.fromList(encoded);
          break;
        }
      }
      if (compressed == null) {
// A second smaller pass for unusually large screenshots.
        resized = img.copyResize(resized, width: 900);
        for (final quality in [55, 45, 35, 25]) {
          final encoded = img.encodeJpg(resized, quality: quality);
          if (encoded.length <= 300 * 1024) {
            compressed = Uint8List.fromList(encoded);
            break;
          }
        }
      }
      if (compressed == null) {
        _message('Image could not be compressed small enough. Try another image.',
            error: true);
        return;
      }

      if (!mounted) return;
      setState(() => paymentScreenshotBytes = compressed);
      _message(
        'Screenshot ready (${(compressed.length / 1024).toStringAsFixed(0)} KB).',
      );
    } catch (e) {
      _message('Could not select screenshot: $e', error: true);
    } finally {
      if (mounted) setState(() => isCompressingPaymentScreenshot = false);
    }
  }

  Future<void> _openUpiPayment(double amount) async {
    if (amount <= 0) {
      _message(
        'Please select at least one book before making payment.',
        error: true,
      );
      return;
    }

    final String upiLink = 'upi://pay'
        '?pa=${Uri.encodeComponent('markaz1@fbl')}'
        '&pn=${Uri.encodeComponent('MARKAZ SANABILUL ULOOM')}'
        '&am=${Uri.encodeComponent(amount.toStringAsFixed(2))}'
        '&cu=INR'
        '&tn=${Uri.encodeComponent('Book Order Payment')}';

    final Uri upiUri = Uri.parse(upiLink);

    try {
      bool launched = false;

      if (kIsWeb) {
// A direct user-click launch is the most compatible approach for
// custom UPI schemes on mobile browsers.
        launched = await launchUrl(
          upiUri,
          mode: LaunchMode.platformDefault,
          webOnlyWindowName: '_self',
        );
      } else {
        launched = await launchUrl(
          upiUri,
          mode: LaunchMode.externalApplication,
        );
      }

      if (!launched && mounted) {
        _showUpiFallback(amount);
      }
    } catch (_) {
      if (!mounted) return;
      _showUpiFallback(amount);
    }
  }

  void _showUpiFallback(double amount) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Open UPI App'),
        content: Text(
          'Your browser could not open a UPI app automatically.\n\n'
              'Please scan the QR code shown on this page and pay '
              '₹${amount.toStringAsFixed(2)}.\n\n'
              'After payment, return here and confirm the payment.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

// ============================================================
// NOTES
// ============================================================

  Widget _buildNotes() {
    return _card(
      title: 'Additional Information',
      subtitle: 'Optional',
      icon: Icons.notes_rounded,
      child: _field(
        controller: notesController,
        label: 'Notes / Special Instructions',
        icon: Icons.edit_note_rounded,
        maxLines: 4,
      ),
    );
  }

// ============================================================
// CONFIRMATION
// ============================================================

  Widget _buildConfirmation() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: borderColor,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: confirmDetails,
            activeColor: primary,
            onChanged: (value) {
              setState(() {
                confirmDetails = value ?? false;
              });
            },
          ),
          const SizedBox(width: 5),
          const Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'I have checked my contact details, address '
                    'and selected books.',
                style: TextStyle(
                  color: dark,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

// ============================================================
// SUBMIT BUTTON
// ============================================================

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: ElevatedButton.icon(
        onPressed: isSubmitting ? null : _submitOrder,
        style: ElevatedButton.styleFrom(
          backgroundColor: dark,
          foregroundColor: Colors.white,
          disabledBackgroundColor: primary.withValues(alpha: 0.55),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
          elevation: 0,
        ),
        icon: isSubmitting
            ? const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: Colors.white,
          ),
        )
            : const Icon(
          Icons.shopping_cart_checkout_rounded,
        ),
        label: Text(
          isSubmitting ? 'SUBMITTING ORDER...' : 'PLACE ORDER',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }

// ============================================================
// SUBMIT ORDER
// ============================================================

  Future<void> _submitOrder() async {
    final String name = nameController.text.trim();

    final String phone = phoneController.text.trim();

    final String place = placeController.text.trim();

    setState(() {
      showValidationErrors = true;
    });

    final requiredFields = <String, String>{
      'Full Name': nameController.text.trim(),
      'WhatsApp / Mobile Number': phoneController.text.trim(),
      'House / Building Name': houseController.text.trim(),
      'Place': placeController.text.trim(),
      'Post Office': postOfficeController.text.trim(),
      'District': districtController.text.trim(),
      'State': stateController.text.trim(),
      'PIN Code': pinCodeController.text.trim(),
    };

    for (final entry in requiredFields.entries) {
      if (entry.value.isEmpty) {
        _message('Please fill ${entry.key}.', error: true);
        return;
      }
    }

    final cleanedPin = pinCodeController.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanedPin.length != 6) {
      _message(
        'Please enter a valid 6-digit PIN Code.',
        error: true,
      );
      return;
    }

    if (name.isEmpty) {
      _message(
        'Please enter your full name.',
        error: true,
      );
      return;
    }

    if (phone.isEmpty) {
      _message(
        'Please enter your WhatsApp / Mobile Number.',
        error: true,
      );
      return;
    }

    final String cleanedPhone = phone.replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );

    if (cleanedPhone.length < 10) {
      _message(
        'Please enter a valid mobile number.',
        error: true,
      );
      return;
    }

    if (place.isEmpty) {
      _message(
        'Please enter your place.',
        error: true,
      );
      return;
    }

    if (selectedBooks.isEmpty) {
      _message(
        'Please select at least one book.',
        error: true,
      );
      return;
    }

    if (!confirmDetails) {
      _message(
        'Please confirm that you have checked your order details.',
        error: true,
      );
      return;
    }

    if (!paymentCompleted) {
      _message(
        'Please complete the payment and tick "I have completed the payment".',
        error: true,
      );
      return;
    }

    if (paymentScreenshotBytes == null) {
      _message('Please add your payment screenshot.', error: true);
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      final List<Map<String, dynamic>> orderItems = [];
      double totalAmount = 0;
      int totalQuantity = 0;

      for (final entry in selectedBooks.entries) {
        final String id = entry.key;
        final int qty = entry.value;
        final data = selectedBookData[id];
        if (qty <= 0 || data == null) continue;

        final int stock = _toInt(data['stock']);
        final String bookName = (data['name'] ?? 'Book').toString();

        if (stock < qty) {
          throw Exception(
            '$bookName has only $stock available.',
          );
        }

        final double price = _toDouble(data['price']);
        final double lineTotal = price * qty;

        totalAmount += lineTotal;
        totalQuantity += qty;

        orderItems.add({
          'bookId': id,
          'name': bookName,
          'author': (data['author'] ?? '').toString(),
          'mainCategory': (data['mainCategory'] ?? '').toString(),
          'subCategory': (data['subCategory'] ?? '').toString(),
          'category': (data['subCategory'] ?? '').toString().trim().isEmpty
              ? (data['mainCategory'] ?? '').toString()
              : '${(data['mainCategory'] ?? '').toString()} • ${(data['subCategory'] ?? '').toString()}',
          'price': price,
          'originalPrice': _toDouble(data['originalPrice'] ?? price),
          'offerDiscount': _toDouble(data['offerDiscount']),
          'advertisementId': (data['advertisementId'] ?? '').toString(),
          'quantity': qty,
          'total': lineTotal,
        });
      }

      if (orderItems.isEmpty) {
        throw Exception(
          'No valid books were selected.',
        );
      }

      final orderReference =
      FirebaseFirestore.instance.collection('book_orders').doc();

// Generate a sequential public order number safely.
// The first order number will be MSU00100; later orders increment by 1.
      final counterReference = FirebaseFirestore.instance
          .collection('app_counters')
          .doc('book_order_sequence');

      late final String orderNumber;

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final counterSnapshot = await transaction.get(counterReference);
        final int lastNumber = counterSnapshot.exists
            ? ((counterSnapshot.data()?['lastOrderNumber'] as num?)?.toInt() ??
            99)
            : 99;
        final int nextNumber = lastNumber + 1;

        orderNumber = 'MSU${nextNumber.toString().padLeft(5, '0')}';

        transaction.set(
            counterReference,
            {
              'lastOrderNumber': nextNumber,
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true));

        transaction.set(orderReference, {
// ORDER: keep one public number for order and billing screens.
          'orderNumber': orderNumber,
          'orderNo': orderNumber,
          'billNumber': orderNumber,
          'status': 'new',
          'source': 'customer_web',
          'orderSource': _sourceAdvertisementId == null ? 'direct' : 'advertisement',
          'advertisementId': _sourceAdvertisementId,
          'advertisementTitle': _sourceAdvertisementTitle,
          'advertisementClickedAt': _advertisementClickedAt == null
              ? null
              : Timestamp.fromDate(_advertisementClickedAt!),

// CUSTOMER
          'customerName': name,
          'phone': phone,
          'alternativePhone': alternativePhoneController.text.trim(),

// ADDRESS
          'houseBuilding': houseController.text.trim(),

          'place': placeController.text.trim(),

          'postOffice': postOfficeController.text.trim(),

          'district': districtController.text.trim(),

          'state': stateController.text.trim(),

          'pinCode': pinCodeController.text.trim(),

// BOOKS
          'items': orderItems,

          'totalQuantity': totalQuantity,

          'totalAmount': totalAmount,

// NOTES
          'notes': notesController.text.trim(),

// PAYMENT
          'paymentMethod': 'upi_qr',
          'paymentStatus': 'verification_pending',
          'paymentDeclaredCompleted': true,
          'paymentScreenshotBase64': base64Encode(paymentScreenshotBytes!),
          'paymentScreenshotMimeType': 'image/jpeg',
          'paymentScreenshotSize': paymentScreenshotBytes!.length,
          'upiId': 'markaz1@fbl',

// TIME
          'createdAt': FieldValue.serverTimestamp(),

          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      if (!mounted) return;

      setState(() {
        isSubmitting = false;
      });

      await _showSuccessDialog(
        orderNumber: orderNumber,
        customerName: name,
        totalQuantity: totalQuantity,
        totalAmount: totalAmount,
      );

      if (!mounted) return;

      _clearForm();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSubmitting = false;
      });

      _message(
        'Order could not be submitted.\n$e',
        error: true,
      );
    }
  }

// ============================================================
// SUCCESS DIALOG
// ============================================================

  Future<void> _showSuccessDialog({
    required String orderNumber,
    required String customerName,
    required int totalQuantity,
    required double totalAmount,
  }) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.green.withValues(alpha: 0.10),
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: Colors.green,
                    size: 60,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Order Submitted!',
                  style: TextStyle(
                    color: dark,
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Thank you, $customerName',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: const Color(0xFF52677C),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: lightBg,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: borderColor,
                    ),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'ORDER NUMBER',
                        style: TextStyle(
                          color: const Color(0xFF52677C),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      SelectableText(
                        orderNumber,
                        style: const TextStyle(
                          color: primary,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 15),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Quantity',
                            style: TextStyle(
                              color: const Color(0xFF52677C),
                            ),
                          ),
                          Text(
                            '$totalQuantity',
                            style: const TextStyle(
                              color: dark,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Estimated Total',
                            style: TextStyle(
                              color: const Color(0xFF52677C),
                            ),
                          ),
                          Text(
                            '₹${totalAmount.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: primary,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 17),
                const Text(
                  'We have received your book order. '
                      'We will contact you by phone or WhatsApp '
                      'to confirm the order.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF52677C),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'DONE',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

// ============================================================
// CLEAR FORM
// ============================================================

  void _clearForm() {
    nameController.clear();
    phoneController.clear();
    alternativePhoneController.clear();

    houseController.clear();
    placeController.clear();
    postOfficeController.clear();
    districtController.clear();
    stateController.clear();
    pinCodeController.clear();

    notesController.clear();
    searchController.clear();

    setState(() {
      selectedBooks.clear();
      selectedBookData.clear();
      _advertisementOrderMode = false;
      showValidationErrors = false;
      searchText = '';
      selectedMainCategory = 'ALL';
      selectedSubCategory = 'ALL';
      confirmDetails = false;
      paymentCompleted = false;
      paymentScreenshotBytes = null;
      _sourceAdvertisementId = null;
      _sourceAdvertisementTitle = null;
      _advertisementClickedAt = null;
    });
  }

// ============================================================
// CARD
// ============================================================

  Widget _card({
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 16 : 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: borderColor,
        ),
        boxShadow: [
          BoxShadow(
            color: dark.withValues(alpha: 0.07),
            blurRadius: 20,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: primary.withValues(alpha: 0.10),
                ),
                child: Icon(
                  icon,
                  color: primary,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: dark,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: const Color(0xFF52677C),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(
            height: 1,
            color: borderColor,
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }

// ============================================================
// TEXT FIELD
// ============================================================

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    final bool requiredField = label.contains('*');
    final bool hasError =
        showValidationErrors && requiredField && controller.text.trim().isEmpty;

    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      onChanged: (_) {
        if (showValidationErrors) setState(() {});
      },
      style: const TextStyle(
        color: dark,
      ),
      decoration: InputDecoration(
        labelText: label,
        errorText: hasError ? 'This field is required' : null,
        labelStyle: TextStyle(
          color: hasError ? Colors.red : const Color(0xFF52677C),
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        prefixIcon: Icon(
          icon,
          color: primary,
        ),
        filled: true,
        fillColor: const Color(0xFFF5F9FC),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: borderColor,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: primary,
            width: 1.5,
          ),
        ),
      ),
    );
  }

// ============================================================
// MESSAGE
// ============================================================

  void _message(
      String text, {
        bool error = false,
      }) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: error ? Colors.red.shade700 : primary,
        content: Text(text),
      ),
    );
  }

// ============================================================
// HELPERS
// ============================================================

  int _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(
      value?.toString() ?? '',
    ) ??
        0;
  }

  double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(
      value?.toString() ?? '',
    ) ??
        0;
  }
}
