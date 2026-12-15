import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:audioplayers/audioplayers.dart';

import 'firebase_options.dart';

// ============================================================
// SCREEN IMPORTS
// ============================================================

import 'screens/dashboard_screen.dart';
import 'screens/books_screen.dart';
import 'screens/billing_screen.dart';
import 'screens/book_orders_screen.dart';
import 'screens/customers_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/advertisements_screen.dart';
import 'screens/expenses_screen.dart';
import 'screens/sanabil_splash_screen.dart';
import 'screens/customer_order_screen.dart';
import 'screens/online_services_home_screen.dart';
import 'screens/course_registration_admin_screen.dart';
import 'screens/other_activities_admin_screen.dart';
import 'screens/exam_management_screen.dart';

import 'widgets/sidebar.dart';

// ============================================================
// GLOBAL NAVIGATOR
// ============================================================

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// ============================================================
// GLOBAL ADMIN NAVIGATION INDEX
// ============================================================

final ValueNotifier<int> currentAdminIndex = ValueNotifier<int>(0);

// One-time handoff from Book Orders to Billing.
String? pendingBookOrderId;

// ============================================================
// MAIN
// ============================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MarkazApp());
}

// ============================================================
// MARKAZ APP
// ============================================================

class MarkazApp extends StatefulWidget {
  const MarkazApp({super.key});

  @override
  State<MarkazApp> createState() => _MarkazAppState();
}

class _MarkazAppState extends State<MarkazApp> {
  final AudioPlayer _notificationPlayer = AudioPlayer();

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _orderSubscription;

  final Set<String> _knownOrderIds = <String>{};

  bool _listenerReady = false;

  @override
  void initState() {
    super.initState();

// Customer website should not run admin notifications.
    if (!kIsWeb) {
      _startGlobalOrderListener();
    }
  }

  @override
  void dispose() {
    _orderSubscription?.cancel();
    _notificationPlayer.dispose();

    super.dispose();
  }

// ============================================================
// GLOBAL BOOK ORDER LISTENER
// ============================================================

  void _startGlobalOrderListener() {
    _orderSubscription =
        FirebaseFirestore.instance.collection('book_orders').snapshots().listen(
              (snapshot) async {
// Ignore existing orders when application starts.
            if (!_listenerReady) {
              _knownOrderIds.addAll(
                snapshot.docs.map(
                      (doc) => doc.id,
                ),
              );

              _listenerReady = true;
              return;
            }

// Listen only for newly added orders.
            for (final change in snapshot.docChanges) {
              if (change.type != DocumentChangeType.added) {
                continue;
              }

              final doc = change.doc;

              if (_knownOrderIds.contains(doc.id)) {
                continue;
              }

              _knownOrderIds.add(doc.id);

              await _showNewOrderNotification(
                documentId: doc.id,
                data: doc.data() ?? <String, dynamic>{},
              );
            }
          },
          onError: (Object error) {
            debugPrint(
              'Global order listener error: $error',
            );
          },
        );
  }

// ============================================================
// NEW ORDER NOTIFICATION
// ============================================================

