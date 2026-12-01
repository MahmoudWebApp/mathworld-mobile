import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/premium_progress_report.dart';
import '../repositories/premium_reports_repository.dart';
import 'repositories_provider.dart';
import '../core/network/api_envelope.dart';
import 'auth_provider.dart';
import 'learning_tracks_provider.dart';

final premiumReportsRepositoryProvider = Provider<PremiumReportsRepository>(
  (ref) => PremiumReportsRepository(ref.watch(apiClientProvider)),
);

final premiumProgressReportProvider =
    FutureProvider.autoDispose.family<PremiumProgressReport, int>((ref, stageId) =>
      ref.watch(premiumReportsRepositoryProvider).getReport(stageId: stageId));

/// Canonical current-grade report; invalidated by learning/account mutations.
final currentGradeReportProvider=FutureProvider.autoDispose<Map<String,dynamic>>((ref) async {
  final actor=ref.watch(authProvider.select((s)=>(id:s.user?.id,stage:s.user?.currentStageId,plan:s.user?.subscriptionType,role:s.user?.role.toLowerCase())));
  if(actor.id==null||actor.role!='student')throw StateError('No authenticated account');
  final client=ref.watch(apiClientProvider);
  final lease=ref.keepAlive();
  Timer? expiry;
  var disposed=false;
  var successful=false;
  ref.onCancel(() {if(!successful)lease.close();});
  ref.onDispose(() {disposed=true;expiry?.cancel();});
  try {
    final results=await Future.wait<Map<String,dynamic>>([
      ref.watch(trackSelectionProvider.future),
      client.get('/users/current-grade-report',queryParameters:{'allowSharedPractice':true})
        .then((response)=>ApiEnvelope.map(response.data)),
    ],eagerError:true);
    final selected=results[0],report=results[1];
    final id=trackNumber(selected['TrackId']);
    if(id<=0)throw StateError('No active learning track');
    if(trackNumber(report['TrackId'])!=id||report['MetricsScope']!='CurrentTrack'||
        trackNumber(report['StageId'])!=trackNumber(selected['StageId'])||trackNumber(report['StageId'])!=actor.stage)throw const FormatException('Report scope changed');
    final progressScope=report['ProgressScope'],historyScope=report['HistoryScope'];
    final isolated=progressScope=='CurrentPracticeCycle'&&historyScope=='RecordedTrackAttempts';
    final shared=progressScope=='SharedStagePracticeCycle'&&historyScope=='SharedPracticeAndRecordedTrackAttempts';
    if(!isolated&&!shared)throw const FormatException('Unknown report metric scope');
    if(!disposed){
      successful=true;
      expiry=Timer(const Duration(seconds:30),lease.close);
    }
    return report;
  }catch(_){if(!disposed)lease.close();rethrow;}
});
