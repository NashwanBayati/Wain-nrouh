part of 'main.dart';

const outingMoods = <String, (IconData, List<String>)>{
  'عشاء رومانسي': (Icons.favorite_border, ['رومانسي', 'رومانسية']),
  'طلعة عائلية': (Icons.family_restroom, ['عائلي', 'عائلية']),
  'قعدة أصدقاء': (Icons.groups_outlined, ['اصدقاء', 'مجموعات']),
  'مطعم هادئ': (Icons.spa_outlined, ['هادئ', 'هادئة', 'هدوء']),
  'مكان شبابي': (Icons.nightlife_outlined, ['شبابي', 'شبابية']),
  'مكان فاخر': (Icons.diamond_outlined, ['فاخر', 'فخم', 'راقي']),
  'قهوة وحلويات': (Icons.coffee_outlined, ['قهوة', 'حلويات', 'كافيه', 'كوفي']),
  'إطلالة جميلة': (Icons.landscape_outlined, ['اطلالة', 'منظر', 'تراس']),
};

bool matchesOutingMood(Restaurant r, String? mood) {
  if (mood == null) return true;
  if (mood == 'طلعة عائلية' && r.familyFriendly) return true;
  if (mood == 'قعدة أصدقاء' && r.groupsFriendly) return true;
  final tags = [r.description, r.cuisine, ...r.tags];
  return outingMoods[mood]?.$2.any((term) => matchesDishSearch(term, tags)) ?? false;
}

/// Rough direct-distance band, not traffic-aware road navigation.
/// Never applied to demo venues or venues without coordinates.
int? roughOutingMinutes(double? km) => km == null || !km.isFinite || km < 0
    ? null : (km * 60 / 20).ceil().clamp(1, 100000).toInt();

List<Restaurant> chooseOutingCandidates(Iterable<Restaurant> venues, {
  String? city, String? mood, String? cuisine, int? budget, int? minutes,
  bool openOnly = true, DateTime? now, Set<String> favorites = const {},
  Map<String, double> ratings = const {},
}) {
  final instant = now ?? DateTime.now();
  final result = venues.where((r) {
    if (r.isDemo || (r.validUntil?.isBefore(instant) ?? false)) return false;
    if (!matchesDiscoveryCity(city, r.city ?? r.area) || !matchesOutingMood(r, mood)) return false;
    if (cuisine != null && !matchesDishSearch(cuisine, _restaurantSearchFields(r))) return false;
    if (budget != null && (r.averagePriceIqd == null || r.averagePriceIqd! > budget)) return false;
    if (minutes != null && (roughOutingMinutes(distanceKm(r)) ?? 100001) > minutes) return false;
    final open = dailyOpeningStatus(r.hours, instant);
    // Unknown hours are not assumed open; let the user intentionally include them.
    return !openOnly || open == true;
  }).toList();
  result.sort((a,b) {
    final rating = (ratings[b.id] ?? 0).compareTo(ratings[a.id] ?? 0);
    final preferred = (favorites.contains(b.id) ? 1 : 0).compareTo(favorites.contains(a.id) ? 1 : 0);
    final distance = (distanceKm(a) ?? double.infinity).compareTo(distanceKm(b) ?? double.infinity);
    return preferred != 0 ? preferred : distance != 0 ? distance : rating != 0 ? rating : a.name.compareTo(b.name);
  });
  return result;
}

