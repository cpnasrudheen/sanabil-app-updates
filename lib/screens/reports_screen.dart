import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../main.dart';
import '../widgets/premium_ui.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  static const Color cardColor = Color(0xF7FFFFFF);
  static const Color borderColor = Color(0x3326AFC0);
  static const Color cyan = Color(0xFF08AEBB);
  static const Color white = Color(0xFF10233F);
  static const Color muted = Color(0xFF607589);
  static const Color incomeColor = Color(0xFF35D69A);
  static const Color expenseColor = Color(0xFFFF7388);

  int _selectedYear = DateTime.now().year;

  DateTime? _readDate(Map<String, dynamic> data) {
    for (final key in ['createdAt', 'date', 'billDate', 'updatedAt']) {
      final value = data[key];
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is String) {
        final parsed = DateTime.tryParse(value);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  double _readAmount(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is num) return value.toDouble();
      if (value is String) {
        final parsed = double.tryParse(
            value.replaceAll(',', '').replaceAll('₹', '').trim());
        if (parsed != null) return parsed;
      }
    }
    return 0;
  }

  List<double> _monthlyTotals(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs, {
    required List<String> amountKeys,
    required bool excludeCancelled,
  }) {
    final totals = List<double>.filled(12, 0);
    for (final doc in docs) {
      final data = doc.data();
      final status = (data['status'] ?? '').toString().toLowerCase();
      if (excludeCancelled &&
          (status == 'cancelled' ||
              status == 'canceled' ||
              status == 'refunded')) {
        continue;
      }
      final date = _readDate(data);
      if (date == null || date.year != _selectedYear) continue;
      totals[date.month - 1] += _readAmount(data, amountKeys);
    }
    return totals;
  }

  String _money(double value) => '₹${value.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final pagePadding =
        screenWidth < 600 ? 12.0 : (screenWidth < 1000 ? 18.0 : 24.0);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: PremiumPageEntry(
          child: Padding(
            padding: EdgeInsets.all(pagePadding),
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream:
                  FirebaseFirestore.instance.collection('invoices').snapshots(),
              builder: (context, invoicesSnapshot) {
                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('account_entries')
                      .snapshots(),
                  builder: (context, expensesSnapshot) {
                    if (invoicesSnapshot.hasError ||
                        expensesSnapshot.hasError) {
                      return _buildError(
                        'റിപ്പോർട്ട് ലഭ്യമാക്കാൻ കഴിഞ്ഞില്ല. Firestore Rules, collection names എന്നിവ പരിശോധിക്കുക.',
                      );
                    }

                    if (invoicesSnapshot.connectionState ==
                            ConnectionState.waiting ||
                        expensesSnapshot.connectionState ==
                            ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: cyan),
                      );
                    }

                    final invoices = invoicesSnapshot.data?.docs ?? [];
                    final expenses =
                        (expensesSnapshot.data?.docs ?? []).where((doc) {
                      final m = doc.data() as Map<String, dynamic>;
                      return m['type'] == 'expense' && m['unit'] == 'sanabil';
                    }).toList();
                    final incomeByMonth = _monthlyTotals(
                      invoices,
                      amountKeys: [
                        'grandTotal',
                        'totalAmount',
                        'total',
                        'amount'
                      ],
                      excludeCancelled: true,
                    );
                    final expensesByMonth = _monthlyTotals(
                      expenses,
                      amountKeys: [
                        'amount',
                        'totalAmount',
                        'expenseAmount',
                        'total'
                      ],
                      excludeCancelled: false,
                    );
                    final income =
                        incomeByMonth.fold<double>(0, (a, b) => a + b);
                    final expense =
                        expensesByMonth.fold<double>(0, (a, b) => a + b);

                    return SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildHeader(),
                          const SizedBox(height: 22),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final narrow = constraints.maxWidth < 560;
                              final title = Text(
                                'Monthly Income & Expenses',
                                maxLines: narrow ? 2 : 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: white,
                                  fontSize: narrow ? 20 : 24,
                                  fontWeight: FontWeight.w800,
                                ),
                              );
                              final yearPicker = Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: cardColor,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: borderColor),
                                ),
                                child: DropdownButton<int>(
                                  value: _selectedYear,
                                  dropdownColor: const Color(0xFFFFFFFF),
                                  underline: const SizedBox.shrink(),
                                  style: const TextStyle(color: white),
                                  items: List.generate(
                                    7,
                                    (i) => DateTime.now().year - 5 + i,
                                  )
                                      .map(
                                        (year) => DropdownMenuItem(
                                          value: year,
                                          child: Text('$year'),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (year) {
                                    if (year != null) {
                                      setState(() => _selectedYear = year);
                                    }
                                  },
                                ),
                              );

                              if (narrow) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    title,
                                    const SizedBox(height: 10),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: yearPicker,
                                    ),
                                  ],
                                );
                              }

                              return Row(
                                children: [
                                  Expanded(child: title),
                                  const SizedBox(width: 12),
                                  yearPicker,
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final cards = [
                                _summaryCard(
                                  'Total Income',
                                  income,
                                  incomeColor,
                                  Icons.trending_up_rounded,
                                ),
                                _summaryCard(
                                  'Total Expenses',
                                  expense,
                                  expenseColor,
                                  Icons.trending_down_rounded,
                                ),
                                _summaryCard(
                                  'Net Balance',
                                  income - expense,
                                  cyan,
                                  Icons.account_balance_wallet_outlined,
                                ),
                              ];

                              if (constraints.maxWidth < 650) {
                                return Column(
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(child: cards[0]),
                                        const SizedBox(width: 10),
                                        Expanded(child: cards[1]),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    cards[2],
                                  ],
                                );
                              }

                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: cards[0]),
                                  const SizedBox(width: 12),
                                  Expanded(child: cards[1]),
                                  const SizedBox(width: 12),
                                  Expanded(child: cards[2]),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 18),
                          _buildChart(incomeByMonth, expensesByMonth),
                          const SizedBox(height: 18),
                          _buildMonthlyTable(incomeByMonth, expensesByMonth),
                          const SizedBox(height: 12),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return PremiumGlassCard(
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.sizeOf(context).width < 600 ? 12 : 22,
        vertical: 12,
      ),
      child: PremiumPageHeader(
        title: 'Reports',
        subtitle: 'Monthly income, expenses and net balance',
        icon: Icons.analytics_outlined,
      ),
    );
  }

  Widget _summaryCard(String title, double amount, Color color, IconData icon) {
    return PremiumGlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(color: muted, fontSize: 12)),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(_money(amount),
                style: TextStyle(
                    color: color, fontSize: 21, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  Widget _buildChart(List<double> income, List<double> expenses) {
    final maxValue =
        [...income, ...expenses].fold<double>(1, (a, b) => b > a ? b : a);
    const monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return PremiumGlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Month-by-month comparison',
              style: TextStyle(
                  color: white, fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Wrap(
            spacing: 18,
            children: [
              _LegendDot(color: incomeColor, label: 'Income'),
              _LegendDot(color: expenseColor, label: 'Expenses'),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 190,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(12, (i) {
                final double ih =
                    (income[i] / maxValue * 125).clamp(0.0, 125.0).toDouble();

                final double eh =
                    (expenses[i] / maxValue * 125).clamp(0.0, 125.0).toDouble();
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                  child: Container(
                                      width: 9,
                                      height: ih,
                                      decoration: BoxDecoration(
                                          color: incomeColor,
                                          borderRadius:
                                              BorderRadius.circular(4)))),
                              const SizedBox(width: 3),
                              Flexible(
                                  child: Container(
                                      width: 9,
                                      height: eh,
                                      decoration: BoxDecoration(
                                          color: expenseColor,
                                          borderRadius:
                                              BorderRadius.circular(4)))),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(monthNames[i],
                            style: const TextStyle(color: muted, fontSize: 10)),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyTable(List<double> income, List<double> expenses) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return PremiumGlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Monthly breakdown',
              style: TextStyle(
                  color: white, fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              // Use a finite width on Windows/Desktop. The horizontal
              // SingleChildScrollView gives its child unbounded width, so
              // double.infinity can trigger a layout exception and blank page.
              width: MediaQuery.sizeOf(context).width < 560
                  ? 520.0
                  : (MediaQuery.sizeOf(context).width - 48)
                      .clamp(720.0, 1600.0),
              child: Column(
                children: [
                  const Row(
                    children: [
                      Expanded(
                          flex: 3,
                          child: Text('Month',
                              style: TextStyle(
                                  color: muted, fontWeight: FontWeight.bold))),
                      Expanded(
                          flex: 3,
                          child: Text('Income',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                  color: incomeColor,
                                  fontWeight: FontWeight.bold))),
                      Expanded(
                          flex: 3,
                          child: Text('Expenses',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                  color: expenseColor,
                                  fontWeight: FontWeight.bold))),
                      Expanded(
                          flex: 3,
                          child: Text('Balance',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                  color: cyan, fontWeight: FontWeight.bold))),
                    ],
                  ),
                  const Divider(color: borderColor, height: 22),
                  ...List.generate(
                      12,
                      (i) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            child: Row(
                              children: [
                                Expanded(
                                    flex: 3,
                                    child: Text(months[i],
                                        style: const TextStyle(
                                            color: white, fontSize: 12))),
                                Expanded(
                                    flex: 3,
                                    child: Text(_money(income[i]),
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                            color: incomeColor, fontSize: 11))),
                                Expanded(
                                    flex: 3,
                                    child: Text(_money(expenses[i]),
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                            color: expenseColor,
                                            fontSize: 11))),
                                Expanded(
                                    flex: 3,
                                    child: Text(_money(income[i] - expenses[i]),
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                            color: cyan, fontSize: 11))),
                              ],
                            ),
                          )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: PremiumGlassCard(
        padding: const EdgeInsets.all(24),
        child: Text(message,
            textAlign: TextAlign.center, style: const TextStyle(color: white)),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: _ReportsScreenState.muted,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
