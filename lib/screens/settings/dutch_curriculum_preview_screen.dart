import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../config/constants.dart';
import '../../config/locale_policy.dart';
import '../../models/nl_curriculum_preview.dart';

class DutchCurriculumPreviewScreen extends StatefulWidget {
  const DutchCurriculumPreviewScreen({super.key});
  static bool get enabled => kDebugMode &&
    const bool.fromEnvironment('MATHWORLD_NL_CURRICULUM_PREVIEW') &&
    LocalePolicy.allowsDutch(
      qaBuild: const bool.fromEnvironment('MATHWORLD_QA_BUILD'),
      dutchFlag: const bool.fromEnvironment('MATHWORLD_DUTCH_QA_ENABLED'),
      apiUrl: ApiConstants.baseUrl,
    );
  @override
  State<DutchCurriculumPreviewScreen> createState() => _DutchCurriculumPreviewScreenState();
}
class _DutchCurriculumPreviewScreenState extends State<DutchCurriculumPreviewScreen> {
  late final Future<DutchCurriculumPreview> _result;
  @override
  void initState() {
    super.initState();
    _result = _load();
  }
  Future<DutchCurriculumPreview> _load() async {
    if (!DutchCurriculumPreviewScreen.enabled) throw StateError('Preview disabled');
    final base = Uri.parse(ApiConstants.baseUrl.trim());
    final uri = base.replace(path: '/api/nl-curriculum/preview');
    final dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      followRedirects: false,
      headers: {'X-Language':'nl','Accept-Language':'nl','Accept':'application/json'},
    ));
    try {
      final response = await dio.getUri<Object?>(uri);
      return DutchCurriculumPreview.parse(response.data);
    } finally { dio.close(force: true); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Nederlandse leerpaden (QA)')),
    body: Directionality(textDirection: TextDirection.ltr,child:FutureBuilder<DutchCurriculumPreview>(
      future: _result,
      builder: (context,snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const Center(child:CircularProgressIndicator());
        final result=snapshot.data;
        if (snapshot.hasError || result==null) return const Center(child:Text('De testcatalogus is niet beschikbaar.'));
        return ListView(padding:const EdgeInsets.all(16),children:[
          Text('${result.distinctProblems} unieke opgaven. Alleen ter controle; geen oefeningen of voortgang.'),
          for (final t in result.tracks) Card(child:ExpansionTile(
            title:Text(t.name),
            subtitle:Text('${t.problems} opgaven · ${t.skills} vaardigheden${t.extension>0?' · ${t.extension} verdieping':''}'),
            children:[for(final c in t.categories) ListTile(title:Text(c.name),trailing:Text('${c.problems}'))],
          )),
        ]);
      },
    )),
  );
}
