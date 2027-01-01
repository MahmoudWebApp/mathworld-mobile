import 'dart:ui' as ui;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../widgets/mathworld_pagination.dart';
import '../../widgets/mathworld_feedback.dart';
import '../../widgets/mathsuper_file_progress.dart';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/design_tokens.dart';
import '../../utils/math_ratio.dart';
import '../../utils/locale_text.dart';
import '../../core/utils/error_message.dart';
import '../../providers/premium_analytics_provider.dart';
import '../../providers/stage_category_access_provider.dart';
import '../../services/premium_analytics_service.dart';
import '../../providers/learning_journey_provider.dart';
import '../../widgets/app_states.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/mobile_section.dart';
import '../../widgets/math_background.dart';

class PremiumAnalyticsScreen extends ConsumerStatefulWidget {
  const PremiumAnalyticsScreen({super.key});
  @override ConsumerState<PremiumAnalyticsScreen> createState()=>_PremiumAnalyticsScreenState();
}
class _PremiumAnalyticsScreenState extends ConsumerState<PremiumAnalyticsScreen>{
  String _scope='track';
  int _days=0;
  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    final entitlement = ref.watch(studentPremiumProvider);
    final j=entitlement.valueOrNull==true?ref.watch(learningJourneyProvider).valueOrNull:null;
    final enabled=j?.learningSessionsEnabled==true;
    final category=_scope.startsWith('category:')?int.tryParse(_scope.substring(9)):null;
    final validCategory=enabled&&j!.categories.any((c)=>c.categoryId==category)?category:null;
    final scope=validCategory!=null?_scope:'track';
    final AnalyticsFilter filter=enabled?(stageId:j!.stageId,categoryId:validCategory,trackId:j.trackId,days:_days==0?null:_days):allAnalytics;
    final reportProvider=filter==allAnalytics?premiumAnalyticsProvider:filteredPremiumAnalyticsProvider(filter);

