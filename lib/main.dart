import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const gold = Color(0xFFD6B15E);
const bg = Color(0xFF090909);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  runApp(const JoonSinaApp());
}

class JoonSinaApp extends StatelessWidget {
  const JoonSinaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'joon sina',
    theme: ThemeData(
      brightness: Brightness.dark, scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(primary: gold, secondary: gold, surface: Color(0xFF171513)),
      fontFamily: 'sans-serif',
      useMaterial3: true,
    ),
    home: const HomePage(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  int tab = 0;
  String husband = 'حبيب قلبي', wife = 'نور عيني';
  String message = 'إلى أجمل صدفة في عمري…\\nوجودك هو الحكاية الحلوة التي لا أريد لها نهاية.\\nأحبك اليوم، وكل يوم، وإلى الأبد ❤️';
  List<String> photos = [];
  bool musicOn = true, locked = false, loading = true;
  double volume = .55;
  late final AudioPlayer player;
  late final AnimationController hearts;
  final picker = ImagePicker();

  @override void initState() {
    super.initState();
    player = AudioPlayer();
    hearts = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    husband = p.getString('husband') ?? husband;
    wife = p.getString('wife') ?? wife;
    message = p.getString('message') ?? message;
    photos = p.getStringList('photos') ?? [];
    locked = p.getBool('photos_locked') ?? false;
    volume = p.getDouble('volume') ?? volume;
    musicOn = p.getBool('music_on') ?? true;
    try {
      await player.setAsset('assets/audio/our_song.wav');
      await player.setLoopMode(LoopMode.one);
      await player.setVolume(volume);
      if (musicOn) await player.play();
    } catch (_) { }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _saveText() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('husband', husband);
    await p.setString('wife', wife);
    await p.setString('message', message);
  }

  Future<void> _toggleMusic() async {
    musicOn = !musicOn;
    if (musicOn) { try { await player.play(); } catch (_) {} } else { await player.pause(); }
    final p = await SharedPreferences.getInstance(); await p.setBool('music_on', musicOn);
    if (mounted) setState(() {});
  }

  Future<void> _setVolume(double v) async {
    volume = v; await player.setVolume(v);
    final p = await SharedPreferences.getInstance(); await p.setDouble('volume', v);
    if (mounted) setState(() {});
  }

  Future<void> _addPhotos() async {
    if (locked) return;
    try {
      final picked = await picker.pickMultiImage(imageQuality: 90);
      if (picked.isEmpty) return;
      final dir = await getApplicationDocumentsDirectory();
      final saved = <String>[];
      for (final x in picked) {
        final ext = x.name.contains('.') ? x.name.split('.').last : 'jpg';
        final target = File('${dir.path}/memory_${DateTime.now().microsecondsSinceEpoch}_${saved.length}.$ext');
        await File(x.path).copy(target.path);
        saved.add(target.path);
      }
      photos = saved;
      locked = true;
      final p = await SharedPreferences.getInstance();
      await p.setStringList('photos', photos);
      await p.setBool('photos_locked', true);
      if (mounted) setState(() {});
    } catch (_) {
      _snack('تعذّر إضافة الصور. حاول مرة أخرى.');
    }
  }

  void _snack(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s, textDirection: TextDirection.rtl)));

  @override void dispose() { hearts.dispose(); player.dispose(); super.dispose(); }

  @override Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator(color: gold)));
    final pages = [_lovePage(), _musicPage(), _photosPage(), _gamesPage()];
    return Directionality(textDirection: TextDirection.rtl, child: Scaffold(
      body: SafeArea(child: Stack(children: [
        Positioned.fill(child: IgnorePointer(child: AnimatedBuilder(
          animation: hearts,
          builder: (context, _) => CustomPaint(painter: StarPainter(hearts.value)),
        ))),
        AnimatedSwitcher(duration: const Duration(milliseconds: 450), child: KeyedSubtree(key: ValueKey(tab), child: pages[tab])),
      ])),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF12110F), indicatorColor: gold.withOpacity(.17),
        selectedIndex: tab, onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.favorite_border), selectedIcon: Icon(Icons.favorite), label: 'رسالتنا'),
          NavigationDestination(icon: Icon(Icons.music_note), label: 'موسيقانا'),
          NavigationDestination(icon: Icon(Icons.photo_library_outlined), label: 'صورنا'),
          NavigationDestination(icon: Icon(Icons.videogame_asset_outlined), label: 'ألعابنا'),
        ],
      ),
    ));
  }

  Widget _shell(String title, Widget child, {Widget? action}) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 22, 20, 26),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [Expanded(child: Text(title, style: const TextStyle(color: gold, fontSize: 25, fontWeight: FontWeight.bold))), if (action != null) action]),
      const SizedBox(height: 18), child,
    ]),
  );

  Widget _lovePage() => _shell('حكايتنا ❤️', Column(children: [
    const SizedBox(height: 10),
    const Icon(Icons.favorite, color: gold, size: 46),
    const SizedBox(height: 18),
    Text('$husband  ♥  $wife', textAlign: TextAlign.center, style: const TextStyle(fontSize: 25, color: gold, fontWeight: FontWeight.w700)),
    const SizedBox(height: 24),
    Container(width: double.infinity, padding: const EdgeInsets.all(24), decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFF211B10), Color(0xFF121212)]),
      border: Border.all(color: gold.withOpacity(.55)), borderRadius: BorderRadius.circular(24),
      boxShadow: [BoxShadow(color: gold.withOpacity(.08), blurRadius: 25)],
    ), child: Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, height: 1.9, color: Color(0xFFF3E8CD)))),
    const SizedBox(height: 22),
    OutlinedButton.icon(onPressed: _settings, icon: const Icon(Icons.edit), label: const Text('تعديل الأسماء والرسالة')),
    const SizedBox(height: 18),
    const Text('« أنت أجمل تفاصيل أيامي »', style: TextStyle(color: gold, fontStyle: FontStyle.italic, fontSize: 17)),
  ]));

  Widget _musicPage() => _shell('موسيقانا 🎵', Column(children: [
    const SizedBox(height: 20),
    Container(width: 190, height: 190, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: gold, width: 1.5), color: const Color(0xFF1A1711), boxShadow: [BoxShadow(color: gold.withOpacity(.15), blurRadius: 35)]),
      child: const Icon(Icons.graphic_eq, size: 90, color: gold)),
    const SizedBox(height: 24),
    const Text('لحن صغير… وذكريات كبيرة', style: TextStyle(color: gold, fontSize: 21, fontWeight: FontWeight.bold)),
    const SizedBox(height: 22),
    IconButton.filled(onPressed: _toggleMusic, iconSize: 36, style: IconButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black), icon: Icon(musicOn ? Icons.pause : Icons.play_arrow)),
    Text(musicOn ? 'الموسيقى تعمل' : 'الموسيقى متوقفة', style: const TextStyle(color: Colors.white70)),
    const SizedBox(height: 25),
    Row(children: [const Icon(Icons.volume_down, color: gold), Expanded(child: Slider(value: volume, onChanged: _setVolume, activeColor: gold)), const Icon(Icons.volume_up, color: gold)]),
    const Text('تعمل الموسيقى تلقائيًا عند فتح التطبيق، وتستمر أثناء التنقل داخله.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, height: 1.7)),
  ]));

  Widget _photosPage() => _shell('صورنا 📸', Column(children: [
    if (photos.isEmpty) ...[
      const Icon(Icons.photo_library_outlined, size: 70, color: gold),
      const SizedBox(height: 15),
      const Text('مكان ذكرياتنا الجميلة', style: TextStyle(fontSize: 20, color: gold)),
      const SizedBox(height: 8),
      const Text('اختَر كل الصور التي تريد الاحتفاظ بها دفعة واحدة. بعد الحفظ تُقفل المجموعة ولا يمكن تغييرها من داخل التطبيق.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, height: 1.7)),
      const SizedBox(height: 20),
      FilledButton.icon(onPressed: _addPhotos, icon: const Icon(Icons.add_photo_alternate), label: const Text('إضافة الصور مرة واحدة')),
    ] else ...[
      Text('ذكرياتنا الخاصة • ${photos.length} صورة', style: const TextStyle(color: gold, fontSize: 17)),
      const SizedBox(height: 12),
      GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10), itemCount: photos.length, itemBuilder: (_, i) => ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.file(File(photos[i]), fit: BoxFit.cover, errorBuilder: (_,__,___) => const ColoredBox(color: Color(0xFF24211B), child: Icon(Icons.broken_image, color: gold))))),
      const SizedBox(height: 12),
      const Text('تم تثبيت مجموعة الصور. لا تتوفر إضافتها أو حذفها أو استبدالها لاحقًا.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54)),
    ]
  ]));

  Widget _gamesPage() => _shell('ألعاب الحب 🎮', Column(children: [
    const Text('سبع لحظات لطيفة… تلعبها وحدك ❤️', style: TextStyle(color: gold, fontSize: 17)),
    const SizedBox(height: 14),
    _gameTile('1. اختبار قلبك', 'أسئلة خفيفة عن الحب', () => _quiz()),
    _gameTile('2. افتح رسالة', 'رسالة حب مخبأة لك', () => _reveal()),
    _gameTile('3. عجلة الحظ', 'اكتشف مهمة رومانسية', () => _wheel()),
    _gameTile('4. خمن الكلمة', 'لغز من عالم المشاعر', () => _word()),
    _gameTile('5. عدّاد الحب', 'كم نبضة في دقيقة؟', () => _counter()),
    _gameTile('6. ذاكرة القلوب', 'اختبر قوة ذاكرتك', () => _memory()),
    _gameTile('7. أمنية اليوم', 'اختر أمنية لقلبك', () => _wish()),
  ]));

  Widget _gameTile(String title, String sub, VoidCallback tap) => Card(color: const Color(0xFF171512), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: gold.withOpacity(.22))), child: ListTile(onTap: tap, leading: const Icon(Icons.favorite, color: gold), title: Text(title, style: const TextStyle(color: gold, fontWeight: FontWeight.bold)), subtitle: Text(sub, style: const TextStyle(color: Colors.white60)), trailing: const Icon(Icons.arrow_back_ios, color: gold, size: 16)));

  void _dialog(String title, Widget body) => showDialog(context: context, builder: (_) => AlertDialog(backgroundColor: const Color(0xFF1A1712), title: Text(title, textAlign: TextAlign.center, style: const TextStyle(color: gold)), content: body, actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('إغلاق', style: TextStyle(color: gold)))]));

  void _quiz() {
    final qs = ['ما أجمل شيء في الحب؟', 'متى تصبح الكلمة أغلى؟', 'ما الهدية التي لا تُشترى؟'];
    final ans = ['الاهتمام الصادق ❤️', 'حين تأتي من القلب', 'الوقت والحنان'];
    var i = 0;
    _dialog('اختبار قلبك', StatefulBuilder(builder: (c, setD) => Column(mainAxisSize: MainAxisSize.min, children: [
      Text(qs[i], textAlign: TextAlign.center, style: const TextStyle(fontSize: 18)),
      const SizedBox(height: 15),
      ...['الاهتمام الصادق ❤️', 'الشهرة', 'المال'].map((a) => Padding(padding: const EdgeInsets.only(bottom: 6), child: OutlinedButton(onPressed: () => setD(() => i = (i + 1) % qs.length), child: Text(a)))),
      Text('إجابة جميلة: ${ans[i]}', style: const TextStyle(color: gold)),
    ])));
  }

  void _reveal() {
    final notes = ['أنت أجمل حكاية كتبها قلبي.', 'وجودك يجعل الأيام العادية عيدًا.', 'لو عاد بي الزمن لاخترتك من جديد.', 'أحب تفاصيلك الصغيرة قبل الكبيرة.'];
    _dialog('رسالة لك 💌', Text(notes[DateTime.now().millisecond % notes.length], textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, height: 1.8, color: gold)));
  }

  void _wheel() {
    const tasks = ['ابتسم الآن وتذكّر أجمل موقف ❤️', 'اكتب ثلاث صفات تحبها فيها', 'استمع إلى لحنكما دقيقة', 'اقرأ رسالة الحب مرة أخرى', 'ادعُ أن تدوم المحبة'];
    _dialog('عجلة الحظ', StatefulBuilder(builder: (c, setD) {
      var result = 'اضغط لاكتشاف مهمتك';
      return Column(mainAxisSize: MainAxisSize.min, children: [Text(result, textAlign: TextAlign.center, style: const TextStyle(color: gold, fontSize: 18)), FilledButton(onPressed: () => setD(() => result = tasks[DateTime.now().millisecond % tasks.length]), child: const Text('لفّ العجلة'))]);
    }));
  }

  void _word() {
    const words = ['حنان', 'وفاء', 'قلب', 'عمر'];
    final word = words[DateTime.now().second % words.length];
    _dialog('خمن الكلمة', Column(mainAxisSize: MainAxisSize.min, children: [Text('ما الكلمة التي تجمعنا؟\\nتلميح: ${word.length} أحرف', textAlign: TextAlign.center), const SizedBox(height: 10), Text(word, style: const TextStyle(color: gold, fontSize: 28))]));
  }

  void _counter() {
    var count = 0;
    _dialog('عدّاد الحب', StatefulBuilder(builder: (c, setD) => Column(mainAxisSize: MainAxisSize.min, children: [Text('$count', style: const TextStyle(color: gold, fontSize: 48)), const Text('كل ضغطة نبضة حب'), FilledButton(onPressed: () => setD(() => count++), child: const Text('نبضة ❤️'))])));
  }

  void _memory() {
    final items = ['❤️', '🌹', '💛', '💌'];
    var shown = true;
    _dialog('ذاكرة القلوب', StatefulBuilder(builder: (c, setD) => Column(mainAxisSize: MainAxisSize.min, children: [Text(shown ? items.join('   ') : '؟   ؟   ؟   ؟', style: const TextStyle(fontSize: 30)), const SizedBox(height: 12), FilledButton(onPressed: () => setD(() => shown = !shown), child: Text(shown ? 'اخفِ الرموز' : 'أظهر الرموز'))])));
  }

  void _wish() {
    const wishes = ['أن يظل قلبك مطمئنًا.', 'أن تجمعنا أيام أجمل.', 'أن لا تغيب ابتسامتك.', 'أن يبقى الحب بيننا يكبر.'];
    _dialog('أمنية اليوم ✨', Text(wishes[DateTime.now().microsecond % wishes.length], textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, color: gold)));
  }

  Future<void> _settings() async {
    final h = TextEditingController(text: husband), w = TextEditingController(text: wife), m = TextEditingController(text: message);
    await showDialog(context: context, builder: (_) => AlertDialog(backgroundColor: const Color(0xFF1A1712), title: const Text('إعدادات حكايتنا', style: TextStyle(color: gold)), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: h, decoration: const InputDecoration(labelText: 'اسم الزوج')),
      TextField(controller: w, decoration: const InputDecoration(labelText: 'اسم الزوجة')),
      TextField(controller: m, minLines: 3, maxLines: 6, decoration: const InputDecoration(labelText: 'رسالة الحب')),
    ])), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')), FilledButton(onPressed: () async { husband = h.text.trim().isEmpty ? husband : h.text.trim(); wife = w.text.trim().isEmpty ? wife : w.text.trim(); message = m.text; await _saveText(); if (mounted) setState(() {}); if (context.mounted) Navigator.pop(context); }, child: const Text('حفظ'))]));
    h.dispose(); w.dispose(); m.dispose();
  }
}

class StarPainter extends CustomPainter {
  final double t;
  StarPainter(this.t);
  @override void paint(Canvas c, Size s) {
    final p = Paint()..color = const Color(0xFFD6B15E).withOpacity(.12);
    for (int i=0;i<18;i++) {
      final x = (i*73.0 + 18) % s.width;
      final y = ((i*97.0 + t*90) % (s.height+30)) - 15;
      c.drawCircle(Offset(x,y), i%4==0 ? 2.2 : 1.1, p);
    }
  }
  @override bool shouldRepaint(covariant StarPainter old) => old.t != t;
}
