import "dart:io";

import "package:flutter/material.dart";

import "../theme.dart";

/// Circular avatar: shows the locally picked profile photo when [avatarPath]
/// points at an existing file, and falls back to monogram initials otherwise
/// (including when the file is missing or unreadable).
class AvatarCircle extends StatelessWidget {
  const AvatarCircle({
    super.key,
    required this.initials,
    required this.size,
    this.avatarPath,
    this.backgroundColor = BookVaultColors.primary,
    this.foregroundColor = BookVaultColors.onPrimary,
    this.semanticLabel,
  });

  final String initials;
  final double size;
  final String? avatarPath;
  final Color backgroundColor;
  final Color foregroundColor;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: backgroundColor, shape: BoxShape.circle),
      child: ExcludeSemantics(
        child: Text(
          initials,
          style: TextStyle(
            color: foregroundColor,
            fontSize: size * 0.36,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );

    final path = avatarPath?.trim() ?? "";
    Widget avatar = fallback;
    if (path.isNotEmpty && File(path).existsSync()) {
      final file = File(path);
      // The picked/restored photo always lands on the same path, so key the
      // image by its modification time; otherwise the image cache keeps
      // showing the previous file's decode result until restart.
      final cacheKey =
          "$path-${file.lastModifiedSync().microsecondsSinceEpoch}";
      avatar = ClipOval(
        child: Image.file(
          file,
          key: ValueKey(cacheKey),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => fallback,
        ),
      );
    }

    if (semanticLabel == null) return ExcludeSemantics(child: avatar);
    return Semantics(
      container: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: avatar,
    );
  }
}
