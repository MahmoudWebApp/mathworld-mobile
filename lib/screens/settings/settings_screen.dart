import '../../widgets/premium_crown.dart';
import '../../widgets/student_customization.dart';
import '../../providers/student_customization_provider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../widgets/student_grid_header.dart';
import '../../widgets/mathworld_feedback.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_routes.dart';
import '../../config/locale_policy.dart';
import 'dutch_curriculum_preview_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../config/design_tokens.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/stages_provider.dart';
import '../../providers/social_link_status_provider.dart';
import '../../services/google_identity_service.dart';
import '../../core/utils/error_message.dart';
import '../../core/errors/app_exception.dart';
import '../../utils/layout_utils.dart';
import '../../widgets/mobile_section.dart';
import '../../widgets/app_states.dart';
import '../../widgets/account_password_dialog.dart';
import '../../widgets/platform_contact_card.dart';
import '../../utils/locale_text.dart';

final appVersionLabelProvider = FutureProvider<String>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return formatAppVersionLabel(info.version, info.buildNumber);
});

@visibleForTesting
String formatAppVersionLabel(String version, String buildNumber) =>
    buildNumber.trim().isEmpty ? version : '$version ($buildNumber)';

/// Single entry for both changing stage and choosing a grade within it.
class LearningStageSettingsEntry extends StatelessWidget {
  const LearningStageSettingsEntry({super.key,required this.color,this.stageName});
  final Color color;
  final String? stageName;
  @override
  Widget build(BuildContext context) {
    final lang=Localizations.localeOf(context).languageCode;
    return MobileActionRow(
      icon:Icons.school_outlined,color:color,
      title:pickLocaleText(lang,'المرحلة والصف','Stage and grade','Niveau en leerjaar'),
      subtitle:stageName??pickLocaleText(lang,'اختر مرحلتك وصفك','Choose your stage and grade','Kies je niveau en leerjaar'),
      onTap:()=>Navigator.pushNamed(context,AppRoutes.learningStage),
    );
  }
}

/// Displays appearance, language, legal, and account preferences.
class SettingsScreen extends ConsumerWidget {
  final bool embedded;

