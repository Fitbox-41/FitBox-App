import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The design's line icons: 24-unit paths, 1.8 stroke, round caps and joins.
enum FbIcons {
  arrowRight('M5 12h14M13 6l6 6-6 6'),
  arrowLeft('M19 12H5M11 6l-6 6 6 6'),
  arrowDown('M12 5v14M6 13l6 6 6-6'),
  arrowUp('M12 19V5M6 11l6-6 6 6'),
  chevronRight('M9 6l6 6-6 6'),
  chevronDown('M6 9l6 6 6-6'),
  home('M3 11l9-7 9 7v9H3z'),
  territory('M3 6l6-2 6 2 6-2v14l-6 2-6-2-6 2zM9 4v14M15 6v14'),
  activity('M3 12h4l3-7 4 14 3-7h4'),
  goals('M12 21a9 9 0 100-18 9 9 0 000 18zM12 16a4 4 0 100-8 4 4 0 000 8z'),
  you('M12 12a4 4 0 100-8 4 4 0 000 8zM4 21c1-4 4-6 8-6s7 2 8 6'),
  bell('M6 16V11a6 6 0 1112 0v5l2 2H4zM10 21h4'),
  trophy('M7 4h10v5a5 5 0 01-10 0zM7 6H4v1a3 3 0 003 3M17 6h3v1a3 3 0 01-3 3M12 14v4M8 20h8'),
  bag('M5 8h14l-1 12H6zM9 8V6a3 3 0 016 0v2'),
  flag('M5 21V4h13l-3 4 3 4H5'),
  settings('M4 7h10M18 7h2M4 17h4M12 17h8M16 5v4M10 15v4'),
  share('M12 15V4M8 8l4-4 4 4M5 13v7h14v-7'),
  refresh('M20 11a8 8 0 10-2.3 6.3M20 5v6h-6'),
  close('M6 6l12 12M18 6L6 18'),
  check('M5 12l5 5 9-10'),
  lock('M6 11h12v9H6zM9 11V8a3 3 0 016 0v3'),
  eye('M2 12s4-7 10-7 10 7 10 7-4 7-10 7-10-7-10-7zM12 15a3 3 0 100-6 3 3 0 000 6z'),
  eyeOff('M3 3l18 18M10 6c6-1 10 6 12 6M6 8c-2 2-4 4-4 4s4 7 10 7c2 0 3-.5 4-1'),
  pin('M12 21s7-6 7-12a7 7 0 10-14 0c0 6 7 12 7 12zM12 11.5a2.5 2.5 0 100-5 2.5 2.5 0 000 5z'),
  pause('M9 5v14M15 5v14'),
  play('M8 5l11 7-11 7z'),
  stop('M7 7h10v10H7z'),
  bolt('M13 3L5 14h6l-1 7 8-11h-6z'),
  flame('M12 3c1 4 6 5 6 11a6 6 0 11-12 0c0-2 1-3 2-4 0 2 1 3 2 3 0-4 2-6 2-10z'),
  mountain('M3 19l6-11 4 7 2-3 6 7z'),
  speed('M4 18a9 9 0 1116 0M12 15l4-5'),
  wallet('M4 7h16v12H4zM4 7l12-3v3M16 13h1'),
  runner('M14 5a1.6 1.6 0 100-.1M8 21l3-6-2-3 1-4 4 3h4M11 15l4 2v4'),
  moon('M20 14A8 8 0 0110 4a8 8 0 1010 10z'),
  sun('M12 16a4 4 0 100-8 4 4 0 000 8zM12 2v2M12 20v2M2 12h2M20 12h2M5 5l1.5 1.5M17.5 17.5L19 19M5 19l1.5-1.5M17.5 6.5L19 5');

  const FbIcons(this.path);
  final String path;
}

class FbIcon extends StatelessWidget {
  const FbIcon(this.icon, {super.key, this.size = 20, this.color});

  final FbIcons icon;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
        'fill="none" stroke="#000" stroke-width="1.8" stroke-linecap="round" '
        'stroke-linejoin="round"><path d="${icon.path}"/></svg>',
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(
          color ?? IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface,
          BlendMode.srcIn,
        ),
      );
}
