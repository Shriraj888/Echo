import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Echo's signature dual-profile mark loaded from the bundled brand asset.
class EchoLogoMark extends StatelessWidget {
  const EchoLogoMark({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/echo_logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      semanticLabel: 'Echo',
      errorBuilder: (_, _, _) => Icon(
        Icons.waves_rounded,
        size: size * 0.85,
        color: EchoPalette.accent,
      ),
    );
  }
}
