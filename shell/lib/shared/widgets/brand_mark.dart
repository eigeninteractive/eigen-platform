import 'package:material_ui/material_ui.dart';

/// Brand artwork always appears alongside text identifying the app.
class BrandMark extends StatelessWidget {
  const BrandMark(this.builder, {required this.size, this.width, super.key});

  final WidgetBuilder builder;
  final double size;
  final double? width;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Center(
      child: SizedBox(
        width: width ?? size,
        height: size,
        child: Builder(builder: builder),
      ),
    ),
  );
}
