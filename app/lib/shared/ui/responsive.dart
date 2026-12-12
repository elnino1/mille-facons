import 'package:material_ui/material_ui.dart';

/// Wide screens (iPad, desktop, web) in landscape get two columns; narrow or
/// portrait screens keep everything stacked.
bool useTwoColumns(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.width >= 900 && size.width > size.height;
}
