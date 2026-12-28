part of 'main.dart';

class ExperiencePhotos extends StatefulWidget {
  const ExperiencePhotos({super.key,required this.restaurant,required this.report,required this.block});
  final Restaurant restaurant;
  final Future<void> Function(String) report,block;
  @override State<ExperiencePhotos> createState()=>_ExperiencePhotosState();
}
class _ExperiencePhotosState extends State<ExperiencePhotos> {
  bool _busy=false,_loading=true,_failed=false;
  List<Map<String,dynamic>> _rows=[];
  @override void initState(){super.initState();_load();}
  Future<void> _load()async{
    try{final approved=await ExperiencePhotoService.listApproved(widget.restaurant.id);final mine=await ExperiencePhotoService.listMine(widget.restaurant.id);if(!mounted)return;
      setState((){_rows={for(final row in [...approved,...mine])row['id']:row}.values.toList();_loading=false;_failed=false;});
    }catch(_){if(mounted)setState((){_loading=false;_failed=true;});}
  }
  void _message(String value){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(value)));}
  Future<void> _submit()async{
    if(FirebaseService.verifiedUser==null){_message('سجّل الدخول حتى تضيف صورة تجربة.');return;}
    if(!await confirmContentRules(context)||!mounted)return;
    setState(()=>_busy=true);
    try{
      final file=await ImagePicker().pickImage(source:ImageSource.gallery,maxWidth:1200,imageQuality:80,requestFullMetadata:false);
      if(file==null)return;
      final original=await file.readAsBytes();
      if(original.length>15*1024*1024){_message('حجم الصورة كبير. اختار صورة أصغر.');return;}
      // Decode pixels and re-encode so device metadata (including GPS) is removed.
      final codec=await ui.instantiateImageCodec(original,targetWidth:1000,allowUpscaling:false);
      Uint8List? bytes;
      try{final frame=await codec.getNextFrame();try{final data=await frame.image.toByteData(format:ui.ImageByteFormat.png);bytes=data?.buffer.asUint8List();}finally{frame.image.dispose();}}finally{codec.dispose();}
      if(bytes==null||ExperiencePhotoService.imageContentType(bytes)==null){_message('اختار صورة أصغر من 3 ميغابايت بعد المعالجة.');return;}
      final ok=await ExperiencePhotoService.submit(widget.restaurant.id,bytes);
      _message(ok?'تم نشر صورة تجربتك؛ تستطيع الإدارة مراجعتها وحذف المحتوى المخالف.':'تعذر رفع الصورة، حاول مرة ثانية.');
      if(ok)await _load();
    }catch(_){_message('تعذر فتح أو رفع الصورة.');}finally{if(mounted)setState(()=>_busy=false);}
  }
  @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text('صور تجارب الزوار',style:Theme.of(context).textTheme.titleLarge),const Text('شارك صورة حقيقية من زيارتك. لا تصوّر أشخاصاً بدون موافقتهم. الصور تننشر مباشرة وتخضع لمراجعة الإدارة بعد النشر.'),
    OutlinedButton.icon(onPressed:_busy?null:_submit,icon:const Icon(Icons.add_a_photo_outlined),label:Text(_busy?'جاري الرفع…':'أضف صورة تجربتك')),
    if(_loading)const LinearProgressIndicator(),if(_failed)TextButton(onPressed:_load,child:const Text('تعذر جلب الصور، إعادة المحاولة')),
    if(!_loading&&!_failed&&_rows.isEmpty)const Text('بعد ماكو صور تجارب منشورة.'),
    for(final row in _rows.where((r)=>!contentBlocks.blocks(r['uid'] as String?)&&(r['status']=='approved'||r['uid']==FirebaseService.currentUser?.uid))) Card(child:Column(children:[
      _ReviewPhotoImage(key:ValueKey(row['id']),id:row['id'] as String),
      ListTile(title:Text(row['status']=='approved'?'صورة زائر':'جاري تجهيز النشر'),trailing:PopupMenuButton<String>(onSelected:(action)async{
        if(action=='report')await widget.report('بلاغ عن صورة تجربة ${row['id']}، المطعم ${widget.restaurant.id}');
        if(action=='block'){await widget.block(row['uid'] as String);if(mounted)setState((){});}
        if(action=='remove'){final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('حذف الصورة؟'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('إلغاء')),TextButton(onPressed:()=>Navigator.pop(c,true),child:const Text('حذف'))]));if(yes==true){final ok=await ExperiencePhotoService.remove(row['id'] as String);_message(ok?'تم حذف الصورة':'تعذر الحذف');if(ok)await _load();}}
      },itemBuilder:(_)=>[if(row['uid']==FirebaseService.currentUser?.uid)const PopupMenuItem(value:'remove',child:Text('حذف صورتي'))else ...[const PopupMenuItem(value:'report',child:Text('إبلاغ عن الصورة')),const PopupMenuItem(value:'block',child:Text('حظر الناشر'))]])),
    ])),
  ]);
}
class _ReviewPhotoImage extends StatefulWidget {
  const _ReviewPhotoImage({super.key,required this.id});final String id;
  @override State<_ReviewPhotoImage> createState()=>_ReviewPhotoImageState();
}
class _ReviewPhotoImageState extends State<_ReviewPhotoImage>{
  late final _bytes=ExperiencePhotoService.download(widget.id);
  @override Widget build(BuildContext context)=>FutureBuilder<Uint8List?>(future:_bytes,builder:(c,s)=>s.connectionState==ConnectionState.waiting?const LinearProgressIndicator():s.data==null?const Padding(padding:EdgeInsets.all(14),child:Text('الصورة غير متاحة')):Image.memory(s.data!,height:180,width:double.infinity,fit:BoxFit.cover,errorBuilder:(_,__,___)=>const Text('تعذر عرض الصورة')));
}