  Future<void> _showNewOrderNotification({
    required String documentId,
    required Map<String, dynamic> data,
  }) async {
// ----------------------------------------------------------
// Notification sound
// ----------------------------------------------------------

    try {
      await _notificationPlayer.stop();

      await _notificationPlayer.play(
        AssetSource(
          'sounds/notification.mp3',
        ),
      );
    } catch (e) {
      debugPrint(
        'Notification sound error: $e',
      );
    }

// ----------------------------------------------------------
// Get navigator context
// ----------------------------------------------------------

    final context = navigatorKey.currentContext;

    if (context == null) {
      return;
    }

// ----------------------------------------------------------
// Order data
// ----------------------------------------------------------

    final String orderNumber = (data['orderNumber'] ?? documentId).toString();

    final String customerName = (data['customerName'] ?? 'Customer').toString();

    final String phone = (data['phone'] ?? '').toString();

    final int totalQuantity = _toInt(data['totalQuantity']);

    final double totalAmount = _toDouble(data['totalAmount']);

    if (!context.mounted) {
      return;
    }

// ----------------------------------------------------------
// Notification dialog
// ----------------------------------------------------------

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final screenWidth = MediaQuery.sizeOf(dialogContext).width;
        final compactDialog = screenWidth < 420;
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: const Color(0xFF16E6F4).withOpacity(.45),
            ),
          ),
          title: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF16E6F4).withOpacity(.10),
                  border: Border.all(
                    color: const Color(0xFF16E6F4).withOpacity(.30),
                  ),
                ),
                child: const Icon(
                  Icons.notifications_active_rounded,
                  color: Color(0xFF08AEBB),
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'NEW BOOK ORDER',
                  style: TextStyle(
                    color: Color(0xFF10233F),
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .5,
                  ),
                ),
              ),
            ],
          ),
          content: Container(
            width: screenWidth < 560 ? screenWidth * 0.72 : 430,
            constraints: BoxConstraints(
              maxWidth: 430,
              maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.58,
            ),
            padding: EdgeInsets.all(compactDialog ? 12 : 16),
            decoration: BoxDecoration(
              color: const Color(0xFFF4FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFCDE6EA),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _detailRow(
                  'Order',
                  orderNumber,
                ),
                _detailRow(
                  'Customer',
                  customerName,
                ),
                if (phone.trim().isNotEmpty)
                  _detailRow(
                    'Phone',
                    phone,
                  ),
                _detailRow(
                  'Quantity',
                  totalQuantity.toString(),
                ),
                _detailRow(
                  'Amount',
                  '₹${totalAmount.toStringAsFixed(2)}',
                ),
              ],
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(
            20,
            0,
            20,
            18,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(
                  dialogContext,
                ).pop();
              },
              child: const Text(
                'CLOSE',
                style: TextStyle(
                  color: Color(0xFF52677C),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(
                  dialogContext,
                ).pop();

// Book Orders page
                currentAdminIndex.value = 3;
              },
              icon: const Icon(
                Icons.visibility_outlined,
                size: 18,
              ),
              label: const Text(
                'VIEW ORDER',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF08AEBB),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

// ============================================================
// DETAIL ROW
// ============================================================

  Widget _detailRow(
      String title,
      String value,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              title,
              style: const TextStyle(
                color: Color(0xFF52677C),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Color(0xFF10233F),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

// ============================================================
// INTEGER CONVERTER
// ============================================================

  int _toInt(dynamic value) {
    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(
      value?.toString() ?? '',
    ) ??
        0;
  }

// ============================================================
// DOUBLE CONVERTER
// ============================================================

  double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(
      value?.toString() ?? '',
    ) ??
        0;
  }

// ============================================================
// MATERIAL APP
// ============================================================

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,

      debugShowCheckedModeBanner: false,

      title: 'MARKAZ SANABILUL ULOOM',

      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF5FAFC),
        hoverColor: const Color(0x1408AEBB),
        highlightColor: const Color(0x1A08AEBB),
        splashColor: const Color(0x2608AEBB),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF08AEBB),
          brightness: Brightness.light,
        ),
        fontFamily: 'NotoSans',
      ),

// --------------------------------------------------------
// WEB = CUSTOMER ORDER PAGE
// DESKTOP/WINDOWS = ADMIN SPLASH
// --------------------------------------------------------

      home: kIsWeb
          ? const OnlineServicesHomeScreen()
          : const SanabilSplashScreen(nextScreen: AdminMainLayout()),
    );
  }
}

// ============================================================
// PREMIUM ANIMATED SPLASH SCREEN
// ============================================================

class PremiumAnimatedSplashScreen extends StatefulWidget {
  const PremiumAnimatedSplashScreen({
    super.key,
  });

