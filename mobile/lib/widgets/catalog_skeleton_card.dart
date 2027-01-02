import "package:flutter/material.dart";

import "../theme.dart";

/// Editorial loading skeleton matching the silhouette of `BookCard` (index +
/// badge row, 2:3 portrait cover block, genre/title/author lines, and button).
/// Respects reduced-motion preferences by pausing the pulse animation.
class CatalogSkeletonCard extends StatefulWidget {
  const CatalogSkeletonCard({super.key});

  @override
  State<CatalogSkeletonCard> createState() => _CatalogSkeletonCardState();
}

class _CatalogSkeletonCardState extends State<CatalogSkeletonCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );
  late final Animation<double> _opacity = Tween<double>(
    begin: 0.45,
    end: 1.0,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextReduce = MediaQuery.disableAnimationsOf(context);
    if (nextReduce == _reduceMotion && _controller.isAnimating) return;
    _reduceMotion = nextReduce;
    if (_reduceMotion) {
      _controller.stop();
      _controller.value = 0.7;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _bar({
    double? width,
    required double height,
    double radius = 6,
    Color color = BookVaultColors.border,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final skeleton = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: BookVaultColors.surface,
        border: Border.all(color: BookVaultColors.border),
        borderRadius: BorderRadius.circular(BookVaultRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _bar(width: 22, height: 10),
              const Spacer(),
              _bar(width: 58, height: 18, radius: BookVaultRadii.pill),
            ],
          ),
          const SizedBox(height: 10),
          Center(
            child: _bar(
              width: 88,
              height: 132,
              radius: 6,
              color: BookVaultColors.accentSoft,
            ),
          ),
          const SizedBox(height: 12),
          _bar(width: 60, height: 9),
          const SizedBox(height: 8),
          _bar(height: 14),
          const SizedBox(height: 6),
          FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: 0.72,
            child: _bar(height: 14),
          ),
          const SizedBox(height: 8),
          FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: 0.55,
            child: _bar(height: 11),
          ),
          const Spacer(),
          _bar(
            height: 44,
            radius: BookVaultRadii.control,
            color: BookVaultColors.accentSoft,
          ),
        ],
      ),
    );

    return Semantics(
      label: "Memuat buku",
      excludeSemantics: true,
      child: FadeTransition(opacity: _opacity, child: skeleton),
    );
  }
}
