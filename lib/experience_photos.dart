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
      _message(ok?'وصلت الصورة للمراجعة؛ لن تظهر للزوار قبل الموافقة.':'تعذر رفع الصورة، حاول مرة ثانية.');
      if(ok)await _load();
    }catch(_){_message('تعذر فتح أو رفع الصورة.');}finally{if(mounted)setState(()=>_busy=false);}
  }
  @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text('صور تجارب الزوار',style:Theme.of(context).textTheme.titleLarge),const Text('شارك صورة حقيقية من زيارتك. لا تصوّر أشخاصاً بدون موافقتهم. الصور تخضع للمراجعة.'),
    OutlinedButton.icon(onPressed:_busy?null:_submit,icon:const Icon(Icons.add_a_photo_outlined),label:Text(_busy?'جاري الرفع…':'أضف صورة تجربتك')),
    if(_loading)const LinearProgressIndicator(),if(_failed)TextButton(onPressed:_load,child:const Text('تعذر جلب الصور، إعادة المحاولة')),
    if(!_loading&&!_failed&&_rows.isEmpty)const Text('بعد ماكو صور تجارب منشورة.'),
    for(final row in _rows.where((r)=>!contentBlocks.blocks(r['uid'] as String?)&&(r['status']=='approved'||r['uid']==FirebaseService.currentUser?.uid))) Card(child:Column(children:[
      _ReviewPhotoImage(key:ValueKey(row['id']),id:row['id'] as String),
      ListTile(title:Text(row['status']=='approved'?'صورة زائر':'قيد مراجعة الإدارة'),trailing:PopupMenuButton<String>(onSelected:(action)async{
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

class AdminExperiencePhotosPage extends StatefulWidget {
  const AdminExperiencePhotosPage({super.key});
  @override State<AdminExperiencePhotosPage> createState()=>_AdminExperiencePhotosPageState();
}
Future<Uint8List?> _reviewablePhoto(String id) async {
  final bytes=await ExperiencePhotoService.download(id);if(bytes==null)return null;
  try {final codec=await ui.instantiateImageCodec(bytes);try{final frame=await codec.getNextFrame();frame.image.dispose();}finally{codec.dispose();}return bytes;}catch(_){return null;}
}
class _AdminExperiencePhotosPageState extends State<AdminExperiencePhotosPage>{
  late Future<List<Map<String,dynamic>>> _pending=ExperiencePhotoService.pending();
  bool _busy=false;
  void _refresh()=>setState(()=>_pending=ExperiencePhotoService.pending());
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('مراجعة صور التجارب'),actions:[IconButton(onPressed:_busy?null:_refresh,icon:const Icon(Icons.refresh))]),body:FutureBuilder<List<Map<String,dynamic>>>(future:_pending,builder:(context,snap){
    if(snap.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
    if(snap.hasError)return Center(child:TextButton(onPressed:_refresh,child:const Text('تعذر جلب الصور أو التحقق من الصلاحيات. حاول مرة ثانية.')));
    final rows=snap.data??[];
    return _ResponsiveList(children:[if(rows.isEmpty)const Text('ماكو صور بانتظار المراجعة.'),for(final row in rows)Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[
      Text('المطعم: ${row['restaurantId']}'),
      FutureBuilder<Uint8List?>(future:_reviewablePhoto(row['id'] as String),builder:(c,image){
        final bytes=image.data;
        return Column(children:[if(bytes!=null)Image.memory(bytes,height:220,fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Text('تعذر عرض الصورة'))else const Text('الصورة غير متاحة'),
          Row(children:[Expanded(child:FilledButton(onPressed:_busy||bytes==null?null:()=>_change(row['id'] as String,true),child:const Text('موافقة بعد المشاهدة'))),TextButton(onPressed:_busy?null:()=>_change(row['id'] as String,false),child:const Text('رفض وحذف'))])]);
      }),
    ])))]);
  }));
  Future<void> _change(String id,bool approve)async{
    final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(approve?'نشر صورة الزائر للجميع؟':'رفض الصورة وحذفها؟'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('تأكيد'))]));
    if(yes!=true||!mounted)return;setState(()=>_busy=true);
    final ok=await FirebaseService.isVerifiedAdmin()&&(approve?await ExperiencePhotoService.approve(id):await ExperiencePhotoService.remove(id));
    if(!mounted)return;setState(()=>_busy=false);ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(ok?'تم تحديث الصورة':'تعذر التحديث')));_refresh();
  }
}