  @override
  State<PremiumAnimatedSplashScreen> createState() =>
      _PremiumAnimatedSplashScreenState();
}

class _PremiumAnimatedSplashScreenState
    extends State<PremiumAnimatedSplashScreen> with TickerProviderStateMixin {
  late AnimationController _logoController;

  late AnimationController _pulseController;

  late AnimationController _progressController;

  late AnimationController _shimmerController;
  late AnimationController _typeController;

  late Animation<double> _scaleAnimation;

  late Animation<double> _fadeAnimation;

  late Animation<double> _slideAnimation;

  bool _goToMain = false;

  @override
  void initState() {
    super.initState();

// ----------------------------------------------------------
// Logo animation
// ----------------------------------------------------------

    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _scaleAnimation = Tween<double>(
      begin: .5,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: Curves.easeOutBack,
      ),
    );

    _fadeAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: Curves.easeIn,
      ),
    );

    _slideAnimation = Tween<double>(
      begin: 40,
      end: 0,
    ).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: Curves.easeOutCubic,
      ),
    );

// ----------------------------------------------------------
// Pulse animation
// ----------------------------------------------------------

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(
      reverse: true,
    );

// ----------------------------------------------------------
// Loading progress
// ----------------------------------------------------------

    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3100),
    );

    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat();

    _typeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    );

    _logoController.forward();
    _progressController.forward();

    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) _typeController.forward();
    });

// ----------------------------------------------------------
// Open admin panel
// ----------------------------------------------------------

    Timer(
      const Duration(milliseconds: 3400),
          () {
        if (!mounted) return;

        setState(() {
          _goToMain = true;
        });
      },
    );
  }

  @override
  void dispose() {
    _logoController.dispose();
    _pulseController.dispose();
    _progressController.dispose();
    _shimmerController.dispose();
    _typeController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 750),
      switchInCurve: Curves.easeInOutCubic,
      switchOutCurve: Curves.easeInOutCubic,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(
              begin: .96,
              end: 1,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: _goToMain
          ? const AdminMainLayout(
        key: ValueKey(
          'main_layout',
        ),
      )
          : _buildSplashContent(),
    );
  }

