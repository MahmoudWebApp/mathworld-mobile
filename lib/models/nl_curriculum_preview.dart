class DutchCurriculumPreview {
  DutchCurriculumPreview(this.distinctProblems, this.tracks);
  final int distinctProblems;
  final List<DutchTrackPreview> tracks;
  static DutchCurriculumPreview parse(Object? raw) {
    final root = _map(raw);
    if (root['Version'] != 'nl-curriculum-v060' || root['PreviewOnly'] != true) {
      throw const FormatException('Invalid preview version');
    }
    final tracks = _list(root['Items'], 6).map(DutchTrackPreview.parse).toList(growable: false);
    final distinct = _count(root['DistinctProblemsCount']);
    if (tracks.map((t) => t.code).toSet().length != tracks.length ||
        distinct > tracks.fold<int>(0, (n,t) => n+t.problems) ||
        tracks.any((t) => t.problems > distinct)) {
      throw const FormatException('Invalid track totals');
    }
    return DutchCurriculumPreview(distinct, tracks);
  }
}
class DutchTrackPreview {
  DutchTrackPreview(this.code, this.name, this.problems, this.skills, this.extension, this.categories);
  final String code, name;
  final int problems, skills, extension;
  final List<DutchCategoryPreview> categories;
  static DutchTrackPreview parse(Object? raw) {
    final t = _map(raw), code = _label(_map(raw)['Code']);
    final problems = _count(t['ProblemsCount']), skills = _count(t['SkillsCount']), extension = _count(t['ExtensionProblemsCount']);
    final categories = _list(t['Categories'], 200).map(DutchCategoryPreview.parse).toList(growable: false);
    if (!const {'MSNL-PO-BAND-A','MSNL-PO-BAND-B','MSNL-VO-UB','MSNL-HAVO-UPPER','MSNL-VWO-UPPER','MSNL-WO'}.contains(code) ||
        _count(t['StageId']) < 1 || _count(t['StageId']) > 4 ||
        skills > problems || extension > problems ||
        categories.map((c) => c.id).toSet().length != categories.length ||
        categories.fold<int>(0, (n,c) => n+c.problems) != problems) {
      throw const FormatException('Invalid track');
    }
    return DutchTrackPreview(code, _label(t['NameNl']), problems, skills, extension, categories);
  }
}
class DutchCategoryPreview {
  DutchCategoryPreview(this.id, this.name, this.problems);
  final int id, problems;
  final String name;
  static DutchCategoryPreview parse(Object? raw) {
    final c = _map(raw), id = _count(_map(raw)['Id']), problems = _count(_map(raw)['ProblemsCount']);
    if (id == 0 || _count(c['SkillsCount']) > problems) throw const FormatException('Invalid category');
    return DutchCategoryPreview(id, _label(c['NameNl']), problems);
  }
}
Map<dynamic,dynamic> _map(Object? x) {
  if (x is! Map) throw const FormatException('Invalid object');
  return x;
}
List<dynamic> _list(Object? x, int max) {
  if (x is! List || x.length > max) throw const FormatException('Invalid list');
  return x;
}
int _count(Object? x) {
  if (x is! int || x < 0 || x > 100000) throw const FormatException('Invalid count');
  return x;
}
String _label(Object? x) {
  if (x is! String || x.trim().isEmpty || x.length > 300) throw const FormatException('Invalid label');
  return x;
}
