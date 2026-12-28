import "package:flutter/material.dart";

import "../theme.dart";

class AvailabilityBadge extends StatelessWidget {
  const AvailabilityBadge({super.key, required this.availableCopies});

  final int availableCopies;

  @override
  Widget build(BuildContext context) {
    final available = availableCopies > 0;
    final color = available ? BookVaultColors.success : BookVaultColors.warning;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(BookVaultRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              available ? "Tersedia · $availableCopies" : "Habis · dipinjam",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
