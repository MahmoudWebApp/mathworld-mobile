import 'package:flutter/material.dart';

import '../config/design_tokens.dart';
import '../config/atlas_geometry_tokens.dart';
import '../utils/layout_utils.dart';

/// A responsive gradient button that safely adapts to narrow layouts.
class PremiumButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final bool isLoading;
  final bool expand;
  final EdgeInsetsGeometry padding;
  final Gradient gradient;
  final Color? solidColor;

  const PremiumButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.trailingIcon,
    this.isLoading = false,
    this.expand = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    this.gradient = AppGradients.primary,
    this.solidColor,
  });

  @override
  State<PremiumButton> createState()=>_PremiumButtonState();
}
class _PremiumButtonState extends State<PremiumButton>{
  bool _pressed=false;
  @override
  Widget build(BuildContext context) {
    final PremiumButton(:label,:onPressed,:leadingIcon,:trailingIcon,:isLoading,:expand,:padding,:gradient,:solidColor)=widget;
    final scheme = Theme.of(context).colorScheme;
    final isEnabled = onPressed != null && !isLoading;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final pressed = _pressed && isEnabled;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final radius = AtlasGeometryTokens.actionRadius.resolve(Directionality.of(context));
    // Keep the official palette but use a deeper pink on white-label actions.
    // Custom semantic gradients and solid colors retain their own identity.
    final Gradient actionGradient = gradient == AppGradients.primary
        ? LinearGradient(
            begin: Alignment(rtl ? (pressed ? 0 : 1) : (pressed ? 0 : -1), -.35),
            end: Alignment(rtl ? -1 : 1, .35),
            colors: const [AppColors.brandPurple, Color(0xFFA41286)],
            stops: pressed ? const [0, .65] : const [0, 1],
          )
        : gradient;
    final foreground = isEnabled || isLoading
        ? Colors.white : scheme.onSurfaceVariant;
    final background = isLoading
        ? AppColors.brandPurple
        : !isEnabled ? scheme.surfaceContainerHighest : solidColor;

    final child = AnimatedContainer(
      duration: reduced ? Duration.zero : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      constraints: const BoxConstraints(minHeight: 52),
      padding: padding,
      decoration: BoxDecoration(
        gradient: isEnabled && solidColor == null ? actionGradient : null,
        color: background,
        borderRadius: radius,
      ),
      child: Center(
        child: isLoading
            ? SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: foreground,
                ),
              )
            : Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (leadingIcon != null) ...[
                    Icon(
                      LayoutUtils.resolveSemanticIcon(context, leadingIcon),
                      size: 19,
                      color: foreground,
                      textDirection: TextDirection.ltr,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .labelLarge
                          ?.copyWith(color: foreground),
                    ),
                  ),
                  if (trailingIcon != null) ...[
                    const SizedBox(width: 8),
                    Icon(
                      LayoutUtils.resolveSemanticIcon(context, trailingIcon),
                      size: 19,
                      color: foreground,
                      textDirection: TextDirection.ltr,
                    ),
                  ],
                ],
              ),
      ),
    );

    final button = Semantics(
      button:true, enabled:isEnabled, label:isLoading?label:null,
      child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isEnabled ? onPressed : null,
        onHighlightChanged:isEnabled?(value)=>setState(()=>_pressed=value):null,
        borderRadius: radius,
        child: child,
      ),
      ),
    );

    final motion=AnimatedScale(scale:pressed&&!reduced?0.98:1.0,duration:reduced?Duration.zero:AtlasGeometryTokens.pressDuration,child:button);
    if (expand) return SizedBox(width: double.infinity,child:motion);
    return motion;
  }
}