import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/daily_challenge.dart';
import '../core/errors/app_exception.dart';
import 'auth_provider.dart';
import 'repositories_provider.dart';
import 'stage_category_access_provider.dart';
import 'learning_journey_provider.dart';

/// Recreates the daily-practice request after login or stage switching.
/// The server decides which published, currently unlocked problems are safe.
final dailyChallengeProvider = FutureProvider.autoDispose<DailyChallenge?>((ref) async {
  final account = ref.watch(studentReadScopeProvider);
  final stageId = account.stage;
  if (account.id==null || account.role != 'student' || stageId == null || stageId <= 0) {
    return null;
  }
  // The daily challenge is an upgrade benefit. Fail closed while account
  // entitlement is loading or unavailable; Free still has unlimited practice
  // in the two categories selected for their stage.
  final membership = await ref.watch(studentPremiumProvider.future);
  if (membership != true) return null;
  final journey=await ref.watch(learningJourneyProvider.future);
  if(journey?.learningSessionsEnabled==true)return null;
  // Briefly reuse only a successful, authorized challenge when the learner
  // leaves and returns. Answer/account/plan changes still invalidate it.
  var disposed=false;
  Timer? expiry;
  Timer? rollover;
  ref.onDispose((){disposed=true;expiry?.cancel();rollover?.cancel();});
  final repository=ref.watch(dashboardRepositoryProvider);
  final challenge=await repository.getDailyChallenge(stageId);
  if(!challenge.isValidForStage(stageId)){
    throw const AppException(type:AppExceptionType.invalidResponse,messageKey:'invalid_response');
  }
  if(!disposed){
    final now=DateTime.now().toUtc();
    final untilMidnight=DateTime.utc(now.year,now.month,now.day+1).difference(now);
    rollover = Timer(untilMidnight, ref.invalidateSelf);
    final freshness=untilMidnight< const Duration(seconds:30)?untilMidnight:const Duration(seconds:30);
    final lease=ref.keepAlive();
    expiry=Timer(freshness,lease.close);
  }
  return challenge;
});
