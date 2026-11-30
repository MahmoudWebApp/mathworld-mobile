import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_envelope.dart';
import 'auth_provider.dart';
import 'repositories_provider.dart';

class StudentCustomization {
  final String? displayName;
  final String? avatarKey;
  const StudentCustomization({this.displayName,this.avatarKey});
  factory StudentCustomization.fromJson(Map<String,dynamic> json)=>StudentCustomization(
    displayName:json['DisplayName'] as String?,avatarKey:json['AvatarKey'] as String?);
}

final studentCustomizationProvider=FutureProvider.autoDispose<StudentCustomization>((ref) async {
  final account=ref.watch(authProvider.select((state)=>(id:state.user?.id,role:state.user?.role)));
  if(account.id==null||account.role!='Student')return const StudentCustomization();
  final response=await ref.watch(apiClientProvider).get('/users/customization');
  return StudentCustomization.fromJson(ApiEnvelope.map(response.data));
});
