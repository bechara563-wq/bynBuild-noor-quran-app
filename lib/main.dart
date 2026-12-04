import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

const green = Color(0xFF145B46);
const gold = Color(0xFFC69B48);
const adUnit = 'ca-app-pub-3940256099942544/6300978111'; // Google test banner

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MobileAds.instance.initialize();
  runApp(const NoorApp());
}

class NoorApp extends StatelessWidget {
  const NoorApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, title: 'نور القرآن',
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: green), scaffoldBackgroundColor: const Color(0xFFF8F7F1), appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF8F7F1), foregroundColor: green, centerTitle: true)),
    locale: const Locale('ar'), supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: const HomePage());
}

class Api {
  static Future<List<dynamic>> surahs() async {
    final r = await http.get(Uri.parse('https://api.alquran.cloud/v1/surah')).timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw Exception('تعذر تحميل قائمة السور');
    return (jsonDecode(r.body)['data'] as List);
  }
  static Future<List<dynamic>> ayahs(int number) async {
    final r = await http.get(Uri.parse('https://api.alquran.cloud/v1/surah/$number/quran-uthmani')).timeout(const Duration(seconds: 25));
    if (r.statusCode != 200) throw Exception('تعذر تحميل السورة');
    return jsonDecode(r.body)['data']['ayahs'] as List;
  }
}

class HomePage extends StatefulWidget { const HomePage({super.key}); @override State<HomePage> createState()=>_HomePageState(); }
class _HomePageState extends State<HomePage> {
  int tab=0; int count=0; int? lastSurah; List<dynamic> surahs=[]; bool loading=true; String? error; BannerAd? banner; bool adReady=false;
  @override void initState(){super.initState(); _load(); _loadCount(); _loadAd();}
  Future<void> _load() async { try { final data=await Api.surahs(); if(mounted)setState(()=>surahs=data); } catch(e){if(mounted)setState(()=>error=e.toString());} finally{if(mounted)setState(()=>loading=false);} }
  Future<void> _loadCount() async {final p=await SharedPreferences.getInstance(); if(mounted)setState(()=>count=p.getInt('tasbeeh_count')??0);}
  void _loadAd(){banner=BannerAd(adUnitId:adUnit,size:AdSize.banner,request:const AdRequest(),listener:BannerAdListener(onAdLoaded:(_){if(mounted)setState(()=>adReady=true);},onAdFailedToLoad:(ad,e){ad.dispose();})); banner!.load();}
  @override void dispose(){banner?.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(
    appBar: AppBar(title: const Text('نور القرآن',style:TextStyle(fontWeight:FontWeight.bold)),leading: const Padding(padding:EdgeInsets.all(12),child:Icon(Icons.auto_stories,color:gold))),
    body: Column(children:[Expanded(child: IndexedStack(index:tab,children:[_quran(),_azkar(),_tasbeeh()])),if(adReady&&banner!=null) SizedBox(height:50,child:AdWidget(ad:banner!))]),
    bottomNavigationBar: NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const [NavigationDestination(icon:Icon(Icons.menu_book_outlined),selectedIcon:Icon(Icons.menu_book),label:'القرآن'),NavigationDestination(icon:Icon(Icons.wb_twilight_outlined),selectedIcon:Icon(Icons.wb_twilight),label:'الأذكار'),NavigationDestination(icon:Icon(Icons.radio_button_checked),selectedIcon:Icon(Icons.radio_button_checked),label:'التسبيح')]),
  );
  Widget _quran()=>loading?const Center(child:CircularProgressIndicator()):error!=null?Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Text('تعذر الاتصال بالإنترنت'),const SizedBox(height:8),ElevatedButton(onPressed:(){setState(()=>loading=true);_load();},child:const Text('إعادة المحاولة'))])):Column(children:[Padding(padding:const EdgeInsets.fromLTRB(16,8,16,12),child:Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(color:green,borderRadius:BorderRadius.circular(20)),child:Row(children:[const Icon(Icons.mosque,color:gold,size:34),const SizedBox(width:12),const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('وَرَتِّلِ الْقُرْآنَ تَرْتِيلًا',style:TextStyle(color:Colors.white,fontSize:20,fontWeight:FontWeight.bold)),Text('اقرأ وتدبّر واجعل القرآن ربيع قلبك',style:TextStyle(color:Colors.white70,fontSize:12))]))]))),Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:TextField(decoration:InputDecoration(hintText:'ابحث عن سورة...',prefixIcon:const Icon(Icons.search),filled:true,fillColor:Colors.white,border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:BorderSide.none)),onChanged:(q)=>setState(()=>_search=q))),Expanded(child:ListView.separated(padding:const EdgeInsets.all(14),itemCount:surahs.where((s)=>s['name'].toString().contains(_search)||s['englishName'].toString().toLowerCase().contains(_search.toLowerCase())).length,itemBuilder:(c,i){final list=surahs.where((s)=>s['name'].toString().contains(_search)||s['englishName'].toString().toLowerCase().contains(_search.toLowerCase())).toList();final s=list[i];return Card(color:Colors.white,elevation:0,child:ListTile(onTap:()=>_openSurah(s),leading:Container(width:42,height:42,decoration:BoxDecoration(color:green.withOpacity(.08),borderRadius:BorderRadius.circular(12)),child:Center(child:Text('${s['number']}',style:const TextStyle(color:green,fontWeight:FontWeight.bold)))),title:Text(s['name'],style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18)),subtitle:Text('${s['englishName']} • ${s['numberOfAyahs']} آية'),trailing:const Icon(Icons.chevron_left,color:green)));},separatorBuilder:(_,__)=>const SizedBox(height:5))) ]);
  String _search='';
  void _openSurah(dynamic s){Navigator.push(context,MaterialPageRoute(builder:(_)=>SurahPage(surah:s)));}
  Widget _azkar() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text('الأذكار اليومية', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: green)),
      const SizedBox(height: 8),
      const Text('أذكار مختارة للصباح والمساء وبعد الصلاة والنوم'),
      const SizedBox(height: 14),
      ...azkarGroups.entries.map((entry) => Card(
        color: Colors.white,
        elevation: 0,
        child: ListTile(
          leading: const CircleAvatar(
            backgroundColor: Color(0xFFE8F0EB),
            child: Icon(Icons.spa, color: green),
          ),
          title: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('${entry.value.length} أذكار'),
          trailing: const Icon(Icons.chevron_left),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AzkarPage(title: entry.key, items: entry.value),
            ),
          ),
        ),
      )),
    ],
  );
  Widget _tasbeeh()=>Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[const Icon(Icons.grain,color:gold,size:48),const Text('عداد التسبيح',style:TextStyle(fontSize:24,fontWeight:FontWeight.bold,color:green)),const SizedBox(height:22),Container(width:210,height:210,decoration:BoxDecoration(shape:BoxShape.circle,color:Colors.white,border:Border.all(color:gold,width:4),boxShadow:[BoxShadow(color:green.withOpacity(.08),blurRadius:18)]),child:Center(child:Text('$count',style:const TextStyle(fontSize:58,fontWeight:FontWeight.bold,color:green)))),const SizedBox(height:25),SizedBox(width:190,height:58,child:FilledButton.icon(onPressed:()async{setState(()=>count++);final p=await SharedPreferences.getInstance();await p.setInt('tasbeeh_count',count);},icon:const Icon(Icons.add),label:const Text('سبّح',style:TextStyle(fontSize:20)))),TextButton.icon(onPressed:()async{setState(()=>count=0);final p=await SharedPreferences.getInstance();await p.setInt('tasbeeh_count',0);},icon:const Icon(Icons.refresh),label:const Text('تصفير العداد'))])));
}

