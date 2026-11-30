import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class PremiumCrown extends StatelessWidget {
  final double size;
  const PremiumCrown({super.key, this.size = 23});

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Premium',
    child: SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M3 6l5 4 4-7 4 7 5-4-3 13H6L3 6z" fill="#FCD34D" stroke="#B7791F" stroke-width="1.5" stroke-linejoin="round"/><path d="M6 16h12" stroke="#B7791F" stroke-width="1.5" stroke-linecap="round"/></svg>',
      width: size, height: size, excludeFromSemantics: true,
    ),
  );
}
