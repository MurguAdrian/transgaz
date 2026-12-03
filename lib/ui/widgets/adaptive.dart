import 'package:material_ui/material_ui.dart';

/// Praguri de latime pentru adaptarea la telefon, tableta si calculator.
class Breakpoints {
  Breakpoints._();

  /// De la aceasta latime, ecranul sesiunii foloseste doua coloane.
  static const double wide = 840;
}

/// Limiteaza latimea continutului si il centreaza pe ecrane largi.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child, this.maxWidth = 900});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
