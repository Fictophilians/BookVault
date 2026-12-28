import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";

import "../theme.dart";

/// Which exported BookVault mark to render for the current background.
enum BrandMarkVariant { primary, onTeal, ink }

/// BookVault brand lockup: vaulted-book mark plus Fraunces wordmark.
class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.markSize = 40,
    this.wordmarkSize = 24,
    this.showWordmark = true,
    this.axis = Axis.horizontal,
    this.variant = BrandMarkVariant.primary,
    this.textColor,
  });

  final double markSize;
  final double wordmarkSize;
  final bool showWordmark;
  final Axis axis;
  final BrandMarkVariant variant;
  final Color? textColor;

  static const _assets = <BrandMarkVariant, String>{
    BrandMarkVariant.primary: "assets/brand/bookvault-mark-1024.png",
    BrandMarkVariant.onTeal: "assets/brand/bookvault-mark-paper-1024.png",
    BrandMarkVariant.ink: "assets/brand/bookvault-mark-ink-1024.png",
  };

  String get _assetPath => _assets[variant]!;

  Color get _wordmarkColor {
    if (textColor != null) return textColor!;
    return switch (variant) {
      BrandMarkVariant.onTeal => BookVaultColors.paper,
      BrandMarkVariant.primary || BrandMarkVariant.ink => BookVaultColors.ink,
    };
  }

  @override
  Widget build(BuildContext context) {
    final mark = Image.asset(
      _assetPath,
      width: markSize,
      height: markSize,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
    final wordmark = Text(
      "BookVault",
      style: GoogleFonts.fraunces(
        fontSize: wordmarkSize,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.02 * wordmarkSize,
        height: 1,
        color: _wordmarkColor,
      ),
    );

    final children = showWordmark
        ? (axis == Axis.vertical
              ? <Widget>[mark, SizedBox(height: wordmarkSize * 0.28), wordmark]
              : <Widget>[mark, SizedBox(width: markSize * 0.24), wordmark])
        : <Widget>[mark];

    return Semantics(
      container: true,
      label: "BookVault",
      excludeSemantics: true,
      child: axis == Axis.vertical
          ? Column(mainAxisSize: MainAxisSize.min, children: children)
          : Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}
