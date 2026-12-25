/// أماكن تاريخية عراقية — بيانات أولية قابلة للتعديل والإضافة من الأدمن
/// (تنحفظ تعديلات الأدمن في Firestore: historicalPlaces)
class HistoricalPlace {
  const HistoricalPlace({
    required this.id,
    required this.name,
    required this.city,
    required this.era,
    required this.description,
    required this.imageUrl,
    required this.lat,
    required this.lng,
  });
  final String id;
  final String name;
  final String city;
  final String era;
  final String description;
  final String imageUrl;
  final double lat;
  final double lng;
}

const List<HistoricalPlace> demoHistoricalPlaces = [
  HistoricalPlace(id:'h1', name:'زقورة أور', city:'الناصرية – ذي قار', era:'نحو 2100 ق.م',
    description:'معبد مدرّج بناه الملك أورنمو في مدينة أور السومرية، من أقدم وأشهر الزقورات في العراق ومدرج ضمن التراث العالمي لليونسكو.',
    imageUrl:'https://thumb.wikimedia.org/wikipedia/commons/thumb/9/93/Ancient_ziggurat_at_Ali_Air_Base_Iraq_2005.jpg/960px-Ancient_ziggurat_at_Ali_Air_Base_Iraq_2005.jpg', lat:30.9625, lng:46.1031),
  HistoricalPlace(id:'h2', name:'بابل وبوابة عشتار', city:'الحلة – بابل', era:'القرن السادس ق.م',
    description:'عاصمة الإمبراطورية البابلية الحديثة في عهد نبوخذ نصر الثاني، تشتهر ببوابة عشتار المزججة باللون الأزرق وحدائق بابل المعلقة.',
    imageUrl:'https://upload.wikimedia.org/wikipedia/commons/thumb/a/a6/Babylon_Iraq.jpg/960px-Babylon_Iraq.jpg', lat:32.5425, lng:44.4208),
  HistoricalPlace(id:'h3', name:'قلعة أربيل', city:'أربيل', era:'أكثر من 6000 سنة',
    description:'من أقدم المدن المأهولة باستمرار في العالم، قلعة على تل اصطناعي وسط أربيل ومدرجة ضمن التراث العالمي لليونسكو.',
    imageUrl:'https://thumb.wikimedia.org/wikipedia/commons/thumb/6/68/Archaeological_Erbil_Citadel_wall_archaeological.jpg/960px-Archaeological_Erbil_Citadel_wall_archaeological.jpg', lat:36.1911, lng:44.0094),
  HistoricalPlace(id:'h4', name:'المئذنة الملوية', city:'سامراء – صلاح الدين', era:'القرن التاسع الميلادي',
    description:'مئذنة الجامع الكبير في سامراء العباسية، برج حلزوني فريد بارتفاع 52 متراً بُني في عهد الخليفة المتوكل.',
    imageUrl:'https://upload.wikimedia.org/wikipedia/commons/9/9b/Samarra_-_Minaret_of_Malwiya.jpg', lat:34.2069, lng:43.8797),
  HistoricalPlace(id:'h5', name:'المدرسة المستنصرية', city:'بغداد', era:'1233م',
    description:'جامعة عباسية على ضفة دجلة أسسها الخليفة المستنصر بالله، من أقدم الجامعات في العالم الإسلامي.',
    imageUrl:'https://upload.wikimedia.org/wikipedia/commons/6/63/Mustansiriya_Baghdad_3256128667.jpg', lat:33.3378, lng:44.3886),
  HistoricalPlace(id:'h6', name:'الحضر', city:'الموصل – نينوى', era:'القرن الثاني ق.م',
    description:'مدينة عربية قديمة صمدت بوجه الرومان والفرس، معابدها الحجرية الضخمة مدرجة ضمن التراث العالمي لليونسكو.',
    imageUrl:'https://upload.wikimedia.org/wikipedia/commons/8/8d/Hatra_ruins.jpg', lat:35.5881, lng:42.7183),
  HistoricalPlace(id:'h7', name:'طاق كسرى', city:'المدائن – بغداد', era:'القرن السادس الميلادي',
    description:'أكبر قوس طابوقي في العالم، بقايا إيوان كسرى عاصمة الساسانيين على ضفة دجلة جنوب بغداد.',
    imageUrl:'https://upload.wikimedia.org/wikipedia/commons/3/32/The_Arch_of_Ctesiphon_%28Taq_Kasra%29%2C_capital_of_the_Sassanids.jpg', lat:33.0936, lng:44.5808),
  HistoricalPlace(id:'h8', name:'منارة الحدباء', city:'الموصل – نينوى', era:'1172م',
    description:'منارة الجامع النوري الكبير في الموصل، رمز المدينة التاريخي الذي أُعيد بناؤه بعد تدميره.',
    imageUrl:'https://thumb.wikimedia.org/wikipedia/commons/thumb/c/c0/Hadba_Minaret_Reconstruction_Aug_2024.jpg/960px-Hadba_Minaret_Reconstruction_Aug_2024.jpg', lat:36.3408, lng:43.1275),
  HistoricalPlace(id:'h9', name:'البصرة القديمة وشط العرب', city:'البصرة', era:'636م',
    description:'مدينة الموانئ والقنوات والنخيل، من أقدم المدن الإسلامية وميناء العراق على الخليج.',
    imageUrl:'https://upload.wikimedia.org/wikipedia/commons/thumb/1/1e/Basra_Iraq.jpg/960px-Basra_Iraq.jpg', lat:30.5085, lng:47.7804),
  HistoricalPlace(id:'h10', name:'مرقد الإمام الحسين', city:'كربلاء', era:'القرن السابع الميلادي',
    description:'من أهم المراقد الدينية في العراق والعالم الإسلامي، يقصده ملايين الزوار سنوياً خاصة في الأربعين.',
    imageUrl:'https://thumb.wikimedia.org/wikipedia/commons/thumb/8/8d/Husayn_Mosque%2C_Karbala%2C_Iraq_1765.jpg/960px-Husayn_Mosque%2C_Karbala%2C_Iraq_1765.jpg', lat:32.6164, lng:44.0322),
  HistoricalPlace(id:'h11', name:'مرقد الإمام علي', city:'النجف', era:'القرن الثامن الميلادي',
    description:'مرقد الإمام علي بن أبي طالب في النجف الأشرف، بجوار مقبرة وادي السلام من أكبر مقابر العالم.',
    imageUrl:'https://upload.wikimedia.org/wikipedia/commons/thumb/0/0e/Imam_Ali_Shrine_Najaf.jpg/960px-Imam_Ali_Shrine_Najaf.jpg', lat:31.9959, lng:44.3148),
  HistoricalPlace(id:'h12', name:'معبد لالش', city:'الشيخان – نينوى', era:'القرن الثاني عشر الميلادي',
    description:'أقدس مكان لدى الإيزيديين في وادي لالش قرب دهوك، يقصدونه للحج والزيارة.',
    imageUrl:'https://thumb.wikimedia.org/wikipedia/commons/thumb/a/a5/Lalish_the_whole_view.jpg/960px-Lalish_the_whole_view.jpg', lat:36.7714, lng:43.3039),
  HistoricalPlace(id:'h13', name:'مضيق راوندوز', city:'راوندوز – أربيل', era:'طبيعي',
    description:'وادٍ جبلي مذهل في كردستان العراق يمر به نهر راوندوز، من أجمل المناظر الطبيعية في العراق.',
    imageUrl:'https://upload.wikimedia.org/wikipedia/commons/thumb/5/5f/Rawandiz_Canyon.jpg/960px-Rawandiz_Canyon.jpg', lat:36.6117, lng:44.5233),
  HistoricalPlace(id:'h14', name:'عقرة القديمة', city:'عقرة – دهوك', era:'قرون عديدة',
    description:'مدينة جبلية بيوتها الحجرية تصعد سفح الجبل، تشتهر باحتفالات نوروز وشلالها.',
    imageUrl:'https://thumb.wikimedia.org/wikipedia/commons/thumb/6/6f/Nawroz_festival_in_Akre%2C_Kurdistan_Region_of_Iraq_09.jpg/960px-Nawroz_festival_in_Akre%2C_Kurdistan_Region_of_Iraq_09.jpg', lat:36.7431, lng:43.8897),
  HistoricalPlace(id:'h15', name:'السليمانية ومتحفها', city:'السليمانية', era:'1784م',
    description:'عاصمة الثقافة في كردستان العراق، يضم متحفها آثاراً من حضارات بلاد الرافدين.',
    imageUrl:'https://thumb.wikimedia.org/wikipedia/commons/thumb/8/88/Sulaymaniyah%2C_Iraq_-_panoramio_%287%29.jpg/960px-Sulaymaniyah%2C_Iraq_-_panoramio_%287%29.jpg', lat:35.5611, lng:45.4347),
  HistoricalPlace(id:'h16', name:'قلعة كركوك', city:'كركوك', era:'آشوري وعثماني',
    description:'قلعة على تل وسط كركوك تضم آثاراً آشورية وكنائس وجوامع وبيوتاً تراثية.',
    imageUrl:'https://thumb.wikimedia.org/wikipedia/commons/thumb/3/35/Kirkuk_citadel.jpg/960px-Kirkuk_citadel.jpg', lat:35.4719, lng:44.3922),
  HistoricalPlace(id:'h17', name:'أهوار العراق', city:'الناصرية والعمارة والبصرة', era:'منذ آلاف السنين',
    description:'أكبر نظام أراضٍ رطبة في الشرق الأوسط، بيوت القصب والمضايف وموطن حضارة سومر، مدرجة ضمن التراث العالمي.',
    imageUrl:'https://upload.wikimedia.org/wikipedia/commons/6/67/Marshes_of_Iraq_before_1958.png', lat:31.5000, lng:47.0000),
  HistoricalPlace(id:'h18', name:'أوروك (الوركاء)', city:'السماوة – المثنى', era:'نحو 4000 ق.م',
    description:'من أولى مدن العالم، موطن ملحمة جلجامش وأقدم الكتابات المسمارية.',
    imageUrl:'https://thumb.wikimedia.org/wikipedia/commons/thumb/7/7f/Uruk_Archaeological_site_at_Warka.jpg/960px-Uruk_Archaeological_site_at_Warka.jpg', lat:31.3247, lng:45.6361),
  HistoricalPlace(id:'h19', name:'أسوار نينوى', city:'الموصل – نينوى', era:'القرن السابع ق.م',
    description:'أسوار عاصمة الإمبراطورية الآشورية في عهد سنحاريب، بأبوابها الشهيرة مثل باب نركال.',
    imageUrl:'https://thumb.wikimedia.org/wikipedia/commons/thumb/4/42/Mosul_Wall-Nineveh_02.jpg/960px-Mosul_Wall-Nineveh_02.jpg', lat:36.3600, lng:43.1500),
  HistoricalPlace(id:'h20', name:'شارع المتنبي', city:'بغداد', era:'العهد العباسي',
    description:'شارع الكتب والمثقفين في بغداد القديمة، مكتبات ومقاهٍ تاريخية مثل مقهى الشابندر على ضفة دجلة.',
    imageUrl:'https://thumb.wikimedia.org/wikipedia/commons/thumb/b/b5/Al-Mutanabbi_Street_Gate.png/960px-Al-Mutanabbi_Street_Gate.png', lat:33.3403, lng:44.3872),
];