class SurahPage extends StatefulWidget {final dynamic surah;const SurahPage({super.key,required this.surah});@override State<SurahPage> createState()=>_SurahPageState();}
class _SurahPageState extends State<SurahPage>{List<dynamic> ayahs=[];bool loading=true;String? error;@override void initState(){super.initState();_get();}Future<void> _get()async{try{final a=await Api.ayahs(widget.surah['number']);if(mounted)setState(()=>ayahs=a);}catch(e){if(mounted)setState(()=>error='تعذر تحميل الآيات. تحقق من اتصال الإنترنت.');}finally{if(mounted)setState(()=>loading=false);}}@override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(widget.surah['name'])),body:loading?const Center(child:CircularProgressIndicator()):error!=null?Center(child:Text(error!)):ListView(padding:const EdgeInsets.all(18),children:[if(widget.surah['number']!=1&&widget.surah['number']!=9)const Padding(padding:EdgeInsets.only(bottom:20),child:Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',textAlign:TextAlign.center,style:TextStyle(fontSize:24,color:green))),Text(ayahs.map((a)=>'${a['text']} ۞').join(' '),textAlign:TextAlign.justify,textDirection:TextDirection.rtl,style:const TextStyle(fontSize:25,height:2.1,fontFamily:'serif'))]));}

class AzkarPage extends StatelessWidget{final String title;final List<Map<String,Object>> items;const AzkarPage({super.key,required this.title,required this.items});@override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(title)),body:ListView.builder(padding:const EdgeInsets.all(14),itemCount:items.length,itemBuilder:(c,i)=>Card(color:Colors.white,elevation:0,child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[Text(items[i]['text'] as String,textAlign:TextAlign.center,style:const TextStyle(fontSize:21,height:1.8,color:green)),const SizedBox(height:10),Text('عدد التكرار: ${items[i]['count']}',textAlign:TextAlign.left,style:const TextStyle(color:gold,fontWeight:FontWeight.bold))])))));}

const azkarGroups=<String,List<Map<String,Object>>>{
 'أذكار الصباح':[{'text':'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ','count':1},{'text':'اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ وَإِلَيْكَ النُّشُورُ','count':1},{'text':'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ','count':100},{'text':'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ','count':3}],
 'أذكار المساء':[{'text':'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ','count':1},{'text':'اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ وَإِلَيْكَ الْمَصِيرُ','count':1},{'text':'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ','count':100}],
 'أذكار بعد الصلاة':[{'text':'أَسْتَغْفِرُ اللَّهَ','count':3},{'text':'اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ','count':1},{'text':'سُبْحَانَ اللَّهِ','count':33},{'text':'الْحَمْدُ لِلَّهِ','count':33},{'text':'اللَّهُ أَكْبَرُ','count':33}],
 'أذكار النوم':[{'text':'بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا','count':1},{'text':'سُبْحَانَ اللَّهِ','count':33},{'text':'الْحَمْدُ لِلَّهِ','count':33},{'text':'اللَّهُ أَكْبَرُ','count':34}],
};
