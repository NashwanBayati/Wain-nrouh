import 'package:flutter_test/flutter_test.dart';
import 'package:wain_nrouh/main.dart';
void main(){
  final now=DateTime.utc(2026,12,28,17);
  Restaurant venue(String id,{String hours='24 ساعة',int? budget,bool family=false})=>publishedRestaurant({'id':id,'name':id,'status':'published','city':'بغداد','hours':hours,'averagePriceIqd':budget,'familyFriendly':family})!;
  test('planner excludes samples and unknown or closed hours',(){
    final open=venue('open',budget:10000,family:true);
    expect(chooseOutingCandidates([...demoRestaurants,open,venue('unknown',hours:'غير محدد'),venue('closed',hours:'يوميًا 08:00 – 10:00')],now:now).map((r)=>r.id),['open']);
    expect(chooseOutingCandidates([open,venue('unknown')],now:now,budget:15000,mood:'طلعة عائلية').map((r)=>r.id),['open']);
    expect(chooseOutingCandidates([open],now:now,city:'البصرة'),isEmpty);
    expect(chooseOutingCandidates([open],now:now,minutes:20),isEmpty);
  });
  test('distance approximation never invents missing durations',(){expect(roughOutingMinutes(null),isNull);expect(roughOutingMinutes(1.5),5);expect(roughOutingMinutes(-1),isNull);});
}
