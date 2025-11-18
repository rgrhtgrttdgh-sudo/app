
import 'package:flutter/material.dart';

// Box Shadows
const BoxShadow kSoftShadow = BoxShadow(
  color: Colors.black12,
  spreadRadius: 2,
  blurRadius: 10,
  offset: Offset(0, 4),
);

// Gradients
LinearGradient kPrimaryGradient(BuildContext context) {
  final colors = Theme.of(context).colorScheme;
  return LinearGradient(
    colors: [colors.primary.withOpacity(0.8), colors.secondary.withOpacity(0.8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

LinearGradient kCardGradient(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return LinearGradient(
    colors: isDark 
      ? [Colors.grey[800]!, Colors.grey[850]!]
      : [Colors.white, Colors.grey[50]!],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

// Text Styles
TextStyle kTitleTextStyle(BuildContext context) {
  return Theme.of(context).textTheme.headlineSmall!.copyWith(
    fontWeight: FontWeight.bold,
    color: Theme.of(context).colorScheme.onSurface,
  );
}

TextStyle kValueTextStyle(BuildContext context, {Color? color}) {
    return Theme.of(context).textTheme.displayMedium!.copyWith(
        fontWeight: FontWeight.bold,
        color: color ?? Theme.of(context).colorScheme.primary,
    );
}
