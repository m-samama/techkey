import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:keyapp/constants/app_colors.dart';

class AppColorstext {
  static const Color primaryColor = AppColors.primaryColor;
  static const Color strokeColor = Colors.grey;
}

class NoLeadingSpaceFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.startsWith(' ')) {
      return oldValue;
    }
    return newValue;
  }
}

class CustomTextFormField extends StatefulWidget {
  final TextEditingController? controller;
  final String hintText;
  final bool obscureText;
  final bool readonly;
  final bool enabled;
  final String obscuringCharacter;
  final void Function(String)? onChanged;
  final Widget? icon;
  final Widget? prefixIcon;
  final String? Function(String?)? validator;
  final void Function()? onPressed;
  final void Function()? prefixIconOnPressed;
  final double? height;
  final double? width;
  final int? maxLines;
  final Color borderColor;
  final TextStyle? hintStyle;
  final TextStyle? style;
  final String? suffixText; // Add this line

  final String? errorMessage;
  final TextInputType? keyboardType;
  final FocusNode? focusNode;
  final int? maxLength;
  final bool? showLength;
  final bool digitsOnly; // New property for allowing only digits
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatter;

  const CustomTextFormField({
    super.key,
    this.controller,
    required this.hintText,
    this.obscureText = false,
    this.readonly = false,
    this.enabled = true,
    this.icon,
    this.validator,
    this.onPressed,
    this.onChanged,
    this.height,
    this.maxLines = 1,
    this.prefixIcon,
    this.prefixIconOnPressed,
    this.borderColor = AppColors.primaryColor,
    this.hintStyle,
    this.width,
    this.errorMessage,
    this.keyboardType,
    this.focusNode,
    this.obscuringCharacter = '*',
    this.maxLength,
    this.digitsOnly = false,
    this.style = const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    this.textInputAction,
    this.inputFormatter,
    this.suffixText,
    this.showLength = false,
  }) : assert(obscuringCharacter.length == 1);

  @override
  State<CustomTextFormField> createState() => _CustomTextFormFieldState();
}

class _CustomTextFormFieldState extends State<CustomTextFormField> {
  late TextEditingController _controller;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _hasText = _controller.text.trim().isNotEmpty;

    _controller.addListener(() {
      final isFilled = _controller.text.trim().isNotEmpty;
      if (isFilled != _hasText) {
        setState(() => _hasText = isFilled);
      }
    });
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool isShowLength = widget.showLength ?? false;
    return SizedBox(
      height: widget.height,
      width: widget.width,
      child: TextFormField(
        controller: widget.controller,
        keyboardType: widget.keyboardType,
        maxLines: widget.obscureText ? 1 : widget.maxLines,
        obscureText: widget.obscureText,
        textCapitalization: TextCapitalization.sentences,
        obscuringCharacter: widget.obscureText
            ? widget.obscuringCharacter
            : '*',
        textInputAction: widget.textInputAction ?? TextInputAction.done,
        buildCounter:
            (
              BuildContext context, {
              required int currentLength,
              required bool isFocused,
              required int? maxLength,
            }) {
              if (isShowLength && maxLength != null) {
                return Text('$currentLength / $maxLength');
              }
              return null;
            },
        decoration: InputDecoration(
          prefixIcon: widget.prefixIcon != null
              ? IconButton(
                  icon: widget.prefixIcon!,
                  onPressed: widget.prefixIconOnPressed,
                )
              : null,
          suffixIcon: widget.icon != null
              ? IconButton(icon: widget.icon!, onPressed: widget.onPressed)
              : null,
          suffixText: widget.suffixText, // Add this line
          hintText: widget.hintText,
          hintStyle:
              widget.hintStyle ??
              const TextStyle(fontSize: 16, fontWeight: FontWeight.normal),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10.0)),

          // enabledBorder: OutlineInputBorder(
          //   borderRadius: BorderRadius.circular(10.0),
          //   borderSide: const BorderSide(color: AppColors.strokeColor),
          // ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.0),
            borderSide: BorderSide(
              color: _hasText
                  ? AppColorstext.primaryColor
                  : AppColorstext.strokeColor,
              width: 1,
            ),
          ),

          // focusedBorder: OutlineInputBorder(
          //   borderRadius: BorderRadius.circular(10.0),
          //   borderSide: BorderSide(color: widget.borderColor),
          // ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.0),
            borderSide: BorderSide(
              color: _hasText
                  ? AppColorstext.primaryColor
                  : AppColorstext.strokeColor,
              width: 1,
            ),
          ),
          errorText: widget.errorMessage,
        ),
        focusNode: widget.focusNode,
        onChanged: widget.onChanged,
        validator: widget.validator,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        style: widget.style,
        readOnly: widget.readonly,
        enabled: widget.enabled,
        maxLength: widget.maxLength,
        inputFormatters:
            widget.inputFormatter ??
            [
              if (widget.maxLength != null)
                LengthLimitingTextInputFormatter(
                  widget.maxLength,
                ), // Apply max length
              if (widget.digitsOnly)
                FilteringTextInputFormatter
                    .digitsOnly, // Apply digits-only restriction
              FilteringTextInputFormatter.allow(
                RegExp(r'[^\s]|[^\n\r]'),
              ), // No spaces or newlines
              NoLeadingSpaceFormatter(), // Custom formatter for no leading spaces
            ],
      ),
    );
  }
}
