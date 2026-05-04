import 'package:flutter/material.dart';
import '../utils/constants.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final bool isDark;

  const StatusBadge({super.key, required this.status, this.isDark = false});

  (Color bg, Color fg, Color border, String label) _getProps() {
    switch (status) {
      case 'pending':
        return (AppColors.pendingBg, AppColors.pending, AppColors.pending.withOpacity(0.3), 'Pending');
      case 'assigned':
        return (AppColors.assignedBg, AppColors.assigned, AppColors.assigned.withOpacity(0.3), 'Assigned');
      case 'pickedUp':
        return (AppColors.statusOnWayBg, AppColors.statusOnWayFg, AppColors.statusOnWayBorder, 'On the Way');
      case 'inTransit':
        return (AppColors.statusOnWayBg, AppColors.statusOnWayFg, AppColors.statusOnWayBorder, 'In Transit');
      case 'delivered':
        return (AppColors.statusDeliveredBg, AppColors.statusDeliveredFg, AppColors.statusDeliveredBorder, 'Delivered');
      default:
        return (AppColors.statusPackedBg, AppColors.statusPackedFg, AppColors.statusPackedBorder, 'Packed');
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border, label) = _getProps();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6, height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.02,
            ),
          ),
        ],
      ),
    );
  }
}
