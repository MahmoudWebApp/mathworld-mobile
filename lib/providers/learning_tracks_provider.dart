import 'dart:async';
import '../config/constants.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/errors/app_exception.dart';
import '../core/network/api_client.dart';
import '../core/network/api_envelope.dart';
import 'auth_provider.dart';
import 'repositories_provider.dart';

int trackNumber(dynamic value) => value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;
List<Map<String,dynamic>> trackRows(dynamic value) => value is List
    ? value.whereType<Map>().map((row)=>Map<String,dynamic>.from(row)).toList()
    : [];
String trackText(Map<String, dynamic> row, String key, bool ar, {String? languageCode}) {
  final lang = languageCode ?? (ar ? 'ar' : 'en');
  if (lang == 'nl') {
    final nl = (row['${key}Nl'] ?? '').toString().trim();
    if (nl.isNotEmpty) return nl;
    final en = (row['${key}En'] ?? '').toString().trim();
    if (en.isNotEmpty) return en;
    return (row['${key}Ar'] ?? '').toString();
  }
  if (lang == 'ar') {
    final arText = (row['${key}Ar'] ?? '').toString().trim();
    if (arText.isNotEmpty) return arText;
    return (row['${key}En'] ?? '').toString();
  }
  final enText = (row['${key}En'] ?? '').toString().trim();
  if (enText.isNotEmpty) return enText;
  return (row['${key}Ar'] ?? '').toString();
}

class TrackCatalog {
  final bool enabled;
  final List<Map<String,dynamic>> items;
  const TrackCatalog(this.enabled,this.items);
  factory TrackCatalog.fromJson(Map<String,dynamic> json) => TrackCatalog(
    json['Enabled']==true, trackRows(json['Items']).where((x)=>trackNumber(x['Id'])>0&&trackNumber(x['ProblemsCount'])>0).toList(),
  );
}

enum StageSelectionMode { publishedTracks, noPublishedTracks, legacyStage }

StageSelectionMode stageSelectionMode(TrackCatalog catalog) {
  if (!catalog.enabled) return StageSelectionMode.legacyStage;
  return catalog.items.isEmpty
      ? StageSelectionMode.noPublishedTracks
      : StageSelectionMode.publishedTracks;
}

/// The stage/track identity must be confirmed by the existing selection API.
Future<void> savePublishedTrackSelection(ApiClient client, {
  required TrackCatalog catalog,
  required int stageId,
  required int trackId,
}) async {
  final offered = stageId > 0 && trackId > 0 && catalog.enabled &&
      catalog.items.any((row) => trackNumber(row['Id']) == trackId &&
          trackNumber(row['ProblemsCount']) > 0 &&
          (row['StageId'] == null || trackNumber(row['StageId']) == stageId));
  if (!offered) {
    throw const AppException(type: AppExceptionType.invalidResponse, messageKey: 'invalid_response');
  }
  final response = await client.put('/users/learning-track', data: {'TrackId': trackId});
  final result = ApiEnvelope.map(response.data);
  if (trackNumber(result['TrackId']) != trackId ||
      trackNumber(result['StageId']) != stageId) {
    throw const AppException(type: AppExceptionType.invalidResponse, messageKey: 'invalid_response');
  }
}

final publishedTracksProvider=FutureProvider.autoDispose.family<TrackCatalog,int>((ref,stageId) async {
  final client=ref.watch(apiClientProvider);
  // Public catalog only; never retain private progress or entitlement data.
  final lease=ref.keepAlive();
  final timer=Timer(const Duration(minutes:2),lease.close);
  ref.onDispose(timer.cancel);
  try {
    final response=await client.get('/stages/$stageId/tracks',handleUnauthorized:false);
    return TrackCatalog.fromJson(ApiEnvelope.map(response.data));
  } on AppException catch(error) {
    if(error.statusCode==404 || error.type==AppExceptionType.notFound) {
      return const TrackCatalog(false,[]);
    }
    lease.close();
    rethrow;
  }
});

