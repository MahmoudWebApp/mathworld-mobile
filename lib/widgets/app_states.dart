import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../config/design_tokens.dart';
import '../config/atlas_geometry_tokens.dart';
import 'glass_card.dart';
import 'mobile_section.dart';
import '../utils/locale_text.dart';

/// Standard error state used across the application.
class AppErrorView extends StatelessWidget {
  final VoidCallback onRetry;
  final String? message;

  const AppErrorView({super.key, required this.onRetry, this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(child: GlassCard(
          atlasAccent: AppColors.error,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.11),
                  borderRadius: AtlasGeometryTokens.surfaceRadius.resolve(Directionality.of(context)),
                ),
                child: const Icon(Icons.cloud_off_rounded,
                    size: 36, color: AppColors.error),
              ),
              const SizedBox(height: 18),
              Text(
                message ?? 'error_loading'.tr(),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: Text('retry'.tr()),
              ),
            ],
          ),
        )),
      ),
    );
  }
}

/// Standard empty state used across the application.
class AppEmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;
  final Color? iconColor;

  const AppEmptyView({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: (iconColor ?? Theme.of(context).colorScheme.primary).withValues(alpha: 0.1),
                  borderRadius: AtlasGeometryTokens.surfaceRadius.resolve(Directionality.of(context)),
                ),
                child: Icon(icon,
                    size: 34, color: iconColor ?? Theme.of(context).colorScheme.primary),
              ),
              const SizedBox(height: 16),
              Text(title,
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center),
              if (subtitle != null) ...[
                const SizedBox(height: 8),
                Text(subtitle!, textAlign: TextAlign.center),
              ],
              if (action != null) ...[
                const SizedBox(height: 18),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// First content load uses placeholders; small sections, filters and searches
/// use a compact unbranded loader. The caller owns completion/error state.
enum AppLoadingMode { data, search, filter, section }
class AppLoadingView extends StatelessWidget {
  const AppLoadingView({super.key,this.mode=AppLoadingMode.data});
  final AppLoadingMode mode;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder:(context, constraints) {
    if(mode!=AppLoadingMode.data) {
      final height=constraints.hasBoundedHeight
          ? constraints.maxHeight.clamp(0.0,48.0).toDouble():48.0;
      return SizedBox(height:height,child:const Center(child:AppInlineLoader(size:20)));
    }
    return SizedBox(
      height:constraints.hasBoundedHeight?constraints.maxHeight:320,
      child:const AppContentSkeleton(),
    );
  });
}

/// Compact indeterminate action loader, with no logo or icon.
class AppInlineLoader extends StatelessWidget {
  const AppInlineLoader({super.key,this.size=20});
  final double size;
  @override Widget build(BuildContext context)=>Semantics(
    label:pickLocaleText(Localizations.localeOf(context).languageCode,'جارٍ التحميل','Loading','Laden'),
    child:SizedBox.square(
      dimension:size,
      child:CircularProgressIndicator(strokeWidth:2.5,
        color:Theme.of(context).colorScheme.primary,
        value:MediaQuery.disableAnimationsOf(context)?0.7:null),
    ),
  );
}

/// Bounded, non-interactive placeholder list/grid. Animate one opacity layer,
/// not every bar/card, and stop animation when its route/tab is inactive.
class AppSkeletonPulse extends StatefulWidget {
  const AppSkeletonPulse({super.key,required this.child});
  final Widget child;
  @override State<AppSkeletonPulse> createState()=>_AppSkeletonPulseState();
}
class _AppSkeletonPulseState extends State<AppSkeletonPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse=AnimationController(vsync:this,duration:const Duration(milliseconds:1250));
  late final Animation<double> _opacity=Tween<double>(begin:.65,end:1).chain(CurveTween(curve:Curves.easeInOut)).animate(_pulse);
  @override
  void didChangeDependencies(){
    super.didChangeDependencies();
    final animate=TickerMode.of(context)&&!MediaQuery.disableAnimationsOf(context);
    if(!animate){_pulse.stop();_pulse.value=1;}
    else if(!_pulse.isAnimating){_pulse.repeat(reverse:true);}
  }
  @override
  void dispose(){_pulse.dispose();super.dispose();}
  @override
  Widget build(BuildContext context)=>ExcludeSemantics(child:IgnorePointer(
    child:FadeTransition(opacity:_opacity,child:RepaintBoundary(child:widget.child))));
}

enum AppSkeletonLayout { generic, certificate, exam, problem, notebook, report }