class OutingPlannerPage extends StatefulWidget {
  const OutingPlannerPage({super.key, this.city, this.initialMood, this.autoSurprise=false, required this.favorites, required this.onToggle});
  final String? city;
  final String? initialMood;
  final bool autoSurprise;
  final Set<String> favorites;
  final ValueChanged<String> onToggle;
  @override State<OutingPlannerPage> createState() => _OutingPlannerPageState();
}
class _OutingPlannerPageState extends State<OutingPlannerPage> {
  String? _city, _mood, _cuisine;
  int? _budget, _minutes;
  bool _open = true, _locating = false, _choosing = false;
  Restaurant? _choice;
  final Map<String,double> _ratings = {};
  @override void initState() {super.initState(); _city=widget.city; _mood=widget.initialMood; if(widget.autoSurprise) WidgetsBinding.instance.addPostFrameCallback((_) { if(mounted && _results.isNotEmpty) futureChoice(); });}
  List<Restaurant> get _results => chooseOutingCandidates(visibleRestaurants, city:_city,mood:_mood,cuisine:_cuisine,budget:_budget,minutes:_minutes,openOnly:_open,favorites:widget.favorites,ratings:_ratings);
  void _changed(VoidCallback update) => setState(() {update(); _choice=null;});
  Future<void> futureChoice() async {
    setState(() => _choosing=true);
    final candidates=_results.take(12).toList();
    final values=await Future.wait(candidates.map((r)=>FirebaseServiceMore.averageRating(r.id).timeout(const Duration(seconds:4),onTimeout:()=>0)));
    if(!mounted)return;
    setState(() {
      for(var i=0;i<candidates.length;i++) {_ratings[candidates[i].id]=values[i];}
      final shortlist=_results.where((r)=>r.id!=_choice?.id).take(4).toList();
      _choice=shortlist.isEmpty?(_results.isEmpty?null:_results.first):shortlist[Random().nextInt(shortlist.length)];
      _choosing=false;
    });
  }
  @override Widget build(BuildContext context) {
    final results=_results;
    return Scaffold(appBar:AppBar(title:const Text('وين نروح الليلة؟')),body:_ResponsiveList(children:[
      Text('شنو جوّك الليلة؟',style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.bold)),
      Text('اختار الجو، والميزانية، والمكان الأنسب إلك.',style:TextStyle(color:kMuted)),
      const SizedBox(height:12),
      Wrap(spacing:8,runSpacing:8,children:[for(final e in outingMoods.entries) FilterChip(avatar:Icon(e.value.$1,size:18),label:Text(e.key),selected:_mood==e.key,onSelected:_choosing?null:(v)=>_changed(()=>_mood=v?e.key:null))]),
      const SizedBox(height:16),CitySelector(city:_city,onChanged:(v)=>_changed(()=>_city=v)),
      const SizedBox(height:10),
      OutlinedButton.icon(onPressed:_locating||_choosing?null:()async{setState(()=>_locating=true);final ok=await requestUserLocation();if(!mounted)return;_changed((){_locating=false;});if(!ok)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('الموقع غير متاح؛ اختار المدينة يدوياً.')));},icon:const Icon(Icons.my_location),label:Text(_locating?'جاري تحديد موقعك…':userLat!=null?'تحديث موقعي':'حدد موقعي')),
      const SizedBox(height:8),
      Text('قريب منك الآن',style:Theme.of(context).textTheme.titleLarge),
      Text('وقت تقريبي حسب المسافة المباشرة بسرعة 20 كم/ساعة؛ مو وقت الطريق أو الازدحام.',style:TextStyle(color:kMuted,fontSize:12)),
      Wrap(spacing:8,children:[for(final v in [5,10,15,20])ChoiceChip(label:Text('$v دقائق'),selected:_minutes==v,onSelected:userLat==null||_choosing?null:(yes)=>_changed(()=>_minutes=yes?v:null))]),
      const SizedBox(height:12),
      DropdownButtonFormField<int>(initialValue:_budget,decoration:const InputDecoration(labelText:'ميزانية الشخص (د.ع)'),items:[const DropdownMenuItem(value:null,child:Text('أي ميزانية')),for(final n in [10000,20000,35000,50000,100000]) DropdownMenuItem(value:n,child:Text('حتى $n د.ع'))],onChanged:_choosing?null:(v)=>_changed(()=>_budget=v)),
      const SizedBox(height:12),
      DropdownButtonFormField<String>(initialValue:_cuisine,decoration:const InputDecoration(labelText:'نوع الأكل'),items:[const DropdownMenuItem(value:null,child:Text('أي نوع')),for(final c in foodCategories) DropdownMenuItem(value:c.$1,child:Text(c.$1))],onChanged:_choosing?null:(v)=>_changed(()=>_cuisine=v)),
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('مفتوح الآن حسب الدوام المنشور'),subtitle:const Text('أوقفه لعرض الأماكن ذات الدوام غير المؤكد أيضاً'),value:_open,onChanged:_choosing?null:(v)=>_changed(()=>_open=v)),
      FilledButton.icon(onPressed:results.isEmpty||_choosing?null:futureChoice,icon:const Icon(Icons.auto_awesome),label:Text(_choosing?'جاري الاختيار…':'فاجئني! اختار لي'),style:FilledButton.styleFrom(padding:const EdgeInsets.all(16))),
      const SizedBox(height:16),
      if(_choice!=null && results.any((r)=>r.id==_choice!.id)) ...[Text('اختيارنا إلك ✨',style:Theme.of(context).textTheme.titleLarge),_card(_choice!)],
      Text('النتائج (${results.length})',style:Theme.of(context).textTheme.titleLarge),
      if(results.isEmpty) const Padding(padding:EdgeInsets.symmetric(vertical:24),child:Text('ماكو أماكن فعلية تطابق اختيارك حالياً. جرّب تخفّف الشروط أو تغيّر المدينة.')),
      for(final r in results.where((r)=>r.id!=_choice?.id).take(40)) _card(r),
    ]));
  }
  Widget _card(Restaurant r)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[if(roughOutingMinutes(distanceKm(r)) case final int minutes) Text('حوالي $minutes دقيقة (مسافة مباشرة)',style:TextStyle(color:kMuted)),RestaurantCard(key:ValueKey('outing-${r.id}'),restaurant:r,isFavorite:widget.favorites.contains(r.id),onToggleFavorite:()=>widget.onToggle(r.id))]);
}

