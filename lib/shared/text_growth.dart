import 'package:flutter/widgets.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';

/// How much larger reading text is than usual: 1 is normal, 2 is twice as
/// large. For sizes that have to grow with the text.
///
/// Never give such a size to the [TextScaler] itself. Since version 14 Android
/// makes big text grow less than small text, so a width would hardly grow.
double textGrowth(BuildContext context) {
  final size = AppText.body.fontSize!;
  return MediaQuery.textScalerOf(context).scale(size) / size;
}
