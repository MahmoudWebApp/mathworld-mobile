import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/constants.dart';
import '../utils/locale_text.dart';

/// Reject inconsistent or untrusted policies; a failed check must not strand users.
class MobileReleaseDecision {
  final String action;
  final int revision;
  final String version;
  final Uri? store;
  final String ar;
  final String en;
  const MobileReleaseDecision(this.action,this.revision,this.version,this.store,this.ar,this.en);
  static MobileReleaseDecision? parse(dynamic value,String platform,int build,String packageName){
    if(value is! Map || value['Revision'] is! int || (value['Revision'] as int)<0)return null;
    final action=value['Action'];
    final revision=value['Revision'] as int;
    if(action=='maintenance'){
      if(value['MaintenanceAr'] is! String || value['MaintenanceEn'] is! String)return null;
      final ar=value['MaintenanceAr'] as String,en=value['MaintenanceEn'] as String;
      return ar.trim().isEmpty||en.trim().isEmpty?null:MobileReleaseDecision('maintenance',revision,'',null,ar,en);
    }
    if(action!='required'&&action!='optional')return null;
    final latest=value['LatestBuild'],minimum=value['MinimumBuild'];
    if(latest is! int||minimum is! int||minimum<0||latest<minimum||build>=latest||
      (action=='required')!=(build<minimum))return null;
    if(value['StoreUrl'] is! String||value['LatestVersion'] is! String||
      value['NotesAr'] is! String||value['NotesEn'] is! String)return null;
    final uri=Uri.tryParse(value['StoreUrl'] as String);
    if(uri==null||uri.scheme!='https'||uri.userInfo.isNotEmpty||uri.port!=443||uri.hasFragment)return null;
    final allowed=platform=='android'
      ?uri.host=='play.google.com'&&uri.path=='/store/apps/details'&&uri.queryParameters.length==1&&uri.queryParameters['id']==packageName
      :platform=='ios'&&uri.host=='apps.apple.com'&&uri.query.isEmpty&&RegExp(r'^/([a-z]{2}/)?app/([A-Za-z0-9_-]+/)?id[0-9]+/?$').hasMatch(uri.path);
    if(!allowed)return null;
    return MobileReleaseDecision(action as String,revision,value['LatestVersion'] as String,uri,value['NotesAr'] as String,value['NotesEn'] as String);
  }
}