const outingLists = ['أماكن أريد زيارتها','أماكن جربتها','أفضل أماكن العائلة','أماكن المناسبات','السهرات القادمة'];
const outingListKeys = ['want','visited','family','occasion','upcoming'];

class OutingListsPage extends StatefulWidget {
  const OutingListsPage({super.key, this.initialRestaurant});
  final Restaurant? initialRestaurant;
  @override State<OutingListsPage> createState()=>_OutingListsPageState();
}
class _OutingListsPageState extends State<OutingListsPage> {
  final String? _uid=FirebaseService.currentUser?.uid;
  final bool _cloud=FirebaseService.verifiedUser!=null;
  String get _key=>'wain.outing.lists.v1.${_uid??"guest"}';
  Map<String,Set<String>> _lists={};
  bool _loaded=false,_saving=false;
  StreamSubscription<User?>? _subscription;
  @override void initState(){super.initState();_subscription=FirebaseService.authChanges.listen((u){if(mounted&&u?.uid!=_uid) Navigator.maybePop(context);});_load();}
  @override void dispose(){_subscription?.cancel();super.dispose();}
  Future<void> _load()async{
    try{late Map<String,Set<String>> converted;
      if(_cloud){final raw=await FirebaseService.loadOutingLists(_uid!);if(raw==null)throw StateError('Unable to load lists');converted={for(var i=0;i<outingLists.length;i++)outingLists[i]:raw[outingListKeys[i]]??<String>{}};}
      else{final p=await SharedPreferences.getInstance();final raw=jsonDecode(p.getString(_key)??'{}') as Map<String,dynamic>;converted={for(final n in outingLists)n:(raw[n] as List? ?? []).whereType<String>().toSet()};}
      if(!mounted||FirebaseService.currentUser?.uid!=_uid)return;
      setState((){_lists=converted;_loaded=true;});
    }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر فتح قائمة سهرتي.')));}
  }
  Future<void> _toggle(String name,String id)async{
    if(_saving||!_loaded||FirebaseService.currentUser?.uid!=_uid)return;
    final next={for(final e in _lists.entries)e.key:{...e.value}};
    final items=next[name]!;if(!items.remove(id))items.add(id);
    setState(()=>_saving=true);bool ok=false;
    try{if(_cloud){ok=await FirebaseService.updateOutingList(_uid!,outingListKeys[outingLists.indexOf(name)],id,items.contains(id));}else{final p=await SharedPreferences.getInstance();if(FirebaseService.currentUser?.uid==_uid)ok=await p.setString(_key,jsonEncode({for(final e in next.entries)e.key:e.value.toList()}));}}catch(_){}
    if(!mounted||FirebaseService.currentUser?.uid!=_uid)return;
    setState((){_saving=false;if(ok)_lists=next;});
    if(!ok)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر حفظ القائمة.')));
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('قائمة سهرتي')),body:_ResponsiveList(children:[
    Text(_cloud?'رتّب طلعاتك واحفظ أماكنك بقوائم خاصة مرتبطة بحسابك.':'رتّب طلعاتك واحفظ أماكنك بقوائم خاصة على هذا الجهاز.'),
    if(!_loaded)TextButton(onPressed:_load,child:const Text('تحميل قوائم سهرتي / إعادة المحاولة')),
    if(_loaded)for(final n in outingLists) Card(child:ExpansionTile(title:Text(n),subtitle:Text('${_lists[n]?.length??0} مكان'),children:[
      if(widget.initialRestaurant!=null) CheckboxListTile(value:_lists[n]!.contains(widget.initialRestaurant!.id),onChanged:_saving?null:(_)=>_toggle(n,widget.initialRestaurant!.id),title:Text(widget.initialRestaurant!.name)),
      for(final r in visibleRestaurants.where((r)=>!r.isDemo&&!r.isExpired&&_lists[n]!.contains(r.id)&&r.id!=widget.initialRestaurant?.id)) ListTile(title:Text(r.name),subtitle:Text(r.area),trailing:IconButton(icon:const Icon(Icons.remove_circle_outline),tooltip:'إزالة من القائمة',onPressed:_saving?null:()=>_toggle(n,r.id)),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>RestaurantDetailPage(restaurant:r,isFavorite:false,onToggleFavorite:(){} , showFavorite:false)))),
      if(widget.initialRestaurant==null&&_lists[n]!.isEmpty)const ListTile(title:Text('احفظ مكان من صفحة تفاصيل المطعم.')),
    ])),
  ]));
}

