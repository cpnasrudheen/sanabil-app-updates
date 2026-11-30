import 'package:flutter/material.dart';

import '../models/bill_item.dart';
import 'premium_ui.dart';

class BillingTable extends StatelessWidget {
  final List<BillItem> items;
  final Function(int) onDelete;
  final Function(int) onIncrease;
  final Function(int) onDecrease;

  const BillingTable({
    super.key,
    required this.items,
    required this.onDelete,
    required this.onIncrease,
    required this.onDecrease,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool mobile = constraints.maxWidth < 650;

        return PremiumGlassCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              if (!mobile) _buildHeader(),
              Expanded(
                child: items.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.receipt_long_outlined,
                                color: Colors.white24,
                                size: 52,
                              ),
                              SizedBox(height: 12),
                              Text(
                                'No Items Added',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(height: 5),
                              Text(
                                'Add a book to start creating the bill.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white38,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.zero,
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          return mobile
                              ? _buildMobileRow(items[index], index)
                              : _buildRow(items[index], index);
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: const Color(0xFFDDF7FA),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(18),
          topRight: Radius.circular(18),
        ),
        border: Border(
          bottom: BorderSide(
            color: kBorder.withValues(alpha: 0.75),
          ),
        ),
      ),
      child: const Row(
        children: [
          Expanded(child: Text('#', style: _headerStyle)),
          Expanded(
            flex: 3,
            child: Text('Book Name', style: _headerStyle),
          ),
          Expanded(
            flex: 2,
            child: Text('Author', style: _headerStyle),
          ),
          Expanded(child: Text('Price', style: _headerStyle)),
          Expanded(child: Text('Stock', style: _headerStyle)),
          Expanded(
            flex: 2,
            child: Center(child: Text('Qty', style: _headerStyle)),
          ),
          Expanded(child: Text('Total', style: _headerStyle)),
          Expanded(
            child: Center(child: Text('Action', style: _headerStyle)),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(BillItem item, int index) {
    return Container(
      height: 85,
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: index.isEven
            ? Colors.white.withValues(alpha: 0.012)
            : Colors.transparent,
        border: Border(
          bottom: BorderSide(
            color: kBorder.withValues(alpha: 0.42),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${index + 1}',
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              item.bookName,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              item.author,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              '₹${item.price.toStringAsFixed(0)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    item.stock.toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: kGreen,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.inventory_2_outlined,
                  color: kGreen,
                  size: 13,
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Center(child: _quantityControl(item, index)),
          ),
          Expanded(
            child: Text(
              '₹${item.total.toStringAsFixed(0)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: kCyan,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: IconButton(
                tooltip: 'Remove item',
                onPressed: () => onDelete(index),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFFFF6B7A),
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileRow(BillItem item, int index) {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 8, 10, 2),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: index.isEven
            ? Colors.white.withValues(alpha: 0.035)
            : Colors.white.withValues(alpha: 0.018),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorder.withValues(alpha: 0.75)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: kCyan.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(
                    color: kCyan,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.bookName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.author.isEmpty
                          ? 'Author not specified'
                          : item.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Remove item',
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(
                  minWidth: 36,
                  minHeight: 36,
                ),
                padding: EdgeInsets.zero,
                onPressed: () => onDelete(index),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFFFF6B7A),
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _mobileInfo('Price', '₹${item.price.toStringAsFixed(0)}'),
              _mobileInfo('Stock', item.stock.toString(), valueColor: kGreen),
              _mobileInfo('Total', '₹${item.total.toStringAsFixed(0)}',
                  valueColor: kCyan),
              _quantityControl(item, index),
            ],
          ),
        ],
      ),
    );
  }

  Widget _mobileInfo(String label, String value,
      {Color valueColor = Colors.white}) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 66, maxWidth: 130),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white54, fontSize: 10),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: valueColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _quantityControl(BillItem item, int index) {
    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: kBorder.withValues(alpha: 0.85)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () => onDecrease(index),
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(9),
            ),
            child: const SizedBox(
              width: 32,
              height: 38,
              child: Icon(
                Icons.remove_rounded,
                size: 16,
                color: Colors.white70,
              ),
            ),
          ),
          Container(
            width: 40,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.symmetric(
                vertical: BorderSide(color: kBorder.withValues(alpha: 0.7)),
              ),
            ),
            child: Text(
              item.qty.toString(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          InkWell(
            onTap: () => onIncrease(index),
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(9),
            ),
            child: const SizedBox(
              width: 32,
              height: 38,
              child: Icon(
                Icons.add_rounded,
                size: 17,
                color: kGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const TextStyle _headerStyle = TextStyle(
  color: Color(0xFF10233F),
  fontSize: 12,
  fontWeight: FontWeight.w900,
  letterSpacing: 0.25,
);
