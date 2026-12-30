import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../config/math_avatar_artwork.dart';
import '../providers/auth_provider.dart';
import '../providers/leaderboard_provider.dart';
import '../providers/repositories_provider.dart';
import '../providers/student_customization_provider.dart';
import '../utils/locale_text.dart';

class StudentAvatar extends StatelessWidget {
  final String? avatarKey;
  final double size;
  const StudentAvatar({super.key,this.avatarKey,this.size=48});
  @override
  Widget build(BuildContext context) {
    final resolvedKey=resolveMathAvatarKey(avatarKey);
    final svg=mathAvatarArtwork[resolvedKey]!;
    return SizedBox.square(key:ValueKey('math-avatar-$resolvedKey'),dimension:size,child:ClipOval(child:SvgPicture.string(svg,fit:BoxFit.contain,excludeFromSemantics:true)));
  }
}

Future<void> showStudentCustomization(BuildContext context) async {
  await showModalBottomSheet<void>(context:context,isScrollControlled:true,showDragHandle:true,
    builder:(_)=>const _CustomizationSheet());
}

class _CustomizationSheet extends ConsumerWidget {
  const _CustomizationSheet();
  @override
  Widget build(BuildContext context,WidgetRef ref) {
    final lang=Localizations.localeOf(context).languageCode;
    final user=ref.watch(authProvider).user;
    final state=ref.watch(studentCustomizationProvider);
    return SafeArea(child:state.when(
      loading:()=>const SizedBox(height:180,child:Center(child:CircularProgressIndicator())),
      error:(_,__)=>Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text(pickLocaleText(lang,'تعذّر تحميل الشخصية','Could not load your character','Kan je profielfiguur niet laden')),
        TextButton(onPressed:()=>ref.invalidate(studentCustomizationProvider),child:Text(pickLocaleText(lang,'إعادة المحاولة','Retry','Opnieuw proberen'))),
      ])),
      data:(data)=>user==null||user.role!='Student'?const SizedBox.shrink():_CustomizationEditor(key:ValueKey(user.id),accountId:user.id,fullName:user.fullName,initial:data),
    ));
  }
}

class _CustomizationEditor extends ConsumerStatefulWidget {
  final int accountId;
  final String fullName;
  final StudentCustomization initial;
  const _CustomizationEditor({super.key,required this.accountId,required this.fullName,required this.initial});
  @override
  ConsumerState<_CustomizationEditor> createState()=>_CustomizationEditorState();
}

class _CustomizationEditorState extends ConsumerState<_CustomizationEditor> {
  late final TextEditingController _name=TextEditingController(text:widget.initial.displayName??'');
  late String _avatar=resolveMathAvatarKey(widget.initial.avatarKey);
  bool _busy=false;
  String? _error;
  static const labelsAr={'circle':'الدائرة','cube':'المكعب','diamond':'المعين','divide':'القسمة','hexagon':'السداسي','infinity':'اللانهاية','pi':'باي','plus':'الجمع','root':'الجذر','sigma':'سيغما','square':'المربع','triangle':'المثلث'};
  static const labelsNl={'circle':'Cirkel','cube':'Kubus','diamond':'Ruit','divide':'Deling','hexagon':'Zeshoek','infinity':'Oneindig','pi':'Pi','plus':'Plus','root':'Wortel','sigma':'Sigma','square':'Vierkant','triangle':'Driehoek'};
  @override
  void dispose(){_name.dispose();super.dispose();}
  Future<void> _save(String lang) async {
    if(_busy||ref.read(authProvider).user?.id!=widget.accountId)return;
    final name=_name.text.trim();
    if(name.isNotEmpty&&name.length<2){setState(()=>_error=pickLocaleText(lang,'الاسم قصير جداً','Name is too short','Naam is te kort'));return;}
    setState((){_busy=true;_error=null;});
    try{
      await ref.read(apiClientProvider).put('/users/customization',data:{'DisplayName':name.isEmpty?null:name,'AvatarKey':_avatar});
      if(!mounted||ref.read(authProvider).user?.id!=widget.accountId)return;
      ref.invalidate(studentCustomizationProvider);
      ref.invalidate(leaderboardProvider);
      Navigator.pop(context);
    }catch(_){if(mounted)setState(()=>_error=pickLocaleText(lang,'تعذّر حفظ التعديلات. تحقق من الاسم وحاول مجدداً.','Could not save. Check the name and retry.','Kan niet opslaan. Controleer de naam en probeer opnieuw.'));}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  @override
  Widget build(BuildContext context){
    final lang=Localizations.localeOf(context).languageCode;
    final primary=Theme.of(context).colorScheme.primary;
    return Padding(padding:EdgeInsets.only(bottom:MediaQuery.viewInsetsOf(context).bottom),child:SingleChildScrollView(
      padding:const EdgeInsets.fromLTRB(20,0,20,20),
      child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
        Text(pickLocaleText(lang,'خصّص شخصيتك','Customize your character','Pas je profiel aan'),style:Theme.of(context).textTheme.titleLarge,textAlign:TextAlign.center),
        const SizedBox(height:12),Center(child:StudentAvatar(avatarKey:_avatar,size:82)),const SizedBox(height:12),
        TextField(controller:_name,maxLength:60,enabled:!_busy,decoration:InputDecoration(labelText:pickLocaleText(lang,'الاسم المعروض','Display name','Weergavenaam'),hintText:widget.fullName,border:const OutlineInputBorder())),
        Text(pickLocaleText(lang,'الاسم المعروض والأفاتار يظهران في المتفوقين. اسمك الرسمي للشهادات يبقى كما هو.','Your display name and avatar appear in the leaderboard. Your official certificate name stays unchanged.','Je weergavenaam en avatar verschijnen in het klassement. Je officiële naam voor certificaten blijft ongewijzigd.'),style:Theme.of(context).textTheme.bodySmall),
        const SizedBox(height:12),
        LayoutBuilder(builder:(context,constraints)=>Wrap(alignment:WrapAlignment.center,spacing:8,runSpacing:8,children:[
          for(final key in mathAvatarArtwork.keys) SizedBox(width:(constraints.maxWidth-24)/4,child:Semantics(selected:_avatar==key,button:true,child:InkWell(
            borderRadius:BorderRadius.circular(12),onTap:_busy?null:()=>setState(()=>_avatar=key),
            child:Container(padding:const EdgeInsets.all(5),decoration:BoxDecoration(borderRadius:BorderRadius.circular(12),border:Border.all(color:_avatar==key?primary:Theme.of(context).dividerColor,width:_avatar==key?2:1)),
              child:Column(children:[StudentAvatar(avatarKey:key,size:44),Text(lang=='ar'?labelsAr[key]!:lang=='nl'?(labelsNl[key]??key):key,maxLines:1,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.labelSmall)]))))),
        ])),
        const SizedBox(height:12),
        if(_error!=null)Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
        FilledButton(onPressed:_busy?null:()=>_save(lang),child:Text(_busy?pickLocaleText(lang,'جارٍ الحفظ…','Saving…','Opslaan…'):pickLocaleText(lang,'حفظ التعديلات','Save changes','Wijzigingen opslaan'))),
        TextButton(onPressed:_busy?null:()=>setState((){_name.clear();_avatar=defaultMathAvatarKey;}),child:Text(pickLocaleText(lang,'استعادة الافتراضي','Restore default','Standaard herstellen'))),
      ]),
    ));
  }
}