  const SettingsScreen({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final appVersion = ref.watch(appVersionLabelProvider).valueOrNull;
    final currentUser = ref.watch(authProvider.select((state) => state.user));
    final googleLinkState = GoogleIdentityService.available && currentUser?.role == 'Student'
        ? ref.watch(googleLinkedProvider)
        : null;
    final stages = ref.watch(stagesProvider).valueOrNull ?? [];
    final stage = stages.where((stage) => stage.id == currentUser?.currentStageId);
    final lang = context.locale.languageCode;
    final selectedStage = stage.isNotEmpty
        ? stage.first.getName(lang)
        : null;

    final primary=Theme.of(context).colorScheme.primary;
    final student=currentUser?.role=='Student';
    final premium=currentUser?.subscriptionType.toLowerCase()=='premium';
    final customization=student?ref.watch(studentCustomizationProvider).valueOrNull:null;
    String tr(String a,String e,String n)=>pickLocaleText(lang,a,e,n);
    Widget group(String title,List<Widget> rows)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      MobileSectionTitle(title:title),const SizedBox(height:8),
      MobilePanel(padding:EdgeInsets.zero,child:Column(children:[
        for(var i=0;i<rows.length;i++)...[if(i>0)const Divider(height:1,indent:16,endIndent:16),rows[i]],
      ])),
    ]);
    final content=SafeArea(top:false,bottom:!embedded,child:ListView(
      padding:AppSpacing.studentPage,children:[
        if(student)StudentGridHeader(title:'settings'.tr(),color:const Color(0xFF334155),accent:const Color(0xFFCBD5E1),icon:Icons.settings_outlined) else if(embedded)Text('settings'.tr(),style:Theme.of(context).textTheme.headlineSmall),
        if(currentUser!=null)...[
          const SizedBox(height:16),
          MobilePanel(borderColor:premium?AppColors.rewardGoldInk.withValues(alpha:.5):null,child:Row(children:[
            StudentAvatar(avatarKey:customization?.avatarKey,size:52),
            const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Row(mainAxisSize: MainAxisSize.min,children:[Flexible(child:Text(customization?.displayName??currentUser.fullName,style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800))),if(premium)...[
              const SizedBox(width: 6),
              const PremiumCrown(),
            ]]),
              Text(currentUser.email,style:Theme.of(context).textTheme.bodySmall,overflow:TextOverflow.ellipsis,maxLines:2),
              Text([if(selectedStage!=null)selectedStage,premium?'Premium':'Free'].join(' · '),style:TextStyle(color:premium?(Theme.of(context).brightness==Brightness.dark?AppColors.rewardGold:AppColors.rewardGoldInk):primary,fontWeight:FontWeight.w700)),
            ])),
          ])),
        ],
        const SizedBox(height:16),
        if(student)...[
          group(tr('الحساب والتعلّم','Account & learning','Account en leren'),[
            MobileActionRow(icon:Icons.face_retouching_natural,color:primary,title:tr('تخصيص الشخصية','Customize profile','Profiel aanpassen'),subtitle:tr('تغيير الأفاتار والاسم المعروض','Change avatar and display name','Avatar en weergavenaam wijzigen'),onTap:()=>showStudentCustomization(context)),
            LearningStageSettingsEntry(color:primary,stageName:selectedStage),
            MobileActionRow(icon:Icons.workspace_premium_outlined,color:AppColors.pointsGold(context),title:tr('إدارة الاشتراك','Account benefits','Abonnementsvoordelen'),subtitle:tr('المميزات ورمز التفعيل','Benefits and activation code','Voordelen en activatiecode'),onTap:()=>Navigator.pushNamed(context,AppRoutes.premiumBenefits)),
            MobileActionRow(icon:Icons.auto_stories_outlined,color:primary,title:'error_notebook'.tr(),subtitle:'error_notebook_settings_desc'.tr(),onTap:()=>Navigator.pushNamed(context,AppRoutes.errorNotebook)),
            MobileActionRow(icon:Icons.route_outlined,color:primary,title:tr('رحلتي التعليمية','My Learning Journey','Mijn leerpad'),subtitle:tr('تقدمك في الصف الحالي','Your current grade progress','Je voortgang in dit leerjaar'),onTap:()=>Navigator.pushNamed(context,AppRoutes.premiumReport)),
          ]),
          const SizedBox(height:16),
          group(tr('أمان الحساب','Account security','Accountbeveiliging'),[
            if(GoogleIdentityService.available&&googleLinkState?.valueOrNull!=true)
              ListTile(
                  leading: Icon(
                    googleLinkState?.valueOrNull == true
                        ? Icons.verified_rounded
                        : Icons.account_circle_outlined,
                    color: AppColors.primary,
                  ),
                  title: Text(googleLinkState?.valueOrNull == true
                      ? tr('Google مرتبط بالحساب','Google account connected','Google-account gekoppeld')
                      : 'link_google'.tr()),
                  subtitle: Text(googleLinkState?.hasError == true
                      ? tr('تعذّر التأكد من الربط. اضغط لإعادة المحاولة.','Could not verify. Tap to retry.','Kan koppeling niet verifiëren. Tik om opnieuw te proberen.')
                      : googleLinkState?.isLoading == true
                          ? tr('جاري التحقق من الربط…','Checking connection…','Koppeling controleren…')
                          : googleLinkState?.valueOrNull == true
                              ? tr('ما في حاجة لإعادة ربط الحساب.','No need to connect again.','Opnieuw koppelen is niet nodig.')
                              : 'link_google_desc'.tr()),
                  trailing: googleLinkState?.isLoading == true
                      ? const SizedBox.square(
                          dimension: 18,
                          child: AppInlineLoader(size:18),
                        )
                      : Icon(googleLinkState?.valueOrNull == true
                          ? Icons.check_circle_rounded
                          : googleLinkState?.hasError == true
                              ? Icons.refresh_rounded
                              : Icons.link_rounded),
                  onTap: googleLinkState?.valueOrNull == true ||
                          googleLinkState?.isLoading == true
                      ? null
                      : () async {
                          if (googleLinkState?.hasError == true) {
                            ref.invalidate(googleLinkedProvider);
                            return;
                          }
                          try {
                            await ref.read(authProvider.notifier).linkGoogle();
                            ref.invalidate(googleLinkedProvider);
                            if (!context.mounted) return;
                            showMathWorldNotice(context,'google_linked'.tr(),kind:MathWorldNoticeKind.success);
                          } catch (error) {
                            if (!context.mounted) return;
                            if (error is AppException &&
                                error.type == AppExceptionType.cancelled) return;
                            showMathWorldNotice(context,localizedErrorMessage(error),kind:MathWorldNoticeKind.error);
                          }
                        },
                ),
            MobileActionRow(icon:Icons.lock_outline_rounded,color:primary,title:tr('تغيير كلمة المرور','Change password','Wachtwoord wijzigen'),onTap:()async{
              final changed=await showDialog<bool>(context:context,barrierDismissible:false,builder:(_)=>const AccountPasswordDialog());
              if(changed!=true||!context.mounted)return;
              Navigator.pushNamedAndRemoveUntil(context,AppRoutes.login,(_)=>false);
              showMathWorldNotice(context,tr('تم تغيير كلمة المرور. سجّل الدخول مجدداً.','Password changed. Please sign in again.','Wachtwoord gewijzigd. Log opnieuw in.'),kind:MathWorldNoticeKind.success);
            }),
          ]),
          const SizedBox(height:16),
        ],
        group(tr('المظهر واللغة','Appearance & language','Weergave en taal'),[
          ListTile(leading:Icon(Icons.palette_outlined,color:primary),title:Text('appearance'.tr()),subtitle:Text(switch(settings.themeMode){ThemeMode.system=>'theme_system'.tr(),ThemeMode.light=>'theme_light'.tr(),ThemeMode.dark=>'theme_dark'.tr()}),trailing:LayoutUtils.forwardIcon(context),onTap:()=>showModalBottomSheet<void>(context:context,showDragHandle:true,builder:(sheet)=>SafeArea(child:RadioGroup<ThemeMode>(groupValue:settings.themeMode,onChanged:(value){
            if(value!=null){ref.read(settingsProvider.notifier).setThemeMode(value);Navigator.pop(sheet);}
          },child:const Column(mainAxisSize:MainAxisSize.min,children:[
            _ThemeTile(value:ThemeMode.system,titleKey:'theme_system',icon:Icons.settings_suggest_outlined),
            _ThemeTile(value:ThemeMode.light,titleKey:'theme_light',icon:Icons.light_mode_outlined),
            _ThemeTile(value:ThemeMode.dark,titleKey:'theme_dark',icon:Icons.dark_mode_outlined),
          ]))))),
          SwitchListTile(
            secondary: Icon(Icons.music_note_rounded,color:primary),
            title: Text(tr('أصوات الاحتفال','Celebration sounds','Feestgeluiden')),
            value: settings.celebrationSound,
            onChanged: (value) => ref.read(settingsProvider.notifier).setCelebrationSound(value),
          ),
          SwitchListTile(
            secondary: Icon(Icons.vibration_rounded,color:primary),
            title: Text(tr('اهتزاز الاحتفال','Celebration haptics','Trilling bij feest')),
            value: settings.celebrationHaptics,
            onChanged: (value) => ref.read(settingsProvider.notifier).setCelebrationHaptics(value),
          ),
          ListTile(leading:Icon(Icons.translate_rounded,color:primary),title:Text('language'.tr()),subtitle:Text(settings.languageCode=='nl'?'Nederlands (QA)':settings.languageCode=='ar'?'language_arabic'.tr():'language_english'.tr()),trailing:LayoutUtils.forwardIcon(context),onTap:()=>showModalBottomSheet<void>(context:context,showDragHandle:true,builder:(sheet)=>SafeArea(child:RadioGroup<String>(groupValue:settings.languageCode,onChanged:(value)async{
            if(value==null)return;
            Navigator.pop(sheet);
            await ref.read(settingsProvider.notifier).setLanguage(value);
            if(context.mounted)await context.setLocale(Locale(value));
          },child:Column(mainAxisSize:MainAxisSize.min,children:[
            RadioListTile<String>(value:'ar',title:Text('language_arabic'.tr()),secondary:const Icon(Icons.translate_rounded)),
            RadioListTile<String>(value:'en',title:Text('language_english'.tr()),secondary:const Icon(Icons.language_rounded)),
            if(LocalePolicy.dutchEnabled) const RadioListTile<String>(value:'nl',title:Text('Nederlands (QA)'),secondary:Icon(Icons.language_rounded)),
          ]))))),
          if (lang == 'nl' && DutchCurriculumPreviewScreen.enabled)
            MobileActionRow(icon:Icons.route_outlined,color:primary,title:'Nederlandse leerpaden (QA)',subtitle:'Alleen ter controle',onTap:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>const DutchCurriculumPreviewScreen()))),
        ]),
        const SizedBox(height:16),
        group('about_and_legal'.tr(),[
          MobileActionRow(icon:Icons.shield_outlined,color:primary,title:'privacy'.tr(),onTap:()=>Navigator.pushNamed(context,AppRoutes.privacy)),
          MobileActionRow(icon:Icons.info_outline_rounded,color:primary,title:'about'.tr(),subtitle:appVersion == null ? null : 'app_version_value'.tr(namedArgs:{'version':appVersion})),
        ]),
        const SizedBox(height:12),
        const PlatformContactCard(),
        const SizedBox(height:16),
        OutlinedButton.icon(style:OutlinedButton.styleFrom(foregroundColor:AppColors.error,side:const BorderSide(color:AppColors.error)),icon:const Icon(Icons.logout_rounded),label:Text('logout'.tr()),onPressed:()async{
          await ref.read(authProvider.notifier).logout();
          if(context.mounted)Navigator.pushNamedAndRemoveUntil(context,AppRoutes.login,(_)=>false);
        }),
        const SizedBox(height:16),
      ],
    ));
    return embedded?content:Scaffold(appBar:AppBar(title:student?null:Text('settings'.tr())),body:content);
  }
}

class _ThemeTile extends StatelessWidget {
  final ThemeMode value;
  final String titleKey;
  final IconData icon;

  const _ThemeTile({
    required this.value,
    required this.titleKey,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return RadioListTile<ThemeMode>(
      value: value,
      title: Text(titleKey.tr()),
      secondary: Icon(icon),
    );
  }
}