    return Scaffold(
      appBar: AppBar(
        title: Text(pickLocaleText(lang, 'تقريري الشخصي', 'My progress report', 'Mijn voortgangsrapport')),
      ),
      body: entitlement.when(
        loading: () => const AppContentSkeleton(count:3,layout:AppSkeletonLayout.report),
        error: (error, _) => AppErrorView(
          message: localizedErrorMessage(error),
          onRetry: () => ref.invalidate(studentPremiumProvider),
        ),
        data: (premium) => premium
            ? Column(children:[
                if(enabled&&j!=null)Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:8),child:Column(children:[
                  DropdownButtonFormField<String>(decoration:InputDecoration(labelText:pickLocaleText(lang,'النطاق','Scope','Bereik'),border:OutlineInputBorder(borderRadius:BorderRadius.circular(12))),isExpanded:true,initialValue:scope,key:ValueKey(scope),onChanged:(v)=>setState(()=>_scope=v??'track'),items:[
                    DropdownMenuItem(value:'track',child:Text(pickLocaleText(lang,'الصف أو المساق الحالي','Current grade or course','Huidig leerjaar of cursus'))),
                    
                    
                    for(final c in j.categories)DropdownMenuItem(value:'category:'+c.categoryId.toString(),child:Text(c.getName(lang),overflow:TextOverflow.ellipsis)),
                  ]),
                  const SizedBox(height:12),
                  DropdownButtonFormField<int>(decoration:InputDecoration(labelText:pickLocaleText(lang,'الفترة','Period','Periode'),border:OutlineInputBorder(borderRadius:BorderRadius.circular(12))),isExpanded:true,initialValue:_days,key:ValueKey(_days),onChanged:(v)=>setState(()=>_days=v??0),items:[
                    DropdownMenuItem(value:0,child:Text(pickLocaleText(lang,'كل الوقت','All time','Alle tijd'))),
                    for(final d in [7,30,90,365])DropdownMenuItem(value:d,child:Text(pickLocaleText(lang,'آخر $d يوم','Last $d days','Laatste $d dagen'))),
                  ]),
                ])),
                Expanded(child:ref.watch(reportProvider).when(skipLoadingOnRefresh:true,skipLoadingOnReload:false,
                loading: () => const AppContentSkeleton(count:3,layout:AppSkeletonLayout.report),
                error: (error, _) => AppErrorView(
                  message: localizedErrorMessage(error),
                  onRetry: () => ref.invalidate(reportProvider),
                ),
                data: (report) => _ReportBody(key:ValueKey(filter),report: report,onRefresh:()=>ref.refresh(reportProvider.future).then((_){})),
              )),])
            : Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: GlassCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.lock_outline_rounded,
                            color: AppColors.primary, size: 42),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          pickLocaleText(lang, 'التقرير المتقدم من مزايا Premium',
                              'Advanced reports are a Premium feature',
                              'Uitgebreide rapporten zijn een Premium-functie'),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          pickLocaleText(lang,
                              'تقدر تحل عدد غير محدود من المسائل ضمن الفئتين المجانيتين بكل مرحلة.',
                              'You can still solve unlimited questions in two free categories per stage.',
                              'Je kunt onbeperkt opgaven oplossen in twee gratis onderwerpen per niveau.'),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          pickLocaleText(lang, 'يمكن للأدمن تفعيل Premium حالياً.',
                              'An administrator can grant Premium for now.',
                              'Een beheerder kan Premium voorlopig activeren.'),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _ReportBody extends ConsumerStatefulWidget {
  const _ReportBody({super.key,required this.report,required this.onRefresh});

  final PremiumAnalyticsReport report;
  final Future<void> Function() onRefresh;

  @override ConsumerState<_ReportBody> createState()=>_ReportBodyState();
}
class _ReportBodyState extends ConsumerState<_ReportBody>{
  int _categoryPage=1,_attemptPage=1;
  PremiumAnalyticsReport get report=>widget.report;
  Future<void> Function() get onRefresh=>widget.onRefresh;
  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    final ar = lang == 'ar';
    final exportLang = lang == 'nl' ? 'nl' : (ar ? 'ar' : 'en');
    final color = Theme.of(context).colorScheme.primary;
    final categoryPages=(report.categories.length+4)~/5;
    final attemptPages=((report.recentAttempts?.length??0)+4)~/5;
    final categoryPage=_categoryPage.clamp(1,categoryPages<1?1:categoryPages).toInt();
    final attemptPage=_attemptPage.clamp(1,attemptPages<1?1:attemptPages).toInt();
    final total = report.totalProblems;
    final completion = total != null && total > 0 ? (report.solvedProblems / total).clamp(0.0, 1.0).toDouble() : 0.0;
    final correctness = report.attempts <= 0
        ? null
        : 100 * report.correctAttempts / report.attempts;
    final sortedTopics = [...report.categories]..sort((a,b)=>b.solvedProblems.compareTo(a.solvedProblems));
    final chartTopics = sortedTopics.take(10).toList();
    final largest = chartTopics.isEmpty ? 0 : chartTopics.first.solvedProblems;
    final chartStep = largest > 0 ? (largest / 4).ceil() : 1;
    final chartMax = chartStep * 4;

    final attemptedCategories=report.categories.where((c)=>c.attempts>0).toList();
    // Use the observed ratio only, and disclose the underlying attempt count.
    attemptedCategories.sort((a,b)=>(b.correctAttempts/b.attempts).compareTo(a.correctAttempts/a.attempts));
    final strongest=attemptedCategories.isNotEmpty?attemptedCategories.first:null;
    final weakest=attemptedCategories.length>1 && attemptedCategories.last.correctAttempts/attemptedCategories.last.attempts < attemptedCategories.first.correctAttempts/attemptedCategories.first.attempts?attemptedCategories.last:null;
    final metrics = <(String, int, IconData)>[
      (
        pickLocaleText(lang, 'مسائل محلولة', 'Unique solved', 'Uniek opgelost'),
        report.solvedProblems,
        Icons.verified_outlined,
      ),
      (
        pickLocaleText(lang, 'المحاولات', 'Attempts', 'Pogingen'),
        report.attempts,
        Icons.fact_check_outlined,
      ),
      (
        pickLocaleText(lang, 'إجابات صحيحة', 'Correct answers', 'Goede antwoorden'),
        report.correctAttempts,
        Icons.check_circle_outline_rounded,
      ),
      (
        pickLocaleText(lang, 'النقاط', 'Points', 'Punten'),
        report.awardedPoints,
        Icons.stars_rounded,
      ),
    ];

