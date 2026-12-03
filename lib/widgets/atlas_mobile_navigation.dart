import 'package:flutter/material.dart';
import '../config/design_tokens.dart';

/// Native multi-destination rail. Each cell has an independent focus and
/// hit target; the surface extends behind the system navigation inset.
class AtlasMobileNavigation extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<NavigationDestination> destinations;

  const AtlasMobileNavigation({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.destinations,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero : const Duration(milliseconds: 180);
    return Material(
      color: scheme.surface,
      child: SafeArea(
        top: false,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          child: LayoutBuilder(builder:(context,constraints){
            final scaler=MediaQuery.textScalerOf(context);
            final labelStyle=(theme.textTheme.labelSmall??const TextStyle(fontSize:11)).copyWith(fontWeight:FontWeight.w800);
            final cellWidth=constraints.maxWidth/destinations.length-6;
            // Do not shrink large text to fit five narrow columns. When any
            // label exceeds three lines, use a full-width active caption.
            final compact=destinations.any((destination){
              final painter=TextPainter(text:TextSpan(text:destination.label,style:labelStyle),
                textDirection:Directionality.of(context),textScaler:scaler,maxLines:3);
              painter.layout(maxWidth:cellWidth.clamp(1.0,double.infinity).toDouble());
              final exceeds=painter.didExceedMaxLines;
              painter.dispose();
              return exceeds;
            });
            return Column(mainAxisSize:MainAxisSize.min,children:[
            IntrinsicHeight(child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < destinations.length; index++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: index == selectedIndex,
                    label: destinations[index].label,
                    onTap: () => onSelected(index),
                    child: AnimatedContainer(
                      duration: duration,
                      color: index == selectedIndex
                          ? Color.alphaBlend(scheme.primary.withValues(alpha: .07), scheme.surface)
                          : scheme.surface,
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          excludeFromSemantics:true,
                          onTap: () => onSelected(index),
                          child: ExcludeSemantics(
                            child: Tooltip(message:destinations[index].label,excludeFromSemantics:true,
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 68),
                              padding: const EdgeInsets.fromLTRB(3, 0, 3, 8),
                              child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TweenAnimationBuilder<double>(
                                tween: Tween<double>(end: index == selectedIndex ? 1 : 0),
                                duration: duration,
                                curve: Curves.easeOutCubic,
                                builder: (context, value, _) => SizedBox(height: 3,
                                  child: Align(alignment: AlignmentDirectional.centerStart,
                                    child: FractionallySizedBox(widthFactor: value, heightFactor: 1,
                                      child: const DecoratedBox(decoration: BoxDecoration(gradient: AppGradients.primary))),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              IconTheme(
                                data: IconThemeData(
                                  size: 23,
                                  color: index == selectedIndex ? scheme.primary : scheme.onSurfaceVariant,
                                ),
                                child: index == selectedIndex
                                    ? destinations[index].selectedIcon ?? destinations[index].icon
                                    : destinations[index].icon,
                              ),
                              if(!compact)...[
                              const SizedBox(height: 5),
                              Text(
                                destinations[index].label,
                                softWrap:true,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: index == selectedIndex ? scheme.primary : scheme.onSurfaceVariant,
                                  fontWeight: index == selectedIndex ? FontWeight.w800 : FontWeight.w500,
                                ),
                              ),
                              ],
                            ],
                              ),
                            ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          )),
          if(compact)ExcludeSemantics(child:Padding(
            padding:const EdgeInsets.fromLTRB(12,4,12,8),
            child:Text(destinations[selectedIndex].label,key:const ValueKey('active-navigation-caption'),
              textAlign:TextAlign.center,style:theme.textTheme.labelLarge?.copyWith(color:scheme.primary,fontWeight:FontWeight.w800)),
          )),
          ]);
          }),
        ),
      ),
    );
  }
}
