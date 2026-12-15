import 'package:flutter/material.dart';
import 'premium_ui.dart';

class Sidebar extends StatefulWidget {
  final Function(int) onMenuSelected;
  final int selectedIndex;

  const Sidebar({
    super.key,
    required this.onMenuSelected,
    required this.selectedIndex,
  });

  @override
  State<Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final bool compact = screenWidth < 1100;
    final double sidebarWidth = screenWidth < 760 ? 210 : 240;

    return Container(
      width: sidebarWidth,
      decoration: const BoxDecoration(
        color: Colors.transparent,
        border: Border(
          right: BorderSide(
            color: Color(0x2216E6F4),
            width: 1,
          ),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight,
              ),
              child: IntrinsicHeight(
                child: Column(
                  children: [
                    SizedBox(height: compact ? 18 : 28),

// LOGO ONLY — larger, with no circular frame or text underneath.
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Image.asset(
                        'assets/images/logo.png',
                        width: compact ? 165 : 190,
                        height: compact ? 165 : 190,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return Icon(
                            Icons.menu_book_rounded,
                            size: compact ? 76 : 92,
                            color: const Color(0xFF079EAA),
                          );
                        },
                      ),
                    ),

                    SizedBox(height: compact ? 20 : 30),

                    SizedBox(height: compact ? 14 : 18),

                    // MENU ITEMS
                    _menuItem(
                      Icons.dashboard_rounded,
                      'Dashboard',
                      0,
                    ),
                    _menuItem(
                      Icons.import_contacts_rounded,
                      'Books',
                      1,
                    ),
                    _menuItem(
                      Icons.receipt_long_rounded,
                      'Billing',
                      2,
                    ),
                    _menuItem(
                      Icons.shopping_bag_outlined,
                      'Book Orders',
                      3,
                    ),
                    _menuItem(
                      Icons.people_alt_outlined,
                      'Customers',
                      4,
                    ),
                    _menuItem(
                      Icons.bar_chart_rounded,
                      'Reports',
                      5,
                    ),
                    _menuItem(
                      Icons.settings_outlined,
                      'Settings',
                      6,
                    ),
                    _menuItem(
                      Icons.campaign_outlined,
                      'Advertisements',
                      7,
                    ),
                    _menuItem(
                      Icons.account_balance_wallet_rounded,
                      'Accounts',
                      8,
                    ),
                    _menuItem(
                      Icons.school_rounded,
                      'Course Registrations',
                      9,
                    ),
                    _menuItem(
                      Icons.event_note_rounded,
                      'Other Activities',
                      10,
                    ),
                    _menuItem(
                      Icons.quiz_rounded,
                      'Exam Management',
                      11,
                    ),

                    const Spacer(),

// FOOTER
                    _buildFooter(),

                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

// MENU ITEM
  Widget _menuItem(
      IconData icon,
      String title,
      int index,
      ) {
    final bool active = widget.selectedIndex == index;
    final bool smallScreen = MediaQuery.sizeOf(context).width < 760;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: smallScreen ? 7 : 11,
        vertical: 3,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          gradient: active
              ? const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Color(0xFFBDF1F3),
              Color(0xFFE8F9FA),
            ],
          )
              : null,
          border: Border.all(
            color: active ? kCyan.withValues(alpha: 0.28) : Colors.transparent,
          ),
          boxShadow: active
              ? [
            BoxShadow(
              color: kCyan.withValues(alpha: 0.08),
              blurRadius: 18,
              spreadRadius: 1,
            ),
          ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              widget.onMenuSelected(index);
            },
            borderRadius: BorderRadius.circular(15),
            hoverColor: const Color(0x14079EAA),
            highlightColor: const Color(0x1A079EAA),
            focusColor: const Color(0x14079EAA),
            overlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
              if (states.contains(WidgetState.pressed)) {
                return const Color(0x26079EAA);
              }
              if (states.contains(WidgetState.hovered) ||
                  states.contains(WidgetState.focused)) {
                return const Color(0x14079EAA);
              }
              return Colors.transparent;
            }),
            splashColor: const Color(0x26079EAA),
            child: SizedBox(
              height: smallScreen ? 49 : 54,
              child: Row(
                children: [
// ACTIVE INDICATOR
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    width: active ? 4 : 0,
                    height: active ? 28 : 0,
                    decoration: BoxDecoration(
                      color: const Color(0xFF079EAA),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: active
                          ? [
                        BoxShadow(
                          color: kCyan.withValues(alpha: 0.65),
                          blurRadius: 10,
                        ),
                      ]
                          : null,
                    ),
                  ),

                  SizedBox(width: smallScreen ? 7 : 12),

// ICON
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 37,
                    height: 37,
                    decoration: BoxDecoration(
                      color: active
                          ? kCyan.withValues(alpha: 0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      icon,
                      color: active ? kCyan : const Color(0xFF52677C),
                      size: 21,
                    ),
                  ),

                  SizedBox(width: smallScreen ? 7 : 12),

// TITLE
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        color: active
                            ? const Color(0xFF075B65)
                            : const Color(0xFF52677C),
                        fontSize: 14,
                        fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),

// ACTIVE ARROW
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 250),
                    opacity: active ? 1 : 0,
                    child: const Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: Icon(
                        Icons.arrow_forward_ios_rounded,
                        color: Color(0xFF079EAA),
                        size: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

// FOOTER
  Widget _buildFooter() {
    final bool smallScreen = MediaQuery.sizeOf(context).width < 760;

    return Container(
      margin: EdgeInsets.fromLTRB(
        smallScreen ? 9 : 15,
        20,
        smallScreen ? 9 : 15,
        0,
      ),
      padding: EdgeInsets.all(
        smallScreen ? 9 : 13,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF8FA),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFD8EAF0),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.access_time_rounded,
                color: Color(0xFF079EAA),
                size: 15,
              ),
              const SizedBox(width: 8),
              Text(
                TimeOfDay.now().format(context),
                style: const TextStyle(
                  color: Color(0xFF52677C),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Container(
            height: 1,
            color: const Color(0xFFD8EAF0),
          ),
          const SizedBox(height: 8),
          const Text(
            'MARKAZ SANABILUL ULOOM',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF52677C),
              fontSize: 8,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'BOOK BILLING SOFTWARE',
            style: TextStyle(
              color: kCyan,
              fontSize: 7,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}
