import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/problem_search.dart';
import 'auth_provider.dart';
import 'repositories_provider.dart';
import 'settings_provider.dart';

final favoritesProvider=FutureProvider.autoDispose.family<ProblemSearchResult,int>((ref,page) async {
  final languageCode=ref.watch(settingsProvider.select((s)=>s.languageCode));
  final account=ref.watch(authProvider.select((s)=>(id:s.user?.id,stage:s.user?.currentStageId,plan:s.user?.subscriptionType,role:s.user?.role.toLowerCase())));
  if(account.id==null||account.role!='student'||account.stage==null||account.stage!<=0) {
    return ProblemSearchResult(problems:const [],total:0,page:page,totalPages:0);
  }
  final repo=ref.watch(problemsRepositoryProvider);
  final lease=ref.keepAlive();
  Timer? expiry;
  var disposed=false;
  var successful=false;
  ref.onCancel(() {if(!successful)lease.close();});
  ref.onDispose(() {disposed=true;expiry?.cancel();});
  try{
    final result=await repo.getUserProblemPage(favorites:true,languageCode:languageCode,page:page);
    if(!disposed){
      successful=true;
      expiry=Timer(const Duration(seconds:30),lease.close);
    }
    return result;
  }catch(_){if(!disposed)lease.close();rethrow;}
});

final solvedProvider=FutureProvider.autoDispose.family<ProblemSearchResult,int>((ref,page) async {
  final languageCode=ref.watch(settingsProvider.select((s)=>s.languageCode));
  final account=ref.watch(authProvider.select((s)=>(id:s.user?.id,stage:s.user?.currentStageId,plan:s.user?.subscriptionType,role:s.user?.role.toLowerCase())));
  if(account.id==null||account.role!='student'||account.stage==null||account.stage!<=0) {
    return ProblemSearchResult(problems:const [],total:0,page:page,totalPages:0);
  }
  final repo=ref.watch(problemsRepositoryProvider);
  final lease=ref.keepAlive();
  Timer? expiry;
  var disposed=false;
  var successful=false;
  ref.onCancel(() {if(!successful)lease.close();});
  ref.onDispose(() {disposed=true;expiry?.cancel();});
  try{
    final result=await repo.getUserProblemPage(favorites:false,languageCode:languageCode,page:page);
    if(!disposed){
      successful=true;
      expiry=Timer(const Duration(seconds:30),lease.close);
    }
    return result;
  }catch(_){if(!disposed)lease.close();rethrow;}
});
