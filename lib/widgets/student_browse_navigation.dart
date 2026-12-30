import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../utils/locale_text.dart';
import 'atlas_mobile_navigation.dart';

/// The existing shell owns its tabs. A browsing route can return to that
/// exact shell, never manufacture another home or cross a student's scope.
final studentShellNavigationProvider=Provider<StudentShellNavigation>((ref)=>StudentShellNavigation());

class StudentShellNavigation {
  final _bindings=<StudentShellBinding>[];
  void attach(StudentShellBinding binding)=>_bindings.add(binding);
  void detach(StudentShellBinding binding)=>_bindings.remove(binding);
  StudentShellBinding? matching(NavigatorState navigator,StudentReadScope scope){
    if(scope.id==null||scope.role!='student')return null;
    for(final binding in _bindings.reversed){
      if(binding.route.isActive&&identical(binding.route.navigator,navigator)&&binding.scope==scope)return binding;
    }
    return null;
  }
  bool select(NavigatorState navigator,StudentReadScope scope,int index){
    if(index<0||index>=5)return false;
    final binding=matching(navigator,scope);
    if(binding==null)return false;
    navigator.popUntil((route)=>identical(route,binding.route));
    if(!binding.route.isCurrent)return false;
    binding.onSelected(index);
    return true;
  }
}

class StudentShellBinding {
  StudentShellBinding({required this.route,required StudentReadScope scope,required this.onSelected}):_scope=scope;
  final ModalRoute<dynamic> route;
  StudentReadScope _scope;
  StudentReadScope get scope=>_scope;
  // Follow this learner's stage or plan changes, never another learner.
  bool updateScope(StudentReadScope next){
    if(_scope.id==null||next.id!=_scope.id||next.role!='student'||_scope.role!='student')return false;
    _scope=next;
    return true;
  }
  final ValueChanged<int> onSelected;
}

List<NavigationDestination> studentNavigationDestinations(BuildContext context)=>[
  NavigationDestination(icon:const Icon(Icons.home_outlined),selectedIcon:const Icon(Icons.home_rounded),label:'home'.tr()),
  NavigationDestination(icon:const Icon(Icons.route_outlined),selectedIcon:const Icon(Icons.route),label:pickLocaleText(Localizations.localeOf(context).languageCode,'رحلتي','My Journey','Mijn leerpad')),
  NavigationDestination(icon:const Icon(Icons.auto_stories_outlined),selectedIcon:const Icon(Icons.auto_stories_rounded),label:'active_stage_categories'.tr()),
  NavigationDestination(icon:const Icon(Icons.favorite_border_rounded),selectedIcon:const Icon(Icons.favorite_rounded),label:'favorites'.tr()),
  NavigationDestination(icon:const Icon(Icons.settings_outlined),selectedIcon:const Icon(Icons.settings_rounded),label:'settings'.tr()),
];

/// Used only on ordinary browsing screens, not setup or focused solving.
class StudentBrowseNavigation extends ConsumerWidget {
  const StudentBrowseNavigation({super.key,required this.parentIndex});
  final int parentIndex;
  @override Widget build(BuildContext context,WidgetRef ref){
    final scope=ref.watch(studentReadScopeProvider);
    final controller=ref.read(studentShellNavigationProvider);
    final navigator=Navigator.of(context);
    if(controller.matching(navigator,scope)==null)return const SizedBox.shrink();
    return AtlasMobileNavigation(selectedIndex:parentIndex,destinations:studentNavigationDestinations(context),onSelected:(index){
      if(!context.mounted||ModalRoute.of(context)?.isCurrent!=true||ref.read(studentReadScopeProvider)!=scope)return;
      controller.select(navigator,scope,index);
    });
  }
}
