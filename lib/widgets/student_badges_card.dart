import 'dart:ui' as ui;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'mathworld_pagination.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_routes.dart';
import '../config/design_tokens.dart';
import '../providers/student_badges_provider.dart';
import 'mobile_section.dart';
import 'student_grid_header.dart';
import 'atlas_achievement_tile.dart';
import 'app_states.dart';
import '../services/student_badges_service.dart';

IconData _badgeIcon(String icon) => switch (icon) {
  'graduation' => Icons.school_rounded,
  'trophy' => Icons.emoji_events_rounded,
  'crown' => Icons.workspace_premium_rounded,
  'puzzle' => Icons.extension_rounded,
  'gem' => Icons.diamond_rounded,
  'target' => Icons.gps_fixed_rounded,
  'flame' => Icons.local_fire_department_rounded,
  'bolt' => Icons.bolt_rounded,
  'globe' => Icons.public_rounded,
  _ => Icons.military_tech_rounded,
};

String _badgeUnit(String unit, bool ar) => switch (unit) {
  'days' => ar ? 'أيام متتالية' : 'Consecutive days',
  'categories' => ar ? 'فئات مكتملة' : 'Completed categories',
  'mastered' => ar ? 'مسائل متقنة' : 'Mastered problems',
  'stages' => ar ? 'مراحل' : 'Stages',
  _ => ar ? 'مسائل' : 'Problems',
};

class StudentBadgesCard extends ConsumerStatefulWidget {
  const StudentBadgesCard({super.key,this.showAll=false,this.loadSummary=true,this.compactPreview=false});
  final bool compactPreview;
  final bool showAll;
  final bool loadSummary;

