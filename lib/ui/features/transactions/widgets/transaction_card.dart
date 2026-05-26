import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

enum TransactionStatus { completed, pending }

class TransactionData {
  final String title;
  final String category;
  final String date;
  final double amount;
  final IconData icon;
  final String paymentMethod;
  final TransactionStatus status;

  TransactionData({
    required this.title,
    required this.category,
    required this.date,
    required this.amount,
    required this.icon,
    required this.paymentMethod,
    required this.status,
  });
}

class TransactionCard extends StatelessWidget {
  final TransactionData data;
  final bool isIncome;

  const TransactionCard({
    super.key,
    required this.data,
    this.isIncome = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.onSurface.withValues(alpha: 0.04),
        ),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: isIncome
                  ? const Color(0xFFE8F5E9)
                  : AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              data.icon,
              size: 20,
              color: isIncome
                  ? const Color(0xFF388E3C)
                  : AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 12),
          // Title + meta
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  '${data.category} · ${data.date}',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Amount + status
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatAmount(data.amount),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: isIncome
                      ? const Color(0xFF2E7D32)
                      : AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 3),
              _buildStatusChip(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip() {
    final isCompleted = data.status == TransactionStatus.completed;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: isCompleted
            ? const Color(0xFFE8F5E9)
            : const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        isCompleted ? 'Selesai' : 'Menunggu',
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
          color: isCompleted
              ? const Color(0xFF2E7D32)
              : const Color(0xFFF57C00),
        ),
      ),
    );
  }

  String _formatAmount(double amount) {
    final isNegative = amount < 0;
    final absAmount = amount.abs();
    final formatted = _formatNumber(absAmount.toInt());
    if (isIncome) return '+Rp$formatted';
    return isNegative ? '-Rp$formatted' : 'Rp$formatted';
  }

  String _formatNumber(int number) {
    final str = number.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return buffer.toString();
  }
}