final trackSelectionProvider=FutureProvider.autoDispose<Map<String,dynamic>>((ref) async {
  final account=ref.watch(authProvider.select((s)=>(id:s.user?.id,role:s.user?.role.toLowerCase(),stage:s.user?.currentStageId)));
  if(account.id==null||account.role!='student') return {};
  final response=await ref.watch(apiClientProvider).get('/users/learning-track');
  return ApiEnvelope.map(response.data);
});
final trackDetailsProvider=FutureProvider.autoDispose.family<Map<String,dynamic>,int>((ref,id) async {
  final client=ref.watch(apiClientProvider);
  // Keep only successful anonymous catalog details for a short revisit window.
  final lease=ref.keepAlive();
  final timer=Timer(const Duration(minutes:2),lease.close);
  ref.onDispose(timer.cancel);
  try{
    final response=await client.get('/learning-tracks/$id',handleUnauthorized:false);
    return ApiEnvelope.map(response.data);
  }catch(_){
    lease.close();
    rethrow;
  }
});
final trackProgressProvider=FutureProvider.autoDispose.family<Map<String,dynamic>,int>((ref,id) async {
  final account=ref.watch(authProvider.select((s)=>(id:s.user?.id,role:s.user?.role.toLowerCase(),stage:s.user?.currentStageId)));
  if(account.id==null||account.role!='student')return {};
  final response=await ref.watch(apiClientProvider).get('/users/learning-tracks/$id/progress');
  return ApiEnvelope.map(response.data);
});
typedef TrackPracticeKey=({int trackId,int categoryId,int page,bool hideSolved,String query});
final trackPracticeProvider=FutureProvider.autoDispose.family<Map<String,dynamic>,TrackPracticeKey>((ref,key) async {
  final account=ref.watch(authProvider.select((s)=>(id:s.user?.id,role:s.user?.role.toLowerCase(),stage:s.user?.currentStageId)));
  if(account.id==null||account.role!='student')return {};
  final client=ref.watch(apiClientProvider);
  final lease=ref.keepAlive();
  final timer=Timer(const Duration(seconds:30),lease.close);
  ref.onDispose(timer.cancel);
  try {
    final response=await client.get('/users/learning-tracks/${key.trackId}/categories/${key.categoryId}/problems',queryParameters:{'page':key.page,'pageSize':AppConstants.pageSize,'hideSolved':key.hideSolved,if(key.query.trim().isNotEmpty)'q':key.query.trim()});
    return ApiEnvelope.map(response.data);
  } catch (_) {
    lease.close();
    rethrow;
  }
});

typedef NextTrackProblemKey=({int trackId,int categoryId,int afterProblemId});
typedef NextTrackCandidate=({int id,bool retry});
final nextTrackProblemProvider=FutureProvider.autoDispose.family<NextTrackCandidate?,NextTrackProblemKey>((ref,key) async {
  final account=ref.watch(authProvider.select((s)=>(id:s.user?.id,role:s.user?.role.toLowerCase(),stage:s.user?.currentStageId)));
  if(account.id==null||account.role!='student')return null;
  final response=await ref.watch(apiClientProvider).get(
    '/users/learning-tracks/${key.trackId}/categories/${key.categoryId}/next',
    queryParameters:{'afterProblemId':key.afterProblemId},
  );
  final data=ApiEnvelope.map(response.data);
  if(trackNumber(data['TrackId'])!=key.trackId||trackNumber(data['CategoryId'])!=key.categoryId)throw const FormatException('Continuation scope changed');
  final problem=data['Problem'];
  if(data['HasNext']==false&&problem==null)return null;
  if(data['HasNext']!=true)throw const FormatException('Invalid continuation response');
  if(problem is! Map||trackNumber(problem['CategoryId'])!=key.categoryId)throw const FormatException('Continuation category changed');
  final id=trackNumber(problem['Id']);
  if(id<=0||id==key.afterProblemId)throw const FormatException('Invalid continuation problem');
  return (id:id,retry:problem['RequiresRetry']==true);
});
