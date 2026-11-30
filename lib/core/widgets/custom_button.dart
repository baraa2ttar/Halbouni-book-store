import 'package:adv/core/exports/ui_exports.dart';

class CustomButton extends StatelessWidget {
  const CustomButton({
    super.key,
    required this.textColor,
    this.borderRadius,
    required this.backgroundColor,
    required this.text,
    this.onPressed,
    this.enabled = true,
  });
  final String text ;
  final Color textColor;
  final BorderRadius? borderRadius;
  final Color backgroundColor;
  final VoidCallback? onPressed;

  /// Set to false to render a disabled button. Defaults to true so existing
  /// buttons that pass no callback keep their previous no-op behaviour.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: TextButton(
        onPressed: enabled ? (onPressed ?? () {}) : null,
        style: TextButton.styleFrom(
          backgroundColor: backgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: borderRadius ?? BorderRadius.circular(12),
          ),
        ),
        child: Text(
          text,
          style: AppTextStyles.textStyle16.copyWith(color: textColor),
        ),
      ),
    );
  }
}
