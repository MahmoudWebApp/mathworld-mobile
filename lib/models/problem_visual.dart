import 'dart:convert';
import 'dart:typed_data';

class ProblemVisual {
  final int problemId, width, height;
  final String scope, locale, altText;
  final Uint8List png;
  const ProblemVisual._(this.problemId,this.scope,this.locale,this.altText,this.width,this.height,this.png);

  static ProblemVisual? parse(dynamic raw, {required String scope, required String languageCode, int? problemId}) {
    if(raw is! Map) return null;
    final id=raw['ProblemId'], s=raw['Scope'], l=raw['Locale'], a=raw['AltText'],
      w=raw['Width'], h=raw['Height'], b=raw['PngBase64'];
    if(id is! int || id<=0 || (problemId!=null&&id!=problemId) || s!=scope ||
      l!=(languageCode=='en'||languageCode=='nl'?languageCode:'ar') || a is! String || a.trim().isEmpty || a.length>500 ||
      w is! int || h is! int || w<1 || h<1 || w>2048 || h>2048 || b is! String ||
      b.length>170668 || !RegExp(r'^[A-Za-z0-9+/]+={0,2}$').hasMatch(b)) return null;
    try {
      final bytes=base64Decode(b);
      if(bytes.length<33 || bytes.length>128000) return null;
      const magic=[137,80,78,71,13,10,26,10];
      for(var i=0;i<magic.length;i++){if(bytes[i]!=magic[i])return null;}
      if(String.fromCharCodes(bytes.sublist(12,16))!='IHDR')return null;
      final header=ByteData.sublistView(bytes);
      if(header.getUint32(16)!=w || header.getUint32(20)!=h)return null;
      return ProblemVisual._(id,scope,l as String,a,w,h,bytes);
    } catch (_) {return null;}
  }
}
