import 'package:flutter/material.dart';
import 'package:lets_jam/utils/color_seed_enum.dart';

class FilterResetButton extends StatelessWidget {
  const FilterResetButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final orange = ColorSeed.boldOrangeRegular.color;
    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          highlightColor: orange.withValues(alpha: 0.06),
          splashColor: orange.withValues(alpha: 0.09),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '초기화',
                  style: TextStyle(color: orange, fontSize: 13, height: 1.38),
                ),
                const SizedBox(width: 4),
                Image.asset(
                  'assets/icons/filter_reset.png',
                  width: 18,
                  height: 18,
                  excludeFromSemantics: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