/// One anonymous check on startup and foreground return (at most once a minute).
/// No account data, no blocking network wait, no persisted forced-update cache.
class MobileReleaseGate extends StatefulWidget {
  final Widget child;
  const MobileReleaseGate({super.key,required this.child});
  @override
  State<MobileReleaseGate> createState()=>_MobileReleaseGateState();
}
class _MobileReleaseGateState extends State<MobileReleaseGate> with WidgetsBindingObserver {
  MobileReleaseDecision? _decision;
  DateTime? _lastCheck;
  int? _dismissedRevision;
  bool _checking=false,_launching=false,_linkFailed=false;
  bool _foreground=true;
  Timer? _timer;
  final Dio _dio=Dio(BaseOptions(connectTimeout:const Duration(seconds:5),receiveTimeout:const Duration(seconds:5),followRedirects:false));
  @override
  void initState(){
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {if(mounted) unawaited(_check());});
    _timer=Timer.periodic(const Duration(minutes:5),(_){if(_foreground)unawaited(_check());});
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state){
    _foreground=state==AppLifecycleState.resumed;
    if(_foreground)unawaited(_check(force:_decision?.action=='required'||_decision?.action=='maintenance'));
  }
  Future<void> _check({bool force=false})async{
    if(!mounted||kIsWeb||_checking)return;
    final platform=switch(defaultTargetPlatform){TargetPlatform.android=>'android',TargetPlatform.iOS=>'ios',_=>null};
    if(platform==null)return;
    final now=DateTime.now();
    if(!force&&_lastCheck!=null&&now.difference(_lastCheck!)<const Duration(minutes:1))return;
    _lastCheck=now;
    setState(()=>_checking=true);
    MobileReleaseDecision? next;
    try{
      final info=await PackageInfo.fromPlatform();
      final build=int.tryParse(info.buildNumber);
      if(build!=null&&build>0){
        final base=ApiConstants.baseUrl.replaceFirst(RegExp(r'/+$'),'');
        final response=await _dio.get<dynamic>('$base/mobile/release/$platform',queryParameters:{'build':build}).timeout(const Duration(seconds:8));
        next=MobileReleaseDecision.parse(response.data,platform,build,info.packageName);
      }
    }catch(_){/* Offline / older server: do not lock the app. */}
    if(!mounted)return;
    setState((){_decision=next;_checking=false;_linkFailed=false;});
  }
  Future<void> _openStore()async{
    final uri=_decision?.store;
    if(uri==null||_launching)return;
    setState(()=>_launching=true);
    var success=false;
    try{success=await launchUrl(uri,mode:LaunchMode.externalApplication);}catch(_){}
    if(mounted)setState((){_launching=false;_linkFailed=!success;});
  }
  @override
  void dispose(){
    WidgetsBinding.instance.removeObserver(this);_timer?.cancel();_dio.close(force:true);super.dispose();
  }
  @override
  Widget build(BuildContext context){
    final p=_decision;
    if(p==null||(p.action=='optional'&&p.revision==_dismissedRevision))return widget.child;
    final lang=Localizations.localeOf(context).languageCode;
    final ar=lang=='ar';
    final maintenance=p.action=='maintenance',required=p.action=='required';
    final blocked=maintenance||required;
    final content=SafeArea(child:Padding(padding:const EdgeInsets.all(20),child:Center(child:ConstrainedBox(
      constraints:BoxConstraints(maxWidth:440,maxHeight:MediaQuery.sizeOf(context).height*(blocked?0.85:0.6)),child:Card(child:SingleChildScrollView(child:Padding(padding:const EdgeInsets.all(20),child:Column(
      mainAxisSize:MainAxisSize.min,children:[
        Icon(maintenance?Icons.build_circle_outlined:Icons.system_update,size:40,color:Theme.of(context).colorScheme.primary),
        const SizedBox(height:12),
        Text(maintenance?pickLocaleText(lang,'التطبيق تحت الصيانة','App maintenance','Onderhoud'):required?pickLocaleText(lang,'التحديث مطلوب','Update required','Update vereist'):pickLocaleText(lang,'تحديث جديد متوفر','Update available','Update beschikbaar'),style:Theme.of(context).textTheme.titleLarge,textAlign:TextAlign.center),
        if(!maintenance)Text(p.version,textDirection:TextDirection.ltr),
        const SizedBox(height:10),Text(ar?p.ar:p.en,textAlign:TextAlign.center),
        if(_linkFailed)Text(pickLocaleText(lang,'تعذر فتح المتجر. حاول مجدداً.','Unable to open the store. Please retry.','Kan de winkel niet openen. Probeer opnieuw.')),
        const SizedBox(height:16),
        if(!maintenance)FilledButton.icon(onPressed:_launching?null:_openStore,icon:const Icon(Icons.download),label:Text(pickLocaleText(lang,'حدّث الآن','Update now','Nu bijwerken'))),
        if(blocked)TextButton(onPressed:_checking?null:()=>unawaited(_check(force:true)),child:Text(pickLocaleText(lang,'إعادة التحقق','Check again','Opnieuw controleren')))
        else TextButton(onPressed:()=>setState(()=>_dismissedRevision=p.revision),child:Text(pickLocaleText(lang,'لاحقاً','Later','Later'))),
      ]))))))));
    return Stack(fit:StackFit.expand,children:[
      ExcludeFocus(excluding:blocked,child:ExcludeSemantics(excluding:blocked,child:IgnorePointer(ignoring:blocked,child:widget.child))),
      if(blocked)Positioned.fill(child:Material(color:Theme.of(context).scaffoldBackgroundColor,child:content))
      else Positioned(left:0,right:0,bottom:0,child:Material(type:MaterialType.transparency,child:content)),
    ]);
  }
}
