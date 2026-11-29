import 'dart:typed_data';
import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

/// One consistent action bar for exam and learning certificates.
class CertificatePdfPreview extends StatefulWidget {
  final Uint8List bytes;
  final String fileName,title;
  final bool arabic;
  final bool Function() canUse;
  const CertificatePdfPreview({super.key,required this.bytes,required this.fileName,required this.title,required this.arabic,required this.canUse});
  @override State<CertificatePdfPreview> createState()=>_CertificatePdfPreviewState();
}
class _CertificatePdfPreviewState extends State<CertificatePdfPreview>{
  bool _busy=false;
  String? _error;
  Future<void> _action(bool print)async{
    if(_busy||!widget.canUse())return;
    setState((){_busy=true;_error=null;});
    try{
      if(print){
        await Printing.layoutPdf(name:widget.fileName,onLayout:(_)=>widget.bytes);
      }else{
        final box=context.findRenderObject();
        final origin=box is RenderBox&&box.hasSize?box.localToGlobal(Offset.zero)&box.size:null;
        await SharePlus.instance.share(ShareParams(files:[XFile.fromData(widget.bytes,name:widget.fileName,mimeType:'application/pdf')],fileNameOverrides:[widget.fileName],sharePositionOrigin:origin));
      }
    }catch(_){
      if(mounted)setState(()=>_error=widget.arabic?'تعذّر إكمال العملية. حاول مجدداً.':'Could not complete the action. Please retry.');
    }finally{if(mounted)setState(()=>_busy=false);}
  }
  @override Widget build(BuildContext context){
    final ar=widget.arabic,theme=Theme.of(context);
    return Scaffold(
      appBar:AppBar(title:Text(widget.title)),
      body:PdfPreview(build:(_)=>widget.bytes,pdfFileName:widget.fileName,canChangePageFormat:false,canChangeOrientation:false,canDebug:false,allowPrinting:false,allowSharing:false,useActions:false),
      bottomNavigationBar:SafeArea(top:false,child:Container(
        decoration:BoxDecoration(color:theme.colorScheme.surface,border:Border(top:BorderSide(color:theme.colorScheme.outlineVariant))),
        padding:const EdgeInsets.fromLTRB(16,12,16,12),
        child:Column(mainAxisSize:MainAxisSize.min,children:[
          if(_busy)const LinearProgressIndicator(),
          if(_error!=null)Padding(padding:const EdgeInsets.only(bottom:8),child:Text(_error!,style:TextStyle(color:theme.colorScheme.error))),
          Row(children:[
            Expanded(child:FilledButton.icon(onPressed:_busy?null:()=>_action(true),icon:const Icon(Icons.print_outlined,size:20),label:Text(ar?'طباعة':'Print'),style:FilledButton.styleFrom(backgroundColor:const Color(0xFF475569),foregroundColor:Colors.white,minimumSize:const Size(0,44),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))))),
            const SizedBox(width:10),
            Expanded(flex:2,child:FilledButton.icon(onPressed:_busy?null:()=>_action(false),icon:const Icon(Icons.ios_share_rounded,size:20),label:Text(ar?'حفظ أو مشاركة':'Save or share'),style:FilledButton.styleFrom(backgroundColor:const Color(0xFFB91C1C),foregroundColor:Colors.white,minimumSize:const Size(0,44),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))))),
          ]),
        ]),
      )),
    );
  }
}
