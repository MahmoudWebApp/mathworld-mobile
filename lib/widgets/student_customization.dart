import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../config/math_avatar_artwork.dart';
import '../providers/auth_provider.dart';
import '../providers/leaderboard_provider.dart';
import '../providers/repositories_provider.dart';
import '../providers/student_customization_provider.dart';

class StudentAvatar extends StatelessWidget {
  final String? avatarKey;
  final double size;
  const StudentAvatar({super.key,this.avatarKey,this.size=48});
  @override
  Widget build(BuildContext context) {
    final svg=mathAvatarArtwork[avatarKey];
    return SizedBox.square(dimension:size,child:ClipOval(child:svg==null
      ? ColoredBox(color:Theme.of(context).colorScheme.primary.withValues(alpha:.12),child:Icon(Icons.person_outline,color:Theme.of(context).colorScheme.primary,size:size*.5))
      : SvgPicture.string(svg,fit:BoxFit.contain,excludeFromSemantics:true)));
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
    final ar=Localizations.localeOf(context).languageCode=='ar';
    final user=ref.watch(authProvider).user;
    final state=ref.watch(studentCustomizationProvider);
    return SafeArea(child:state.when(
      loading:()=>const SizedBox(height:180,child:Center(child:CircularProgressIndicator())),
      error:(_,__)=>Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text(ar?'تعذّر تحميل الشخصية':'Could not load your character'),
        TextButton(onPressed:()=>ref.invalidate(studentCustomizationProvider),child:Text(ar?'إعادة المحاولة':'Retry')),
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
  late String? _avatar=widget.initial.avatarKey;
  bool _busy=false;
  String? _error;
  static const labels={'circle':'الدائرة','cube':'المكعب','diamond':'المعين','divide':'القسمة','hexagon':'السداسي','infinity':'اللانهاية','pi':'باي','plus':'الجمع','root':'الجذر','sigma':'سيغما','square':'المربع','triangle':'المثلث'};
  @override
  void dispose(){_name.dispose();super.dispose();}
  Future<void> _save(bool ar) async {
    if(_busy||ref.read(authProvider).user?.id!=widget.accountId)return;
    final name=_name.text.trim();
    if(name.isNotEmpty&&name.length<2){setState(()=>_error=ar?'الاسم قصير جداً':'Name is too short');return;}
    setState((){_busy=true;_error=null;});
    try{
      await ref.read(apiClientProvider).put('/users/customization',data:{'DisplayName':name.isEmpty?null:name,'AvatarKey':_avatar});
      if(!mounted||ref.read(authProvider).user?.id!=widget.accountId)return;
      ref.invalidate(studentCustomizationProvider);
      ref.invalidate(leaderboardProvider);
      Navigator.pop(context);
    }catch(_){if(mounted)setState(()=>_error=ar?'تعذّر حفظ التعديلات. تحقق من الاسم وحاول مجدداً.':'Could not save. Check the name and retry.');}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  @override
  Widget build(BuildContext context){
    final ar=Localizations.localeOf(context).languageCode=='ar';
    final primary=Theme.of(context).colorScheme.primary;
    return Padding(padding:EdgeInsets.only(bottom:MediaQuery.viewInsetsOf(context).bottom),child:SingleChildScrollView(
      padding:const EdgeInsets.fromLTRB(20,0,20,20),
      child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
        Text(ar?'خصّص شخصيتك':'Customize your character',style:Theme.of(context).textTheme.titleLarge,textAlign:TextAlign.center),
        const SizedBox(height:12),Center(child:StudentAvatar(avatarKey:_avatar,size:82)),const SizedBox(height:12),
        TextField(controller:_name,maxLength:60,enabled:!_busy,decoration:InputDecoration(labelText:ar?'الاسم المعروض':'Display name',hintText:widget.fullName,border:const OutlineInputBorder())),
        Text(ar?'الاسم المعروض والأفاتار يظهران في المتفوقين. اسمك الرسمي للشهادات يبقى كما هو.':'Your display name and avatar appear in the leaderboard. Your official certificate name stays unchanged.',style:Theme.of(context).textTheme.bodySmall),
        const SizedBox(height:12),
        LayoutBuilder(builder:(context,constraints)=>Wrap(alignment:WrapAlignment.center,spacing:8,runSpacing:8,children:[
          for(final key in mathAvatarArtwork.keys) SizedBox(width:(constraints.maxWidth-24)/4,child:Semantics(selected:_avatar==key,button:true,child:InkWell(
            borderRadius:BorderRadius.circular(12),onTap:_busy?null:()=>setState(()=>_avatar=key),
            child:Container(padding:const EdgeInsets.all(5),decoration:BoxDecoration(borderRadius:BorderRadius.circular(12),border:Border.all(color:_avatar==key?primary:Theme.of(context).dividerColor,width:_avatar==key?2:1)),
              child:Column(children:[StudentAvatar(avatarKey:key,size:44),Text(ar?labels[key]!:key,maxLines:1,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.labelSmall)]))))),
        ])),
        const SizedBox(height:12),
        if(_error!=null)Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
        FilledButton(onPressed:_busy?null:()=>_save(ar),child:Text(_busy?(ar?'جارٍ الحفظ…':'Saving…'):(ar?'حفظ التعديلات':'Save changes'))),
        TextButton(onPressed:_busy?null:()=>setState((){_name.clear();_avatar=null;}),child:Text(ar?'استعادة الافتراضي':'Restore default')),
      ]),
    ));
  }
}