  @override ConsumerState<StudentBadgesCard> createState()=>_StudentBadgesCardState();
}
class _StudentBadgesCardState extends ConsumerState<StudentBadgesCard>{
  int _page=1;
  bool get showAll=>widget.showAll;
  bool get loadSummary=>widget.loadSummary;
  void _showPremiumBadge(BuildContext context, String badgeName, bool ar) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.lock_outline_rounded,
                  size: 32, color: AppColors.brandViolet),
              const SizedBox(height: AppSpacing.md),
              Text(
                ar ? 'شارة Premium مقفولة' : 'Locked Premium badge',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                ar
                    ? 'شارة «$badgeName» تظهر لك للتعرّف عليها، ويمكن فتحها عند ترقية حسابك إلى Premium.'
                    : 'The “$badgeName” badge stays visible for you to discover. Upgrade to Premium to unlock it.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    Navigator.pushNamed(context, AppRoutes.premiumBenefits);
                  },
                  child: Text(ar
                      ? 'عرض المميزات وترقية الحساب'
                      : 'View benefits and upgrade'),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
    );
  }

  double _progress(MathBadge badge)=>badge.requiredSolved>0?(badge.currentProgress/badge.requiredSolved).clamp(0.0,1.0).toDouble():0;
  List<MathBadge> _featured(List<MathBadge> badges){
    final earned=badges.where((b)=>b.isAvailable&&b.earned).toList()..sort((a,b){
      final x=a.milestoneReachedAtUtc,y=b.milestoneReachedAtUtc;
      if(x!=null&&y!=null)return y.compareTo(x);
      if(x!=null)return -1;
      if(y!=null)return 1;
      return b.requiredSolved.compareTo(a.requiredSolved);
    });
    final pending=badges.where((b)=>b.isAvailable&&!b.earned).toList()..sort((a,b)=>_progress(b).compareTo(_progress(a)));
    return [...earned,...pending,...badges.where((b)=>!b.isAvailable)].take(4).toList();
  }
  Widget _tile(BuildContext context,MathBadge badge,bool ar){
    final locked=!badge.isAvailable,earned=badge.isAvailable&&badge.earned;
    final name=ar?badge.titleAr:badge.titleEn,description=ar?badge.descriptionAr:badge.descriptionEn;
    final progress = _progress(badge);
    final theme = Theme.of(context);
    return AtlasAchievementTile(
      name: name,
      stateLabel: locked ? (ar ? 'Premium مقفولة' : 'Premium locked')
          : earned ? (ar ? 'مكتسبة' : 'Earned') : (ar ? 'قيد الإنجاز' : 'In progress'),
      icon: _badgeIcon(badge.icon),
      earned: earned,
      locked: locked,
      onTap: locked ? () => _showPremiumBadge(context,name,ar) : null,
      details: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if(showAll && earned && badge.milestoneReachedAtUtc!=null)
          Text((ar?'بلوغ الهدف: ':'Milestone reached: ')+DateFormat.yMMMd(context.locale.languageCode).format(badge.milestoneReachedAtUtc!.toLocal()),style:theme.textTheme.bodySmall),
        if(showAll && description.isNotEmpty)
          Text(description,style:theme.textTheme.bodySmall),
        if(!locked)...[
          Directionality(textDirection:ui.TextDirection.ltr,child:Text('${badge.currentProgress}/${badge.requiredSolved}',style:theme.textTheme.labelLarge)),
          if(showAll)Text(_badgeUnit(badge.unit,ar),style:theme.textTheme.labelSmall),
          const SizedBox(height:6),
          LearningProgressBar(value:progress,height:4),
        ] else
          Text(ar?'ترقية الحساب':'Upgrade account',style:theme.textTheme.labelSmall?.copyWith(color:theme.colorScheme.primary)),
      ]),
    );
  }
  Widget _grid(BuildContext context,List<MathBadge> badges,bool ar)=>LayoutBuilder(builder:(context,limits){
    final columns=limits.maxWidth<350||MediaQuery.textScalerOf(context).scale(14)>18?1:limits.maxWidth>=760?3:2;
    final width=(limits.maxWidth-(columns-1)*12)/columns;
    return Wrap(spacing:12,runSpacing:16,children:[for(final b in badges)SizedBox(width:width,child:_tile(context,b,ar))]);
  });
  Widget _placeholder(BuildContext context)=>LayoutBuilder(builder:(context,limits){
    final columns=limits.maxWidth<350||MediaQuery.textScalerOf(context).scale(14)>18?1:limits.maxWidth>=760?3:2;
    final width=(limits.maxWidth-(columns-1)*12)/columns;
    final base=Theme.of(context).colorScheme.onSurface.withValues(alpha:.11);
    Widget bar(double w,double h)=>Container(width:w,height:h,decoration:BoxDecoration(color:base,borderRadius:BorderRadius.circular(6)));
    return Semantics(label:context.locale.languageCode=='ar'?'جارٍ تحميل الشارات':'Loading badges',child:AppSkeletonPulse(
      child:Wrap(spacing:12,runSpacing:16,children:[
        for(var i=0;i<(showAll?5:4);i++)SizedBox(width:width,child:MobilePanel(padding:const EdgeInsets.all(12),child:Column(children:[
          bar(showAll?54:44,showAll?54:44),const SizedBox(height:12),
          bar(70,14),const SizedBox(height:6),bar(42,12),const SizedBox(height:5),bar(double.infinity,4),
        ]))),
      ]),
    ));
  });
  @override Widget build(BuildContext context){
    final ar=context.locale.languageCode=='ar';
    final state=loadSummary||showAll?ref.watch(studentBadgesProvider):null;
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      if(showAll)StudentGridHeader(title:ar?'الشارات والإنجازات':'Badges & achievements',color:const Color(0xFF514018),accent:AppColors.rewardGold,icon:Icons.military_tech_outlined),
      if(showAll)Align(alignment:AlignmentDirectional.centerEnd,child:TextButton.icon(onPressed:()=>ref.invalidate(studentBadgesProvider),icon:const Icon(Icons.refresh),label:Text(ar?'تحديث':'Refresh'))) else MobileSectionTitle(title:ar?'الشارات والإنجازات':'Badges & achievements',actionLabel:showAll?(ar?'تحديث':'Refresh'):(ar?'عرض الكل':'View all'),onAction:showAll?()=>ref.invalidate(studentBadgesProvider):()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>Scaffold(appBar:AppBar(title:Text(ar?'جميع الشارات':'All badges')),body:SafeArea(child:SingleChildScrollView(padding:AppSpacing.studentPage,child:const StudentBadgesCard(showAll:true))))))),
      const SizedBox(height:8),
      if(state==null)Text(ar?'عرض الشارات والإنجازات':'View badges and achievements',style:Theme.of(context).textTheme.bodySmall)
      else state.when(loading:()=>widget.compactPreview&&!showAll?const AppInlineLoader(size:18):_placeholder(context),error:(_,__)=>TextButton.icon(onPressed:()=>ref.invalidate(studentBadgesProvider),icon:const Icon(Icons.refresh),label:Text(ar?'تعذّر تحميل الشارات':'Could not load badges')),data:(result){
        final badges=result.badges;
        final featured=_featured(badges);
        if(widget.compactPreview&&!showAll){
          final earned=featured.where((b)=>b.isAvailable&&b.earned).toList();
          return MobilePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Row(children:[
              MobileMedal(icon:Icons.emoji_events_rounded,earned:result.earnedCount>0,size:42),
              const SizedBox(width:10),
              Expanded(child:Text(result.earnedCount>0?(ar?'شاراتك المكتسبة: ${result.earnedCount}':'Your badges: ${result.earnedCount}'):(ar?'كل خطوة إنجاز!':'Every step counts!'),style:Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight:FontWeight.w800))),
            ]),
            if(earned.isNotEmpty)...[const SizedBox(height:8),Wrap(spacing:8,runSpacing:8,children:[
              for(final b in earned)Tooltip(message:ar?b.titleAr:b.titleEn,child:MobileMedal(icon:_badgeIcon(b.icon),earned:true,size:40)),
            ])],
          ]));
        }
        final groups=<String,List<MathBadge>>{
          ar?'مكتسبة':'Earned':badges.where((b)=>b.isAvailable&&b.earned).toList(),
          ar?'قيد الإنجاز':'In progress':badges.where((b)=>b.isAvailable&&!b.earned).toList(),
          ar?'شارات Premium':'Premium badges':badges.where((b)=>!b.isAvailable).toList(),
        };
        final ordered=[for(final group in groups.values)...group];
        final pages=(ordered.length+4)~/5;
        final page=_page.clamp(1,pages<1?1:pages).toInt();
        final visible=ordered.skip((page-1)*5).take(5).map((b)=>b.key).toSet();
        return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          MobilePanel(child:Row(children:[
            MobileMedal(icon:Icons.emoji_events_rounded,earned:result.earnedCount>0,size:48),
            const SizedBox(width:12),
            Expanded(child:Text(ar?'الشارات المكتسبة':'Earned badges',style:Theme.of(context).textTheme.titleSmall)),
            Flexible(child:Directionality(textDirection:ui.TextDirection.ltr,child:Text('${result.earnedCount} / ${badges.where((b)=>b.isAvailable).length}',style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w900)))),
          ])),
          const SizedBox(height:12),
          if(showAll)...[for(final group in groups.entries)if(group.value.any((b)=>visible.contains(b.key)))...[Text(group.key,style:Theme.of(context).textTheme.titleMedium),const SizedBox(height:8),_grid(context,group.value.where((b)=>visible.contains(b.key)).toList(),ar),const SizedBox(height:16)],if(pages>1)MathWorldPagination(page:page,pageCount:pages,arabic:ar,onChanged:(p)=>setState(()=>_page=p))]else...[
            if(featured.isEmpty)Text(ar?'ابدأ التدريب لجمع الشارات.':'Start practicing to earn badges.')else _grid(context,featured,ar),
          ],
        ]);
      }),
    ]);
  }
}