class AppContentSkeleton extends StatelessWidget {
  const AppContentSkeleton({super.key,this.cards=false,this.count=4,this.title,this.sectionTitle,this.cardExtent,this.layout=AppSkeletonLayout.generic});
  final AppSkeletonLayout layout;
  final bool cards;
  final int count;
  final String? title,sectionTitle;
  final double? cardExtent;
  @override
  Widget build(BuildContext context) {
    final base=Theme.of(context).colorScheme.onSurface.withValues(alpha:.11);
    Widget bar(double width,double height)=>Container(width:width,height:height,decoration:BoxDecoration(
      color:base,borderRadius:BorderRadius.circular(3),
    ));
    Widget record()=>MobilePanel(padding:const EdgeInsets.all(12),child:Column(
      crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
        Row(children:[
          if(layout==AppSkeletonLayout.certificate)...[bar(32,32),const SizedBox(width:12)],
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            bar(double.infinity,16),const SizedBox(height:8),bar(100,13),
          ])),
        ]),
        if(layout==AppSkeletonLayout.certificate)...[const SizedBox(height:12),bar(120,13),const SizedBox(height:8),bar(170,13)],
        const SizedBox(height:12),
        Wrap(spacing:8,runSpacing:8,children:[bar(120,44),if(layout==AppSkeletonLayout.exam)bar(74,44)]),
      ],
    ));
    Widget problem()=>MobilePanel(padding:const EdgeInsets.all(12),child:Column(
      crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
        Row(children:[bar(36,36),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[bar(double.infinity,16),const SizedBox(height:8),bar(100,13)]))]),
        const SizedBox(height:12),Wrap(spacing:8,runSpacing:8,children:[bar(65,22),bar(90,22)]),
        if(layout==AppSkeletonLayout.notebook)...[const SizedBox(height:12),bar(double.infinity,14),const SizedBox(height:8),bar(120,13)],
        const SizedBox(height:12),const Divider(height:1),const SizedBox(height:10),
        Row(children:[bar(44,20),const Spacer(),bar(90,20)]),
      ],
    ));
    Widget report()=>MobilePanel(padding:const EdgeInsets.all(16),child:Column(
      crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
        bar(140,18),const SizedBox(height:12),bar(double.infinity,9),
        const SizedBox(height:14),Row(children:[Expanded(child:bar(double.infinity,44)),const SizedBox(width:12),Expanded(child:bar(double.infinity,44))]),
        const SizedBox(height:14),bar(double.infinity,66),
      ],
    ));
    Widget item()=>layout==AppSkeletonLayout.report?report():layout==AppSkeletonLayout.problem||layout==AppSkeletonLayout.notebook?problem():layout!=AppSkeletonLayout.generic?record():MobilePanel(
      padding:const EdgeInsets.all(12),
      child:cards
        ? Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Row(children:[bar(44,44),const Spacer(),bar(32,12)]),
            const SizedBox(height:12),bar(double.infinity,14),const SizedBox(height:7),bar(85,12),
            const Spacer(),Align(alignment:AlignmentDirectional.centerEnd,child:bar(42,12)),
            const SizedBox(height:6),bar(double.infinity,5),
            const SizedBox(height:12),bar(double.infinity,24),
          ])
        : Row(children:[bar(36,36),const SizedBox(width:12),Expanded(child:Column(
            mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,
            children:[bar(double.infinity,15),const SizedBox(height:8),bar(120,15),const SizedBox(height:8),bar(75,12)],
          )),const SizedBox(width:8),bar(34,16)]),
    );
    final lang=Localizations.localeOf(context).languageCode;
    return LayoutBuilder(builder:(context,constraints){
      final count=this.count.clamp(1,8).toInt();
      final height=constraints.hasBoundedHeight?constraints.maxHeight:320.0;
      final scale=(MediaQuery.textScalerOf(context).scale(14)/14).clamp(1.0,1.8).toDouble();
      final columns=constraints.maxWidth<332||scale>1.35?1:constraints.maxWidth>=732?3:2;
      final child=cards
        ? GridView.builder(physics:const NeverScrollableScrollPhysics(),padding:const EdgeInsets.all(12),
            gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:columns,mainAxisExtent:(cardExtent??236)*scale,crossAxisSpacing:12,mainAxisSpacing:12),
            itemCount:count,itemBuilder:(_,__)=>item())
        : ListView.separated(physics:const NeverScrollableScrollPhysics(),padding:const EdgeInsets.all(16),itemCount:count,itemBuilder:(_,__)=>item(),separatorBuilder:(_,__)=>const SizedBox(height:12));
      return SizedBox(height:height,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        if(title!=null)Padding(padding:const EdgeInsets.fromLTRB(16,12,16,4),child:Text(title!,style:Theme.of(context).textTheme.headlineSmall)),
        if(sectionTitle!=null)Padding(padding:const EdgeInsets.fromLTRB(16,8,16,4),child:MobileSectionTitle(title:sectionTitle!)),
        Expanded(child:Semantics(label:pickLocaleText(lang,'جارٍ تحميل المحتوى','Loading content','Inhoud laden'),child:AppSkeletonPulse(child:child))),
      ]));
    });
  }
}
