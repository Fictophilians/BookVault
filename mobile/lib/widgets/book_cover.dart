import "package:flutter/material.dart";

import "../theme.dart";

const _genreSpine = <String, Color>{
  "Novel": BookVaultColors.spineNovel,
  "Novel Sejarah": BookVaultColors.spineHistory,
  "Sejarah": BookVaultColors.spineHistory,
  "Pengembangan Diri": BookVaultColors.spineSelf,
  "Fantasi": BookVaultColors.spineFantasy,
  "Misteri": BookVaultColors.spineMystery,
  "Novel Klasik": BookVaultColors.spineNovel,
};

String _coverInitials(String title) {
  return title
      .split(RegExp(r"\s+"))
      .where((word) => word.isNotEmpty)
      .take(2)
      .map((word) => word[0].toUpperCase())
      .join();
}

/// Reusable typographic portrait book cover (2:3 aspect ratio) coloured by
/// genre spine token. Keeps `BookCard` and `BookDetailSheet` consistent.
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.title,
    required this.genre,
    this.width = 88,
  });

  final String title;
  final String genre;
  final double width;

  @override
  Widget build(BuildContext context) {
    final height = width * 1.5;
    final spineColor = _genreSpine[genre] ?? BookVaultColors.spineGold;
    final spineWidth = (width * 0.09).clamp(6.0, 12.0);
    final fontSize = (width * 0.34).clamp(18.0, 44.0);

    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: spineColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: spineWidth,
            child: ColoredBox(color: Colors.white.withValues(alpha: 0.16)),
          ),
          Center(
            child: ExcludeSemantics(
              child: Text(
                _coverInitials(title),
                style: bookVaultSerif(
                  fontSize: fontSize,
                  color: BookVaultColors.surface,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  height: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
