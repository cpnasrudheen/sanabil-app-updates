import 'package:flutter/material.dart';

import 'customer_order_screen.dart';
import 'course_registration_screen.dart';
import 'exam_fee_payment_screen.dart';
import 'sanabil_exams_screen.dart';
import 'other_activities_customer_screen.dart';

class OnlineServicesHomeScreen extends StatelessWidget {
  const OnlineServicesHomeScreen({super.key});

  static const Color navy = Color(0xFF0D2542);
  static const Color cyan = Color(0xFF08AEBB);
  static const Color pale = Color(0xFFF5FAFC);

  void _openBookOrder(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const CustomerOrderScreen(),
      ),
    );
  }

  void _openCourseRegistration(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const CourseRegistrationScreen(),
      ),
    );
  }

  void _openExamFeePayment(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ExamFeePaymentScreen(),
      ),
    );
  }

  void _openSanabilExams(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const SanabilExamsScreen(),
      ),
    );
  }

  void _openOtherActivities(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const OtherActivitiesCustomerScreen(),
      ),
    );
  }

  void _showComingSoon(BuildContext context, String service) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$service will be available soon.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 600;

    // Keep two cards per row on phones; expand on larger screens.
    final columns = width >= 1200 ? 4 : (width >= 600 ? 2 : 2);

    final services = <_ServiceItem>[
      _ServiceItem(
        title: 'Sanabil Book Order',
        subtitle: 'Browse books and place your order',
        icon: Icons.menu_book_rounded,
        color: const Color(0xFF08AEBB),
        onTap: () => _openBookOrder(context),
        action: 'ORDER NOW',
      ),
      _ServiceItem(
        title: 'Course Registration',
        subtitle: 'Register for Sanabil courses',
        icon: Icons.school_rounded,
        color: const Color(0xFF3B82F6),
        onTap: () => _openCourseRegistration(context),
        action: 'REGISTER',
      ),
      _ServiceItem(
        title: 'Exam Fee Payment',
        subtitle: 'Pay fees for examinations',
        icon: Icons.assignment_rounded,
        color: const Color(0xFF8B5CF6),
        onTap: () => _openExamFeePayment(context),
        action: 'PAY FEE',
      ),
      _ServiceItem(
        title: 'Sanabil Exams',
        subtitle: 'View and attend published examinations',
        icon: Icons.quiz_rounded,
        color: const Color(0xFF0F9D78),
        onTap: () => _openSanabilExams(context),
        action: 'VIEW EXAMS',
      ),
      _ServiceItem(
        title: 'Other Activities',
        subtitle: 'Programs, camps and activities',
        icon: Icons.event_available_rounded,
        color: const Color(0xFFEA8A23),
        onTap: () => _openOtherActivities(context),
        action: 'VIEW',
      ),
    ];

    return Scaffold(
      backgroundColor: pale,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Container(
                    margin: EdgeInsets.fromLTRB(
                      compact ? 16 : 28,
                      compact ? 16 : 28,
                      compact ? 16 : 28,
                      0,
                    ),
                    padding: EdgeInsets.all(compact ? 22 : 34),
                    decoration: BoxDecoration(
                      color: navy,
                      borderRadius: BorderRadius.circular(26),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF0D2542), Color(0xFF153C61)],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: compact ? 54 : 68,
                              height: compact ? 54 : 68,
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(.10),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: const Color(0xFF16E6F4).withOpacity(.35),
                                ),
                              ),
                              child: Image.asset(
                                'assets/images/logo.png',
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.auto_stories_rounded,
                                  color: Color(0xFF16E6F4),
                                  size: 34,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            const Expanded(
                              child: Text(
                                'MARKAZ SANABILUL ULOOM',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: .5,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: compact ? 26 : 36),
                        const Text(
                          'SANABIL ONLINE SERVICES',
                          style: TextStyle(
                            color: Color(0xFF16E6F4),
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'How can we help you?',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: compact ? 27 : 38,
                            fontWeight: FontWeight.w900,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Choose a service to continue.',
                          style: TextStyle(
                            color: Colors.white.withOpacity(.75),
                            fontSize: compact ? 14 : 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    compact ? 16 : 28,
                    26,
                    compact ? 16 : 28,
                    16,
                  ),
                  sliver: SliverGrid(
                    delegate: SliverChildBuilderDelegate(
                          (context, index) => _ServiceCard(
                        item: services[index],
                        compact: compact,
                      ),
                      childCount: services.length,
                    ),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: compact ? 12 : 16,
                      mainAxisSpacing: compact ? 12 : 16,
                      mainAxisExtent: compact ? 190 : 210,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      compact ? 16 : 28,
                      8,
                      compact ? 16 : 28,
                      26,
                    ),
                    child: Text(
                      '© Markaz Sanabilul Uloom',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: navy.withOpacity(.55),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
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
}

class _ServiceItem {
  const _ServiceItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    required this.action,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String action;
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.item, required this.compact});

  final _ServiceItem item;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: EdgeInsets.all(compact ? 12 : 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFE0EDF1)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x080D2542),
                blurRadius: 18,
                offset: Offset(0, 7),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: compact ? 36 : 48,
                    height: compact ? 36 : 48,
                    decoration: BoxDecoration(
                      color: item.color.withOpacity(.11),
                      borderRadius: BorderRadius.circular(compact ? 12 : 15),
                    ),
                    child: Icon(
                      item.icon,
                      color: item.color,
                      size: compact ? 21 : 26,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: item.color,
                    size: compact ? 17 : 21,
                  ),
                ],
              ),
              SizedBox(height: compact ? 10 : 17),
              Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: OnlineServicesHomeScreen.navy,
                  fontSize: compact ? 13 : 17,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 5),
              Expanded(
                child: Text(
                  item.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: const Color(0xFF6B7F91),
                    fontSize: compact ? 10 : 12,
                    height: 1.3,
                  ),
                ),
              ),
              Text(
                item.action,
                style: TextStyle(
                  color: item.color,
                  fontSize: compact ? 9 : 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
