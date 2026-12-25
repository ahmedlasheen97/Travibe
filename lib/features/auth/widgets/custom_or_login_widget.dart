import 'package:travibe/core/constants/app_sizes.dart';
import 'package:flutter/material.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/l10n/l10n.dart';

class CustomOrLoginWidget extends StatelessWidget {
  const CustomOrLoginWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Expanded(child: Divider(color: DarkColors.greyColor)),
        SizedBox(width: AppSizes.authDividerGap),
        Flexible(
          flex: 3,
          child: Text(
            context.l10n.orLoginWith,
            style: TextStyle(
              fontSize: AppSizes.authBodyFont,
              fontWeight: FontWeight.w400,
              color: DarkColors.greyColor,
            ),
          ),
        ),
        SizedBox(width: AppSizes.authDividerGap),
        const Expanded(child: Divider(color: DarkColors.greyColor)),
      ],
    );
  }
}
