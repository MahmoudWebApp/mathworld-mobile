/// Presentation only; no age inference, personal data or entitlement changes.
enum StudentPresentation { early, discovery, independent, professional, standard }

StudentPresentation studentPresentation(Map<String,dynamic> track) {
  final kind=track['Kind']?.toString().toLowerCase();
  final match=kind=='grade'?RegExp(r'^grade-([1-9]|1[0-2])$').firstMatch(track['Code']?.toString()??''):null;
  if(match!=null){
    final grade=int.parse(match.group(1)!);
    return grade<=3?StudentPresentation.early:grade<=6?StudentPresentation.discovery:StudentPresentation.independent;
  }
  // Existing public catalog identifies stage 4 as university.
  return kind=='course'&&track['StageId']==4?StudentPresentation.professional:StudentPresentation.standard;
}

/// Only use metadata from the already fetched selection matching the report.
StudentPresentation journeyPresentation(Map<String,dynamic>? selection,Object? stageId,Object? trackId) {
  final track=selection?['Track'];
  if(stageId is! int||stageId<=0||trackId is! int||trackId<=0||
     selection?['StageId']!=stageId||selection?['TrackId']!=trackId||
     track is! Map||track['Id']!=trackId||track['StageId']!=stageId){
    return StudentPresentation.standard;
  }
  return studentPresentation(Map<String,dynamic>.from(track));
}

/// Navigation metadata is presentation-only and must match the loaded problem.
StudentPresentation problemPresentation({required Map<String,dynamic>? selection,
  required int stageId,required int? practiceScopeId,required int? trackId}) {
  if(trackId==null||trackId!=practiceScopeId)return StudentPresentation.standard;
  return journeyPresentation(selection,stageId,trackId);
}
