import "package:flutter/material.dart";

import "../theme.dart";

/// Editorial section marker: short accent bar, mono uppercase label, and an
/// optional trailing count such as `8 judul`.
class SectionLabel extends StatelessWidget {
  const SectionLabel({
    super.key,
    required this.label,
    this.trailing,
    this.onInk = false,
  });

  final String label;
  final String? trailing;
  final bool onInk;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: onInk
                ? BookVaultColors.brassBright
                : BookVaultColors.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: bookVaultMono(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: onInk ? BookVaultColors.onInk : BookVaultColors.ink,
            ),
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          Text(
            trailing!,
            style: bookVaultMono(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.8,
              color: onInk ? BookVaultColors.onInkMuted : BookVaultColors.muted,
            ),
          ),
        ],
      ],
    );
  }
}