    return MathBackground(
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.insights_rounded, color: color, size: 28),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: Text(
                        pickLocaleText(lang, 'إحصائياتي المتقدمة', 'My advanced analytics', 'Mijn uitgebreide analyses'),
                        style: Theme.of(context).textTheme.titleLarge,
                      )),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(pickLocaleText(lang, 'البيانات من محاولاتك المحفوظة، وليست أرقاماً تقديرية.',
                      'Stats are calculated from saved attempts, not estimates.',
                      'Statistieken worden berekend uit opgeslagen pogingen, geen schattingen.')),
                  if(report.scoreBasis=='PermanentAchievements')Text(pickLocaleText(lang,'النقاط حسب تاريخ اكتسابها، ودفتر الأخطاء يعرض الحالة الحالية. زمن الجلسات الموجهة غير مقاس.','Points follow original earn dates; review errors show current state. Guided-session time is not measured.','Punten volgen de oorspronkelijke datum; herhaalfouten tonen de huidige status. Tijd in begeleide sessies wordt niet gemeten.')),
                  const SizedBox(height: AppSpacing.md),
                  if (total != null && total > 0) ...[
                    Text('${pickLocaleText(lang, 'الإنجاز', 'Completion', 'Voltooiing')}: ${mathRatio(report.solvedProblems, total)}'),
                    const SizedBox(height: AppSpacing.sm),
                    LearningProgressBar(value:completion,height:7),
                    Text('${(completion * 100).toStringAsFixed(1)}%'),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  Text(
                    pickLocaleText(lang, 'دقة المحاولات: ${correctness==null?"—":"${correctness.toStringAsFixed(1)}%"}',
                        'Attempt accuracy: ${correctness==null?"—":"${correctness.toStringAsFixed(1)}%"}',
                        'Nauwkeurigheid: ${correctness==null?"—":"${correctness.toStringAsFixed(1)}%"}'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: color, fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: metrics.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                // Single column on very small phones or with enlarged text:
                // prevent Arabic metric labels from overflowing the card.
                crossAxisCount: MediaQuery.sizeOf(context).width < 390 ||
                        MediaQuery.textScalerOf(context).scale(1) > 1.25
                    ? 1
                    : 2,
                mainAxisSpacing: AppSpacing.md,
                crossAxisSpacing: AppSpacing.md,
                mainAxisExtent: 166,
              ),
              itemBuilder: (context, index) {
                final stat = metrics[index];
                return GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(stat.$3, color: index == 3 ? AppColors.pointsGold(context) : color, size: 23),
                      const SizedBox(height: AppSpacing.sm),
                      Text('${stat.$2}', style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800, color: index == 3 ? (AppColors.pointsGold(context)) : null)),
                      Text(
                        stat.$1,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            if(chartTopics.isNotEmpty)...[
              GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                Text(pickLocaleText(lang,'مخطط المسائل المحلولة حسب الفئة','Solved questions by topic','Opgeloste opgaven per onderwerp'),style:Theme.of(context).textTheme.titleMedium),
                const SizedBox(height:12),
                Directionality(textDirection:ui.TextDirection.ltr,child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
                  for(var i=0;i<=4;i++)Text('${i*chartStep}',style:Theme.of(context).textTheme.labelSmall),
                ])),
                for(final category in chartTopics)...[
                  const SizedBox(height:10),
                  Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
                    Expanded(child:Text(category.localizedCategoryName(lang),style:Theme.of(context).textTheme.bodySmall)),
                    const SizedBox(width:8),
                    Text('${category.solvedProblems}',style:TextStyle(color:color,fontWeight:FontWeight.w700)),
                  ]),
                  const SizedBox(height:5),
                  Directionality(textDirection:ui.TextDirection.ltr,child:Semantics(
                    label:pickLocaleText(lang,'عدد المسائل المحلولة','Solved questions','Opgeloste opgaven'),value:'${category.solvedProblems}',
                    child:ClipRRect(borderRadius:BorderRadius.circular(2),child:SizedBox(height:10,child:ColoredBox(
                      color:color.withValues(alpha:.10),child:Align(alignment:Alignment.centerLeft,child:FractionallySizedBox(
                        widthFactor:(category.solvedProblems/chartMax).clamp(0.0,1.0).toDouble(),heightFactor:1,
                        child:const DecoratedBox(decoration:BoxDecoration(gradient:AppGradients.primary)),
                      )),
                    ))),
                  )),
                ],
                if(report.categories.length>10)Padding(padding:const EdgeInsets.only(top:12),child:Text(pickLocaleText(lang,'أعلى 10 فئات حسب عدد المسائل المحلولة.','Top 10 topics by solved questions.','Top 10 onderwerpen op opgeloste opgaven.'),style:Theme.of(context).textTheme.bodySmall)),
              ])),
              const SizedBox(height:AppSpacing.lg),
            ],
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(pickLocaleText(lang, 'تقدم الفئات', 'Category progress', 'Voortgang per onderwerp'),
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.md),
                  if(strongest!=null) ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.trending_up,color:AppColors.success),title:Text(pickLocaleText(lang,'أعلى دقة مسجلة','Highest observed accuracy','Hoogste nauwkeurigheid')),subtitle:Text('${strongest.localizedCategoryName(lang)} · ${(100*strongest.correctAttempts/strongest.attempts).toStringAsFixed(0)}% · ${strongest.attempts} ${pickLocaleText(lang,'محاولة','attempts','pogingen')}')),
                  if(weakest!=null) ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.refresh,color:AppColors.warning),title:Text(pickLocaleText(lang,'فئة تحتاج مراجعة','Category to review','Onderwerp om te herhalen')),subtitle:Text('${weakest.localizedCategoryName(lang)} · ${(100*weakest.correctAttempts/weakest.attempts).toStringAsFixed(0)}% · ${weakest.attempts} ${pickLocaleText(lang,'محاولة','attempts','pogingen')}')),
                  if (report.categories.isEmpty)
                    Text(pickLocaleText(lang, 'ما عندك محاولات بعد. ابدأ بحل المسائل.',
                        'No attempts yet. Start practising.',
                        'Nog geen pogingen. Begin met oefenen.'))
                  else
                    ...report.categories.skip((categoryPage-1)*5).take(5).map((category) => Column(
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(category.localizedCategoryName(lang),
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(pickLocaleText(lang,
                              'المحاولات: ${category.attempts} · الدقة: ${category.attempts == 0 ? "—" : "${(100 * category.correctAttempts / category.attempts).toStringAsFixed(0)}%"}',
                              'Attempts: ${category.attempts} · Accuracy: ${category.attempts == 0 ? "—" : "${(100 * category.correctAttempts / category.attempts).toStringAsFixed(0)}%"}',
                              'Pogingen: ${category.attempts} · Nauwkeurigheid: ${category.attempts == 0 ? "—" : "${(100 * category.correctAttempts / category.attempts).toStringAsFixed(0)}%"}')),
                          trailing: Text(
                            mathRatio(category.solvedProblems, category.totalProblems),
                            style: TextStyle(fontWeight: FontWeight.bold, color: color),
                          ),
                        ),
                        if (category.masteredProblems != null) Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(children: [
                            Expanded(child: Text(pickLocaleText(lang, 'الإتقان الحالي', 'Current mastery', 'Huidige beheersing'))),
                            Text(mathRatio(category.masteredProblems, category.totalProblems), style: const TextStyle(fontWeight: FontWeight.w700)),
                          ]),
                        ),
                        const Divider(height: 1),
                      ],
                    )),
                  if(categoryPages>1)MathWorldPagination(page:categoryPage,pageCount:categoryPages,arabic:ar,onChanged:(p)=>setState(()=>_categoryPage=p)),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (report.recentAttempts != null) ...[
              GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(pickLocaleText(lang, 'آخر المحاولات', 'Recent attempts', 'Recente pogingen'), style: Theme.of(context).textTheme.titleLarge),
                if (report.recentAttempts!.isEmpty) Text(pickLocaleText(lang, 'لا توجد محاولات في هذا النطاق.', 'No attempts in this scope.', 'Geen pogingen in dit bereik.')),
                for (final attempt in report.recentAttempts!.skip((attemptPage-1)*5).take(5))
                  ListTile(contentPadding: EdgeInsets.zero,
                    leading: Icon(attempt.isCorrect ? Icons.check_circle_outline : Icons.cancel_outlined,
                      color: attempt.isCorrect ? Colors.green : Theme.of(context).colorScheme.error),
                    title: Text(attempt.localizedTitle(lang)),
                    subtitle: Text(DateFormat.yMMMd(intlLocaleFor(lang)).add_jm().format(attempt.submittedAtUtc.toLocal())),
                    trailing: Text(attempt.isCorrect ? pickLocaleText(lang, 'صحيحة', 'Correct', 'Goed') : pickLocaleText(lang, 'خاطئة', 'Incorrect', 'Fout'))),
                if(attemptPages>1)MathWorldPagination(page:attemptPage,pageCount:attemptPages,arabic:ar,onChanged:(p)=>setState(()=>_attemptPage=p)),
              ])),
              const SizedBox(height: AppSpacing.lg),
            ],
            _PdfShareButton(report: report),
            const SizedBox(height: AppSpacing.sm),
            FilledButton.icon(
              onPressed: () async {
                try {
                  final bytes=await prepareMathSuperFile(context,
                    message: pickLocaleText(lang, 'جارٍ تجهيز الملف…', 'Preparing file…', 'Bestand voorbereiden…'),
                    prepare: () => ref.read(premiumAnalyticsServiceProvider).exportCsv(language:exportLang,filter:report.filter),
                  );
                  if(!context.mounted)return;
                  final origin = context.findRenderObject() as RenderBox?;
                  await SharePlus.instance.share(
                    ShareParams(
                      files: [
                        XFile.fromData(bytes, mimeType: 'text/csv'),
                      ],
                      fileNameOverrides: const ['mathworld-premium-report.csv'],
                      subject: pickLocaleText(lang, 'تقرير MathWorld', 'MathWorld report', 'MathWorld-rapport'),
                      sharePositionOrigin: origin == null
                          ? null
                          : origin.localToGlobal(Offset.zero) & origin.size,
                    ),
                  );
                } catch (_) {
                  if (!context.mounted) return;
                  showMathWorldNotice(context,pickLocaleText(lang,
                        'تعذّر مشاركة الملف. يمكنك نسخ البيانات بدلاً منها.',
                        'Unable to share the CSV file. Try copying the table.',
                        'Kan het CSV-bestand niet delen. Probeer de tabel te kopiëren.'),kind:MathWorldNoticeKind.error);
                }
              },
              style:FilledButton.styleFrom(backgroundColor:const Color(0xFF217346),foregroundColor:Colors.white,minimumSize:const Size(0,44),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))),
              icon: const Icon(Icons.table_chart_outlined),
              label: Text(pickLocaleText(lang, 'مشاركة ملف CSV / Excel', 'Share Excel-ready CSV file', 'Excel-compatibel CSV-bestand delen')),
            ),
            const SizedBox(height: AppSpacing.sm),
            _XlsxDownloadButton(filter:report.filter),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: () async {
                try {
                  final bytes=await prepareMathSuperFile(context,
                    message: pickLocaleText(lang, 'جارٍ تجهيز الملف…', 'Preparing file…', 'Bestand voorbereiden…'),
                    prepare: () => ref.read(premiumAnalyticsServiceProvider).exportCsv(language:exportLang,filter:report.filter),
                  );
                  if(!context.mounted)return;
                  await Clipboard.setData(ClipboardData(text:utf8.decode(bytes.sublist(3))));
                }catch(_){if(context.mounted)showMathWorldNotice(context,pickLocaleText(lang,'تعذّر تحميل التقرير','Could not load report','Kan rapport niet laden'),kind:MathWorldNoticeKind.error);return;}
                if (!context.mounted) return;
                showMathWorldNotice(context,pickLocaleText(lang,
                      'تم نسخ جدول CSV؛ يمكنك لصقه في برنامج جداول.',
                      'CSV copied; paste it into your spreadsheet app.',
                      'CSV gekopieerd; plak het in je spreadsheet-app.'),kind:MathWorldNoticeKind.success);
              },
              icon: const Icon(Icons.content_copy_rounded),
              label: Text(pickLocaleText(lang, 'نسخ جدول CSV', 'Copy CSV table', 'CSV-tabel kopiëren')),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Text(
                pickLocaleText(lang,
                    'يمكنك مشاركة PDF وExcel وCSV باللغة الحالية وبنفس فلاتر التقرير من الخادم.',
                    'Share PDF, Excel and CSV in the current language using the same server report filters.',
                    'Deel PDF, Excel en CSV in de huidige taal met dezelfde rapportfilters van de server.'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _XlsxDownloadButton extends ConsumerStatefulWidget {
  const _XlsxDownloadButton({required this.filter});
  final AnalyticsFilter filter;

  @override
  ConsumerState<_XlsxDownloadButton> createState() =>
      _XlsxDownloadButtonState();
}

class _XlsxDownloadButtonState extends ConsumerState<_XlsxDownloadButton> {
  bool _sharing = false;

  Future<void> _shareExcel() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    final lang = context.locale.languageCode;
    final exportLang = lang == 'nl' ? 'nl' : (lang == 'ar' ? 'ar' : 'en');
    try {
      final bytes = await prepareMathSuperFile(context,
        message: pickLocaleText(lang, 'جارٍ تجهيز الملف…', 'Preparing file…', 'Bestand voorbereiden…'),
        prepare: () => ref.read(premiumAnalyticsServiceProvider)
          .exportXlsx(language: exportLang,filter:widget.filter),
      );
      if (!mounted) return;
      final origin = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(ShareParams(
        files: [
          XFile.fromData(
            bytes,
            name: 'mathworld-premium-analytics.xlsx',
            mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          ),
        ],
        fileNameOverrides: const ['mathworld-premium-analytics.xlsx'],
        subject: pickLocaleText(lang, 'تقرير MathWorld بصيغة Excel', 'MathWorld Excel report', 'MathWorld Excel-rapport'),
        sharePositionOrigin: origin == null
            ? null
            : origin.localToGlobal(Offset.zero) & origin.size,
      ));
    } catch (_) {
      if (!mounted) return;
      showMathWorldNotice(context,pickLocaleText(lang,
            'تعذّر تجهيز ملف Excel. تأكد من اشتراك Premium والاتصال.',
            'Could not export Excel. Check Premium access and your connection.',
            'Kan Excel niet exporteren. Controleer Premium-toegang en je verbinding.'),kind:MathWorldNoticeKind.error);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    return FilledButton.icon(
      style:FilledButton.styleFrom(backgroundColor:const Color(0xFF217346),foregroundColor:Colors.white,minimumSize:const Size(0,44),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))),
      onPressed: _sharing ? null : _shareExcel,
      icon: _sharing
          ? const SizedBox(
              width: 18,
              height: 18,
              child: AppInlineLoader(size:18),
            )
          : const Icon(Icons.table_chart_outlined),
      label: Text(_sharing
          ? pickLocaleText(lang, 'جارٍ تجهيز Excel…', 'Preparing Excel…', 'Excel voorbereiden…')
          : pickLocaleText(lang, 'مشاركة تقرير Excel (XLSX)', 'Share native Excel workbook (XLSX)', 'Excel-werkmap delen (XLSX)')),
    );
  }
}


