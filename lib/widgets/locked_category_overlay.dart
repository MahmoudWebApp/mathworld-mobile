import 'package:flutter/material.dart';
import '../config/design_tokens.dart';
import '../utils/locale_text.dart';

/// Visual gate only: callers must use the server's actual access decision.
class LockedCategoryCard extends StatelessWidget {
  final Widget child;
  final bool locked;
  final bool arabic;
  final String name;
  final VoidCallback onUpgrade;
  final Color? accent;
  const LockedCategoryCard({super.key,required this.child,required this.locked,
    required this.arabic,required this.name,required this.onUpgrade,this.accent});

  @override
  Widget build(BuildContext context) {
    if(!locked)return child;
    final lang=arabic?'ar':(Localizations.maybeLocaleOf(context)?.languageCode=='nl'?'nl':'en');
    final theme=Theme.of(context);
    final color=accent ?? theme.colorScheme.primary;
    final foreground=color.computeLuminance() > .179 ? Colors.black : Colors.white;
    return ClipRRect(
      borderRadius:BorderRadius.circular(AppRadius.md),
      child:Stack(fit:StackFit.passthrough,children:[
        ExcludeFocus(child:IgnorePointer(child:ExcludeSemantics(child:child))),
        Positioned.fill(child:Material(
          color:theme.colorScheme.surface.withValues(alpha:theme.brightness == Brightness.dark ? 0.72 : 0.68),
          child:Center(child:Padding(
            padding:const EdgeInsets.all(8),
            child:Column(mainAxisSize:MainAxisSize.min,children:[
              Container(width:40,height:40,decoration:BoxDecoration(
                color:theme.colorScheme.surface,shape:BoxShape.circle,
                border:Border.all(color:theme.colorScheme.outlineVariant)),
                child:Icon(Icons.lock_rounded,color:color,size:22)),
              const SizedBox(height:6),
              Text(pickLocaleText(lang,'فئة مقفلة','Locked topic','Vergrendeld onderwerp'),textAlign:TextAlign.center,
                style:theme.textTheme.labelMedium?.copyWith(fontWeight:FontWeight.w800)),
              const SizedBox(height:8),
              Tooltip(message:pickLocaleText(lang,'ترقية الحساب لفتح $name','Upgrade account to unlock $name','Account upgraden om $name te ontgrendelen'),
                child:FilledButton(
                  style:FilledButton.styleFrom(backgroundColor:color,foregroundColor:foreground,minimumSize:const Size(44,44),
                    padding:const EdgeInsets.symmetric(horizontal:8,vertical:8)),
                  onPressed:onUpgrade,
                  child:Text(pickLocaleText(lang,'ترقية الحساب','Upgrade account','Account upgraden'),textAlign:TextAlign.center,
                    style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700)),
                )),
            ]),
          )),
        )),
      ]),
    );
  }
}
