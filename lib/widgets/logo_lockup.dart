import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Official CommiLink logo: Mark.svg + wordmark.
class LogoLockup extends StatelessWidget {
  const LogoLockup({super.key, this.onDark = false, this.markSize = 48});

  final bool onDark;
  final double markSize;

  @override
  Widget build(BuildContext context) {
    final first = onDark ? AppColors.textOnBrand : AppColors.wine900;
    final second = onDark ? AppColors.peach400 : AppColors.wine500;
    final style = AppText.title16.copyWith(
      fontSize: markSize * 0.5,
      fontWeight: FontWeight.w700,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(
          'assets/images/Mark.svg',
          width: markSize,
          height: markSize,
        ),
        SizedBox(width: markSize * 0.25),
        Text.rich(
          TextSpan(
            style: style.copyWith(color: first),
            children: [
              const TextSpan(text: 'Commi'),
              TextSpan(text: 'Link', style: style.copyWith(color: second)),
            ],
          ),
        ),
      ],
    );
  }
}