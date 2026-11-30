import 'package:flutter/material.dart';

import 'premium_ui.dart';

class BillSummaryCard extends StatelessWidget {
  final int totalItems;
  final double grandTotal;

  const BillSummaryCard({
    super.key,
    required this.totalItems,
    required this.grandTotal,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool compact = constraints.maxWidth < 360;
        final double cardPadding = compact ? 14 : 20;
        final double totalFontSize = compact ? 23 : 27;

        return PremiumGlassCard(
          padding: EdgeInsets.all(cardPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: compact ? 36 : 42,
                    height: compact ? 36 : 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: kCyan.withValues(alpha: 0.08),
                      border: Border.all(
                        color: kCyan.withValues(alpha: 0.20),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: kCyan.withValues(alpha: 0.08),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.receipt_long_rounded,
                      color: kCyan,
                      size: compact ? 18 : 21,
                    ),
                  ),
                  SizedBox(width: compact ? 8 : 12),
                  const Expanded(
                    child: Text(
                      'BILL SUMMARY',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: kCyan,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 6 : 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Text(
                      '$totalItems ${totalItems == 1 ? 'Item' : 'Items'}',
                      maxLines: 1,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _summaryRow(
                'Items',
                totalItems.toString(),
                icon: Icons.shopping_bag_outlined,
              ),
              const SizedBox(height: 11),
              _summaryRow(
                'Sub Total',
                '₹${grandTotal.toStringAsFixed(2)}',
                icon: Icons.receipt_outlined,
              ),
              const SizedBox(height: 11),
              _summaryRow(
                'Discount',
                '₹0.00',
                icon: Icons.local_offer_outlined,
              ),
              const SizedBox(height: 11),
              _summaryRow(
                'GST',
                '₹0.00',
                icon: Icons.percent_rounded,
              ),
              const SizedBox(height: 17),
              Container(
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      kBorder,
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 17),
              const Text(
                'Grand Total',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '₹${grandTotal.toStringAsFixed(2)}',
                        style: TextStyle(
                          color: kCyan,
                          fontSize: totalFontSize,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 4, left: 6),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      color: kCyan,
                      size: 19,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  static Widget _summaryRow(
    String title,
    String value, {
    required IconData icon,
  }) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.035),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.07),
            ),
          ),
          child: Icon(
            icon,
            color: Colors.white54,
            size: 16,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