/// Kept separate from the report view so export progress does not rebuild
/// the entire analytics page. The source report is already Premium-gated.
class _PdfShareButton extends ConsumerStatefulWidget {
  const _PdfShareButton({required this.report});
  final PremiumAnalyticsReport report;

  @override
  ConsumerState<_PdfShareButton> createState() => _PdfShareButtonState();
}

class _PdfShareButtonState extends ConsumerState<_PdfShareButton> {
  bool _sharing = false;

  Future<void> _sharePdf() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    final lang = context.locale.languageCode;
    final exportLang = lang == 'nl' ? 'nl' : (lang == 'ar' ? 'ar' : 'en');
    try {
      final bytes = await prepareMathSuperFile(context,
        message: pickLocaleText(lang, 'جارٍ تجهيز الملف…', 'Preparing file…', 'Bestand voorbereiden…'),
        prepare: () => ref.read(premiumAnalyticsServiceProvider).exportPdf(language:exportLang,filter:widget.report.filter),
      );
      if (!mounted) return;
      final origin = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(ShareParams(
        files: [
          XFile.fromData(
            bytes,
            name: 'mathworld-premium-analytics.pdf',
            mimeType: 'application/pdf',
          ),
        ],
        fileNameOverrides: const ['mathworld-premium-analytics.pdf'],
        subject: pickLocaleText(lang, 'تقرير MathWorld PDF', 'MathWorld PDF report', 'MathWorld PDF-rapport'),
        sharePositionOrigin: origin == null
            ? null : origin.localToGlobal(Offset.zero) & origin.size,
      ));
    } catch (_) {
      if (!mounted) return;
      showMathWorldNotice(context,pickLocaleText(lang,
            'تعذّر إنشاء PDF. تأكد من الاتصال بالإنترنت، ثم أعد المحاولة.',
            'Could not create the PDF. Check your connection and retry.',
            'Kan PDF niet maken. Controleer je verbinding en probeer opnieuw.'),kind:MathWorldNoticeKind.error);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    return FilledButton.icon(
      style:FilledButton.styleFrom(backgroundColor:const Color(0xFFB91C1C),foregroundColor:Colors.white,minimumSize:const Size(0,44),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))),
      onPressed: _sharing ? null : _sharePdf,
      icon: _sharing
          ? const SizedBox(width: 18, height: 18,
              child: AppInlineLoader(size:18))
          : const Icon(Icons.picture_as_pdf_outlined),
      label: Text(_sharing
          ? pickLocaleText(lang, 'جارٍ تجهيز PDF…', 'Preparing PDF…', 'PDF voorbereiden…')
          : pickLocaleText(lang, 'مشاركة تقرير PDF', 'Share PDF report', 'PDF-rapport delen')),
    );
  }
}