// ============================================================
// SPLASH CONTENT
// ============================================================

  Widget _buildSplashContent() {
    const Color slateNavy = Color(0xFF0D2542);
    const Color cyan = Color(0xFF16E6F4);
    const String title = 'MARKAZ SANABILUL ULOOM';

    final size = MediaQuery.sizeOf(context);
    final compact = size.width < 600;
    final logoOuter = compact ? 140.0 : 184.0;
    final logoInner = compact ? 112.0 : 148.0;
    final titleSize = compact ? (size.width < 360 ? 17.0 : 21.0) : 30.0;
    final barWidth = math.min(240.0, size.width - 64.0);

    return Scaffold(
      key: const ValueKey('splash_content'),
      backgroundColor: slateNavy,
      body: Stack(
        alignment: Alignment.center,
        children: [
          // Background glow
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              final pulse = _pulseController.value;
              return Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: .9 + (pulse * .3),
                    colors: [
                      const Color(0xFF1A4674).withOpacity(.6 + (pulse * .2)),
                      const Color(0xFF0B1E34),
                    ],
                  ),
                ),
              );
            },
          ),
          Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                  horizontal: compact ? 20 : 32, vertical: 16),
              child: AnimatedBuilder(
                animation: _logoController,
                builder: (context, child) => Opacity(
                  opacity: _fadeAnimation.value,
                  child: Transform.scale(
                      scale: _scaleAnimation.value, child: child),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Logo with moving shine
                    AnimatedBuilder(
                      animation: Listenable.merge(
                          [_pulseController, _shimmerController]),
                      builder: (context, child) {
                        final pulse = _pulseController.value;
                        final t = _shimmerController.value;
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: logoOuter + (pulse * 14),
                              height: logoOuter + (pulse * 14),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: cyan.withOpacity(.32 - (pulse * .14)),
                                  width: 2,
                                ),
                              ),
                            ),
                            Container(
                              width: logoInner,
                              height: logoInner,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: cyan.withOpacity(.40 + (pulse * .2)),
                                    blurRadius: 36 + (pulse * 16),
                                    spreadRadius: 4,
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: ShaderMask(
                                  blendMode: BlendMode.srcATop,
                                  shaderCallback: (rect) => LinearGradient(
                                    begin: Alignment(-1.8 + (3.6 * t), -1),
                                    end: Alignment(-0.6 + (3.6 * t), 1),
                                    colors: [
                                      Colors.transparent,
                                      Colors.white.withOpacity(.7),
                                      Colors.transparent,
                                    ],
                                    stops: const [0.0, 0.5, 1.0],
                                  ).createShader(rect),
                                  child: Image.asset(
                                    'assets/images/logo.png',
                                    fit: BoxFit.contain,
                                    errorBuilder: (context, error, stackTrace) {
                                      return const Icon(
                                        Icons.auto_stories_rounded,
                                        size: 90,
                                        color: cyan,
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    SizedBox(height: compact ? 24 : 38),

                    // Title typed letter by letter
                    AnimatedBuilder(
                      animation: _typeController,
                      builder: (context, child) {
                        final n = (_typeController.value * title.length)
                            .floor()
                            .clamp(0, title.length);
                        final style = TextStyle(
                          color: cyan,
                          fontSize: titleSize,
                          fontWeight: FontWeight.w900,
                          letterSpacing: compact ? 1.1 : 2,
                        );
                        return RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: style,
                            children: [
                              TextSpan(text: title.substring(0, n)),
                              TextSpan(
                                text: title.substring(n),
                                style:
                                style.copyWith(color: Colors.transparent),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),

                    // Subtitle fades in after the title is typed
                    AnimatedBuilder(
                      animation: _typeController,
                      builder: (context, child) {
                        final o = ((_typeController.value - 0.8) / 0.2)
                            .clamp(0.0, 1.0)
                            .toDouble();
                        return Opacity(
                          opacity: o,
                          child: Text(
                            'B O O K   B I L L I N G   S O F T W A R E',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: compact ? 9 : 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: compact ? 1.2 : 2.5,
                            ),
                          ),
                        );
                      },
                    ),
                    SizedBox(height: compact ? 30 : 48),

                    // Thin progress line
                    AnimatedBuilder(
                      animation: _progressController,
                      builder: (context, child) {
                        return Container(
                          width: barWidth,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F365A),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: _progressController.value
                                .clamp(0.0, 1.0)
                                .toDouble(),
                            child: Container(
                              decoration: BoxDecoration(
                                color: cyan,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                      color: cyan.withOpacity(.6),
                                      blurRadius: 8),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// PREMIUM ANIMATED TEXTURE BACKGROUND
// ============================================================

class AppAnimatedTextureBackground extends StatefulWidget {
  final Widget child;

  const AppAnimatedTextureBackground({
    super.key,
    required this.child,
  });

  @override
  State<AppAnimatedTextureBackground> createState() =>
      _AppAnimatedTextureBackgroundState();
}

class _AppAnimatedTextureBackgroundState
    extends State<AppAnimatedTextureBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _patternController;

  @override
  void initState() {
    super.initState();

    _patternController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _patternController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // base: soft ice-white to aqua gradient
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFF7FDFE),
                Color(0xFFE4F6F8),
                Color(0xFFF2FCFC),
              ],
            ),
          ),
        ),
        // flowing aqua waves (code-drawn, slow drift)
        AnimatedBuilder(
          animation: _patternController,
          builder: (context, child) {
            final t = _patternController.value * 2 * math.pi;
            return CustomPaint(
              size: Size.infinite,
              painter: _SoftWavePainter(shift: math.sin(t)),
            );
          },
        ),
        widget.child,
      ],
    );
  }

  Widget _buildGlow(
      Color color,
      double size,
      double opacity,
      ) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final responsiveSize = screenWidth < 600 ? size * 0.58 : size;
    return Container(
      width: responsiveSize,
      height: responsiveSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withOpacity(
              opacity,
            ),
            Colors.transparent,
          ],
        ),
      ),
    );
  }
}