const experienceAspects = {'food':'جودة الطعام','clean':'النظافة','service':'الخدمة','price':'الأسعار','mood':'الأجواء','family':'مناسب للعوائل'};
class RestaurantExperience extends StatefulWidget {
  const RestaurantExperience({super.key,required this.restaurantId});
  final String restaurantId;
  @override State<RestaurantExperience> createState()=>_RestaurantExperienceState();
}
class _RestaurantExperienceState extends State<RestaurantExperience> {
  final Map<String,int> _scores={};
  Map<String,double> _average={};
  bool _saving=false;
  @override void initState(){super.initState();_load();}
  Future<void> _load()async{final a=await FirebaseServiceMore.averageExperience(widget.restaurantId);if(mounted)setState(()=>_average=a);}
  @override Widget build(BuildContext context)=>Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text('تجارب الناس',style:Theme.of(context).textTheme.titleLarge),const Text('قيّم تجربتك الفعلية بكل جانب من ١ إلى ٥.'),
    for(final e in experienceAspects.entries)...[
      const SizedBox(height:10),Text('${e.value} • ${_average[e.key]?.toStringAsFixed(1)??"لا تقييم بعد"}'),
      Wrap(spacing:4,children:[for(var i=1;i<=5;i++) ChoiceChip(label:Text('$i ★'),selected:_scores[e.key]==i,onSelected:_saving?null:(_)=>setState(()=>_scores[e.key]=i))]),
    ],
    const SizedBox(height:8),FilledButton(onPressed:_saving||_scores.length!=experienceAspects.length?null:()async{
      if(FirebaseService.verifiedUser==null){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('سجّل دخول حتى تقيّم.')));return;}
      if(!await confirmContentRules(context)||!mounted)return;
      setState(()=>_saving=true);final ok=await FirebaseServiceMore.rateExperience(widget.restaurantId,Map.of(_scores));if(!mounted)return;
      setState(()=>_saving=false);ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(ok?'تم حفظ تقييم تجربتك':'تعذر حفظ التقييم.')));if(ok)await _load();
    },child:Text(_saving?'جاري الحفظ…':'حفظ تقييمي')),
  ])));
}
