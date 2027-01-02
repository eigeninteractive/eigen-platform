import 'package:material_ui/material_ui.dart';

/// Indeterminate loading for pages and panels. Keep the loading semantics
/// when the user prefers a stationary indicator.
class BusyIndicator extends StatelessWidget {
  const BusyIndicator({super.key});

  @override
  Widget build(BuildContext context) => TickerMode(
    enabled: !MediaQuery.disableAnimationsOf(context),
    child: const LoadingIndicator(semanticsLabel: 'Loading'),
  );
}