// ============================================================
// GEOMETRIC MESH PAINTER
// ============================================================

class _ModernHexagonMeshPainter extends CustomPainter {
  final double progress;

  _ModernHexagonMeshPainter({
    required this.progress,
  });

  @override
  void paint(
      Canvas canvas,
      Size size,
      ) {
    final gridPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(
        0xFF38BDF8,
      ).withOpacity(.09);

    final nodePaint = Paint()
      ..style = PaintingStyle.fill
      ..color = const Color(
        0xFF16E6F4,
      ).withOpacity(.18);

    final spacing = size.width < 600 ? 112.0 : 88.0;

    final shiftX = progress * spacing;

    final shiftY = progress * spacing * .5;

    for (double x = -spacing; x < size.width + spacing; x += spacing) {
      for (double y = -spacing; y < size.height + spacing; y += spacing) {
        final cx = x + shiftX % spacing;

        final cy = y + shiftY % spacing;

// ------------------------------------------------------
// Diamond
// ------------------------------------------------------

        canvas.drawLine(
          Offset(
            cx - spacing * .4,
            cy,
          ),
          Offset(
            cx,
            cy - spacing * .4,
          ),
          gridPaint,
        );

        canvas.drawLine(
          Offset(
            cx,
            cy - spacing * .4,
          ),
          Offset(
            cx + spacing * .4,
            cy,
          ),
          gridPaint,
        );

        canvas.drawLine(
          Offset(
            cx + spacing * .4,
            cy,
          ),
          Offset(
            cx,
            cy + spacing * .4,
          ),
          gridPaint,
        );

        canvas.drawLine(
          Offset(
            cx,
            cy + spacing * .4,
          ),
          Offset(
            cx - spacing * .4,
            cy,
          ),
          gridPaint,
        );

// ------------------------------------------------------
// Animated node
// ------------------------------------------------------

        final nodePulse = (math.sin(
          progress * 2 * math.pi + (cx * .05 + cy * .05),
        ) +
            1) /
            2;

        canvas.drawCircle(
          Offset(cx, cy),
          1.8 + (nodePulse * 1.5),
          nodePaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(
      covariant _ModernHexagonMeshPainter oldDelegate,
      ) {
    return oldDelegate.progress != progress;
  }
}

// ============================================================
// PREMIUM ADMIN MAIN LAYOUT
// ============================================================

class AdminMainLayout extends StatefulWidget {
  const AdminMainLayout({
    super.key,
  });

  @override
  State<AdminMainLayout> createState() => _AdminMainLayoutState();
}

class _AdminMainLayoutState extends State<AdminMainLayout> {
// ============================================================
// ALL ADMIN SCREENS
// ============================================================

  final List<Widget> _adminScreens = [
    DashboardScreen(),
    BooksScreen(),
    BillingScreen(),
    BookOrdersScreen(),
    CustomersScreen(),
    ReportsScreen(),
    SettingsScreen(),
    AdvertisementsScreen(),
    ExpensesScreen(),
    CourseRegistrationAdminScreen(),
    OtherActivitiesAdminScreen(),
    ExamManagementScreen(),
  ];

  Widget _buildAdminScreen(int activeIndex) {
    if (activeIndex == 2) {
      final String? orderId = pendingBookOrderId;
      pendingBookOrderId = null;
      return BillingScreen(orderId: orderId);
    }
    return _adminScreens[activeIndex];
  }

  final GlobalKey<ScaffoldState> _mobileScaffoldKey =
  GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isMobile = constraints.maxWidth < 700;

        if (isMobile) {
          return Scaffold(
            key: _mobileScaffoldKey,
            backgroundColor: const Color(0xFFF5FAFC),
            drawerEnableOpenDragGesture: true,
            drawer: Drawer(
              width: constraints.maxWidth * 0.82 > 320
                  ? 320
                  : constraints.maxWidth * 0.82,
              backgroundColor: Colors.white,
              child: SafeArea(
                child: AppAnimatedTextureBackground(
                  child: ValueListenableBuilder<int>(
                    valueListenable: currentAdminIndex,
                    builder: (context, selectedIndex, child) {
                      return Sidebar(
                        selectedIndex: selectedIndex,
                        onMenuSelected: (index) {
                          currentAdminIndex.value = index;
                          _mobileScaffoldKey.currentState?.closeDrawer();
                        },
                      );
                    },
                  ),
                ),
              ),
            ),
            body: AppAnimatedTextureBackground(
              child: SafeArea(
                child: Column(
                  children: [
                    // Shared responsive mobile header, styled after Dashboard.
                    // Page content and page-specific information remain below.
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
                      child: Container(
                        height: 58,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(.94),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0xFF16E6F4).withOpacity(.22),
                          ),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              tooltip: 'Open menu',
                              onPressed: () =>
                                  _mobileScaffoldKey.currentState?.openDrawer(),
                              icon: const Icon(Icons.menu_rounded,
                                  color: Color(0xFF08AEBB), size: 26),
                            ),
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFF0B5366),
                                border: Border.all(
                                    color: const Color(0xFF16E6F4)
                                        .withOpacity(.6)),
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                  'assets/images/logo.png',
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.menu_book_rounded,
                                    color: Color(0xFF08AEBB),
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Container(
                                height: 40,
                                alignment: Alignment.centerLeft,
                                padding:
                                const EdgeInsets.symmetric(horizontal: 10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF5FAFC),
                                  borderRadius: BorderRadius.circular(11),
                                  border: Border.all(
                                      color: const Color(0xFF163A5E)),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.search,
                                        color: Color(0xFF9AA9BC), size: 20),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                          'Search books, authors or ISBN...',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              color: Color(0xFF9AA9BC),
                                              fontSize: 12)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                              stream: FirebaseFirestore.instance
                                  .collection('book_orders')
                                  .where('status', isEqualTo: 'new')
                                  .snapshots(),
                              builder: (context, snapshot) {
                                final count = snapshot.data?.docs.length ?? 0;
                                return Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    IconButton(
                                      tooltip: 'Notifications',
                                      onPressed: () =>
                                      currentAdminIndex.value = 3,
                                      icon: const Icon(
                                          Icons.notifications_active_rounded,
                                          color: Color(0xFF08AEBB),
                                          size: 24),
                                    ),
                                    if (count > 0)
                                      Positioned(
                                          right: 1,
                                          top: 0,
                                          child: Container(
                                            constraints: const BoxConstraints(
                                                minWidth: 17, minHeight: 17),
                                            alignment: Alignment.center,
                                            padding: const EdgeInsets.all(2),
                                            decoration: const BoxDecoration(
                                                color: Color(0xFF08AEBB),
                                                shape: BoxShape.circle),
                                            child: Text('$count',
                                                style: const TextStyle(
                                                    color: Color(0xFF00111C),
                                                    fontSize: 9,
                                                    fontWeight:
                                                    FontWeight.bold)),
                                          )),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: ValueListenableBuilder<int>(
                        valueListenable: currentAdminIndex,
                        builder: (context, activeIndex, child) {
                          return AnimatedSwitcher(
                            duration: const Duration(milliseconds: 350),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            child: KeyedSubtree(
                              key: ValueKey<int>(activeIndex),
                              child: _PremiumPageWrapper(
                                child: _buildAdminScreen(activeIndex),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // Preserve the existing Windows/desktop layout.
        return Scaffold(
          backgroundColor: const Color(0xFFF5FAFC),
          body: AppAnimatedTextureBackground(
            child: Row(
              children: [
                ValueListenableBuilder<int>(
                  valueListenable: currentAdminIndex,
                  builder: (context, selectedIndex, child) {
                    return Sidebar(
                      selectedIndex: selectedIndex,
                      onMenuSelected: (index) {
                        if (index == selectedIndex) return;
                        currentAdminIndex.value = index;
                      },
                    );
                  },
                ),
                Container(
                  width: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        const Color(0xFF16E6F4).withOpacity(.35),
                        const Color(0xFF16E6F4).withOpacity(.10),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: ValueListenableBuilder<int>(
                    valueListenable: currentAdminIndex,
                    builder: (context, activeIndex, child) {
                      return AnimatedSwitcher(
                        duration: const Duration(milliseconds: 500),
                        reverseDuration: const Duration(milliseconds: 300),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) {
                          final slide = Tween<Offset>(
                            begin: const Offset(.035, 0),
                            end: Offset.zero,
                          ).animate(
                            CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOutCubic,
                            ),
                          );
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: slide,
                              child: child,
                            ),
                          );
                        },
                        child: KeyedSubtree(
                          key: ValueKey<int>(activeIndex),
                          child: _PremiumPageWrapper(
                            child: _buildAdminScreen(activeIndex),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ============================================================
// PREMIUM PAGE WRAPPER
// ============================================================

class _PremiumPageWrapper extends StatelessWidget {
  final Widget child;

  const _PremiumPageWrapper({
    required this.child,
  });

  @override
  Widget build(
      BuildContext context,
      ) {
    // Keep each page Scaffold transparent so the single shared
    // AppAnimatedTextureBackground remains visible behind every screen.
    return RepaintBoundary(
      child: Theme(
        data: Theme.of(context).copyWith(
          scaffoldBackgroundColor: Colors.transparent,
          canvasColor: Colors.transparent,
        ),
        child: Material(
          color: Colors.transparent,
          child: child,
        ),
      ),
    );
  }
}

/// Soft aqua waves behind the whole admin panel (light theme).
class _SoftWavePainter extends CustomPainter {
  final double shift;
  const _SoftWavePainter({required this.shift});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, d = shift * 10;
    final rect = Offset.zero & size;

    Paint fill(List<Color> c) => Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: c,
      ).createShader(rect);

    // top-right swoosh
    final a = Path()
      ..moveTo(w * 0.52, 0)
      ..cubicTo(w * 0.72, h * 0.10 + d, w * 0.90, h * 0.02, w, h * 0.16)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(a, fill(const [Color(0x4019D9CF), Color(0x2219D9CF)]));
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.60, 0)
        ..cubicTo(w * 0.78, h * 0.08 + d, w * 0.92, h * 0.02, w, h * 0.10),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = Colors.white.withValues(alpha: 0.8),
    );

    // top-left corner
    final b = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.16, 0)
      ..cubicTo(w * 0.09, h * 0.04, w * 0.04, h * 0.07, 0, h * 0.13)
      ..close();
    canvas.drawPath(b, fill(const [Color(0x3319D9CF), Color(0x1119D9CF)]));

    // bottom-left wave
    final c = Path()
      ..moveTo(0, h * 0.80)
      ..cubicTo(w * 0.16, h * 0.72 - d, w * 0.34, h * 0.96, w * 0.56, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(c, fill(const [Color(0x3319D9CF), Color(0x0F19D9CF)]));

    // bottom-right wave
    final e = Path()
      ..moveTo(w * 0.58, h)
      ..cubicTo(w * 0.80, h * 0.88 + d, w * 0.92, h * 0.97, w, h * 0.85)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(e, fill(const [Color(0x2219D9CF), Color(0x3319D9CF)]));
  }

  @override
  bool shouldRepaint(covariant _SoftWavePainter old) => old.shift != shift;
}