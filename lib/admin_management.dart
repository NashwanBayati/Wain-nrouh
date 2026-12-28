part of 'main.dart';

final _adminMetrics=<String,(String,IconData)>{
  'users':('الحسابات المسجلة',Icons.people_alt_outlined),'owners':('أصحاب المطاعم',Icons.storefront_outlined),'visitors':('حسابات الزوار',Icons.person_outline),'newUsers':('ملفات حساب جديدة / ٧ أيام',Icons.person_add_alt_1),'published':('مطاعم منشورة',Icons.restaurant),'pending':('مطاعم تنتظر المراجعة',Icons.pending_actions),'newRestaurants':('طلبات مطاعم / ٧ أيام',Icons.trending_up),'photos':('صور التجارب المنشورة',Icons.photo_library_outlined),'messages':('رسائل غير مقروءة',Icons.mail_outline),'reports':('بلاغات غير مقروءة',Icons.flag_outlined),'ads':('طلبات الإعلانات',Icons.campaign_outlined),'events':('أمسيات منشورة',Icons.nightlife_outlined),'banned':('حسابات محظورة',Icons.block),'removed':('مطاعم محذوفة من العرض',Icons.visibility_off_outlined),
};
class AdminOverview extends StatefulWidget {
  const AdminOverview({super.key,required this.onRefreshInbox});
  final Future<void> Function() onRefreshInbox;
  @override State<AdminOverview> createState()=>_AdminOverviewState();
}
class _AdminOverviewState extends State<AdminOverview>{
  late Future<Map<String,int>> _future=AdminManagementService.dashboard();
  void reload(){if(mounted)setState(()=>_future=AdminManagementService.dashboard());}
  @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Expanded(child:Text('نظرة عامة',style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.bold))),IconButton(tooltip:'تحديث الإحصاءات والرسائل',onPressed:(){reload();widget.onRefreshInbox();},icon:const Icon(Icons.refresh))]),
    Text('إحصاءات قاعدة البيانات الحالية • النشاط خلال آخر ٧ أيام',style:TextStyle(color:kMuted)),
    const SizedBox(height:12),FutureBuilder<Map<String,int>>(future:_future,builder:(c,s){
      if(s.connectionState==ConnectionState.waiting)return const LinearProgressIndicator();
      if(s.hasError)return TextButton(onPressed:reload,child:const Text('تعذر جلب الإحصاءات، إعادة المحاولة'));
      final data=s.data??{};
      return LayoutBuilder(builder:(c,constraints){final cols=constraints.maxWidth>=780?4:constraints.maxWidth>=520?3:2;final width=(constraints.maxWidth-(cols-1)*8)/cols;
        return Wrap(spacing:8,runSpacing:8,children:[for(final e in _adminMetrics.entries)SizedBox(width:width,child:Card(margin:EdgeInsets.zero,child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(e.value.$2,color:kDarkGold,size:22),const SizedBox(height:6),Text((data[e.key]??-1)<0?'—':'${data[e.key]}',style:TextStyle(color:kInk,fontSize:26,fontWeight:FontWeight.bold)),Text(e.value.$1,style:TextStyle(color:kMuted,fontSize:12))]))))]);});
    }),
  ]);
}
class AdminManagementLinks extends StatelessWidget {
  const AdminManagementLinks({super.key,this.onChanged});final VoidCallback? onChanged;
  @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text('الإدارة',style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.bold)),
    for(final item in [('المستخدمون والحظر','users',Icons.manage_accounts_outlined),('المطاعم والمنشورات','restaurants',Icons.storefront_outlined),('الأمسيات','evenings',Icons.nightlife_outlined),('صور تجارب الزوار','experiencePhotos',Icons.photo_library_outlined),('طلبات الإعلانات','adRequests',Icons.campaign_outlined)])
      Card(child:ListTile(leading:Icon(item.$3,color:kDarkGold),title:Text(item.$1),trailing:const Icon(Icons.chevron_left),onTap:()async{await Navigator.push(context,MaterialPageRoute(builder:(_)=>AdminRecordsPage(path:item.$2,title:item.$1)));onChanged?.call();})),
  ]);
}
class AccountBanStatus extends StatefulWidget {
  const AccountBanStatus({super.key});
  @override State<AccountBanStatus> createState()=>_AccountBanStatusState();
}
class _AccountBanStatusState extends State<AccountBanStatus>{
  late Future<bool> _status=FirebaseService.isBanned();
  @override Widget build(BuildContext context)=>FutureBuilder<bool>(future:_status,builder:(c,s)=>s.connectionState==ConnectionState.waiting?const LinearProgressIndicator():s.hasError?TextButton(onPressed:()=>setState(()=>_status=FirebaseService.isBanned()),child:const Text('تعذر التحقق من حالة حسابك؛ حاول مجدداً')):s.data==true?Card(color:Theme.of(context).colorScheme.errorContainer,child:const ListTile(leading:Icon(Icons.block),title:Text('حسابك محظور من المشاركة'),subtitle:Text('تقدر تتصفح وتراسل الإدارة بخصوص الحظر، لكن النشر والتعليقات والتقييمات متوقفة.'))):Card(child:ListTile(leading:Icon(Icons.verified_outlined,color:kDarkGold),title:const Text('حسابك مفعّل'),subtitle:const Text('المفضلة والعروض مرتبطة بحسابك.'))));
}

class AdminRecordsPage extends StatefulWidget {
  const AdminRecordsPage({super.key,required this.path,required this.title});
  final String path,title;
  @override State<AdminRecordsPage> createState()=>_AdminRecordsPageState();
}
class _AdminRecordsPageState extends State<AdminRecordsPage>{
  final _search=TextEditingController();final _authorizedUid=FirebaseService.currentUser?.uid;
  List<Map<String,dynamic>> _rows=[];Set<String> _banned={};
  bool _loading=true,_failed=false,_busy=false,_hasNext=false,_searching=false;
  String? _cursor;final List<String?> _previous=[];
  StreamSubscription<User?>? _auth;
  @override void initState(){super.initState();_auth=FirebaseService.authChanges.listen((u){if(mounted&&u?.uid!=_authorizedUid){setState((){_rows=[];_failed=true;});Navigator.maybePop(context);}});_load();}
  @override void dispose(){_auth?.cancel();_search.dispose();super.dispose();}
  bool get _users=>widget.path=='users';
  bool get _comments=>widget.path.endsWith('/comments');
  Future<void> _load()async{
    setState((){_loading=true;_failed=false;_searching=false;});
    try{final rows=await AdminManagementService.page(widget.path,after:_cursor);final bans=_users?await AdminManagementService.bannedIds(rows.map((r)=>r['id'] as String)):<String>{};
      if(!mounted||FirebaseService.currentUser?.uid!=_authorizedUid)return;setState((){_rows=rows;_banned=bans;_hasNext=rows.length==30;});
    }catch(_){if(mounted)setState((){_failed=true;_rows=[];});}finally{if(mounted)setState(()=>_loading=false);}
  }
  Future<void> _find()async{
    if(_search.text.trim().isEmpty){_cursor=null;_previous.clear();await _load();return;}
    setState((){_loading=true;_failed=false;_searching=true;});
    try{final row=await AdminManagementService.findUser(_search.text);final rows=row==null?<Map<String,dynamic>>[]:[row];final bans=await AdminManagementService.bannedIds(rows.map((r)=>r['id'] as String));if(mounted&&FirebaseService.currentUser?.uid==_authorizedUid)setState((){_rows=rows;_banned=bans;});}catch(_){if(mounted)setState((){_failed=true;_rows=[];});}finally{if(mounted)setState(()=>_loading=false);}
  }
  Future<bool> _confirm(String title,String detail)async=>await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(title),content:Text(detail),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('تأكيد'))]))??false;
  Future<void> _apply(Future<void> Function() action)async{
    if(_busy||!mounted)return;setState(()=>_busy=true);
    try{await action();if(!mounted)return;ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم حفظ التغيير في قاعدة البيانات.')));if(_searching)await _find();else await _load();}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر تنفيذ العملية؛ لم يتم تأكيد الحفظ.')));}finally{if(mounted)setState(()=>_busy=false);}
  }
  Future<void> _ban(Map<String,dynamic> row)async{
    final uid=row['id'] as String,banned=_banned.contains(uid);
    if(!await _confirm(banned?'فك حظر الحساب؟':'حظر الحساب؟',banned?'سيستعيد المستخدم إمكانية المشاركة.':'سيُمنع من النشر والرفع والتعليق والتقييم على جميع الأجهزة. يبقى بإمكانه مراسلة الإدارة وطلب حذف حسابه.')||!mounted)return;
    await _apply(()=>AdminManagementService.ban(uid,'قرار الإدارة',!banned));
  }
  Future<void> _status(Map<String,dynamic> row,String status)async{
    final name='${row['name']??row['title']??row['restaurantName']??row['id']}';
    if(!await _confirm(status=='removed'?'حذف المنشور من العرض؟':status=='published'?'نشر المنشور؟':'تغيير حالة الطلب؟',status=='removed'?'سيختفي $name من العرض العام وتبقى نسخة إدارية للاسترجاع.':'سيتم تغيير حالة $name في قاعدة البيانات.')||!mounted)return;
    await _apply(()=>AdminManagementService.status(widget.path,row['id'] as String,status));
  }
  @override Widget build(BuildContext context){
    if(FirebaseService.currentUser?.uid!=_authorizedUid||_authorizedUid==null)return const Scaffold(body:Center(child:Text('صلاحية الإدارة غير مؤكدة')));
    return Scaffold(appBar:AppBar(title:Text(widget.title),actions:[IconButton(onPressed:_busy||_loading?null:_load,icon:const Icon(Icons.refresh))]),body:_ResponsiveList(children:[
      if(_users)...[TextField(controller:_search,decoration:const InputDecoration(labelText:'بحث برقم الهاتف الدولي (+964…) أو معرّف الحساب'),textInputAction:TextInputAction.search,onSubmitted:(_)=>_find()),TextButton(onPressed:_loading?null:_find,child:const Text('بحث دقيق'))],
      if(_loading)const LinearProgressIndicator(),if(_failed)TextButton(onPressed:_load,child:const Text('تعذر جلب البيانات من الخادم، إعادة المحاولة')),
      if(!_loading&&!_failed&&_rows.isEmpty) const Text('لا توجد سجلات في هذا الاختيار.'),
      if(!_loading&&!_failed)for(final row in _rows)_record(row),
      if(!_searching&&!_loading&&!_failed)Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[TextButton(onPressed:_busy||_previous.isEmpty?null:(){_cursor=_previous.removeLast();_load();},child:const Text('السابق')),TextButton(onPressed:_busy||!_hasNext?null:(){_previous.add(_cursor);_cursor=_rows.last['id'] as String;_load();},child:const Text('التالي'))]),
    ]));
  }
  Widget _record(Map<String,dynamic> r){final id=r['id'] as String;final status='${r['status']??'غير محدد'}';
    if(_users){final banned=_banned.contains(id);return Card(child:ListTile(title:Text('${r['displayName']??'بدون اسم'}'),subtitle:Text('${r['accountType']=='owner'?'صاحب مطعم':r['accountType']=='visitor'?'زائر':'حساب قديم'} • ${banned?'محظور':'غير محظور'}\n${r['phone']??'لا رقم'}\n$id'),trailing:TextButton(onPressed:_busy?null:()=>_ban(r),child:Text(banned?'فك الحظر':'حظر'))));}
    if(widget.path=='experiencePhotos'){return Card(child:Column(children:[_ReviewPhotoImage(key:ValueKey(id),id:id),ListTile(title:Text(status=='approved'?'منشورة':'لم يكتمل النشر'),subtitle:Text('المطعم: ${r['restaurantId']}\nالناشر: ${r['uid']}'),trailing:IconButton(tooltip:'حذف الصورة',icon:const Icon(Icons.delete_outline),onPressed:_busy?null:()async{if(await _confirm('حذف الصورة؟','ستزال الصورة من التطبيق والتخزين.'))await _apply(()async{if(!await ExperiencePhotoService.remove(id))throw StateError('Delete failed');});}))]));}
    if(_comments)return Card(child:ListTile(title:Text('${r['text']??''}'),subtitle:Text('الناشر: ${r['uid']}'),trailing:IconButton(tooltip:'حذف التعليق',icon:const Icon(Icons.delete_outline),onPressed:_busy?null:()async{if(await _confirm('حذف التعليق؟','سيزال هذا التعليق فقط.'))await _apply(()=>AdminManagementService.deleteComment(widget.path.split('/')[1],id));})));
    final label='${r['name']??r['title']??r['restaurantName']??id}';
    return Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:17)),Text('الحالة: ${{'published':'منشور','pending':'قيد المراجعة','removed':'محذوف من العرض','approved':'مقبول','rejected':'مرفوض'}[status]??status}'),if(r['area']!=null)Text('${r['area']}'),if(r['details']!=null)Text('${r['details']}'),if(widget.path=='restaurants'&&status=='published')...[
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('مطعم مميز'),value:r['featured']==true,onChanged:_busy?null:(v)=>_apply(()=>AdminManagementService.featured(id,v))),
      Wrap(spacing:6,children:[for(final n in [1,3,6,12])TextButton(onPressed:_busy?null:()=>_apply(()=>AdminManagementService.validity(id,n)),child:Text('تمديد $n شهر'))]),
      TextButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>AdminRecordsPage(path:'restaurants/$id/comments',title:'تعليقات $label'))),icon:const Icon(Icons.comment_outlined),label:const Text('إدارة التعليقات')),
    ],
    Wrap(spacing:8,children:[if(widget.path=='adRequests')...[if(status=='pending')TextButton(onPressed:_busy?null:()=>_status(r,'approved'),child:const Text('قبول الطلب')),if(status=='pending')TextButton(onPressed:_busy?null:()=>_status(r,'rejected'),child:const Text('رفض الطلب'))]else ...[if(status!='published')FilledButton(onPressed:_busy?null:()=>_status(r,'published'),child:Text(status=='removed'?'استرجاع النشر':'نشر')),if(status!='removed')TextButton.icon(onPressed:_busy?null:()=>_status(r,'removed'),icon:const Icon(Icons.delete_outline),label:const Text('حذف من العرض'))]]),
    ])));
  }
}
