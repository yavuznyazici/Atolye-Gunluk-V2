import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:image_picker/image_picker.dart';
import 'data/app_database.dart';
import 'models/work_record.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR');
  runApp(const AtolyeApp());
}

class AtolyeApp extends StatelessWidget {
  const AtolyeApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Atölye Günlük', debugShowCheckedModeBanner: false,
        theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2457A6)), scaffoldBackgroundColor: const Color(0xFFF4F6FA), fontFamily: 'Roboto'),
        home: const HomeScreen(),
      );
}

String dateText(DateTime d) => DateFormat('d MMMM yyyy', 'tr_TR').format(d);
String shortDate(DateTime d) => DateFormat('dd.MM.yyyy').format(d);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int faults = 0, pending = 0, completed = 0;
  @override
  void initState() { super.initState(); _refresh(); }
  Future<void> _refresh() async {
    final all = await AppDatabase.instance.current();
    final snap = await AppDatabase.instance.snapshot(DateTime.now(), refresh: true);
    if (!mounted) return;
    setState(() { faults = all.where((e) => e.type == 'fault' && e.status == 'open').length; pending = all.where((e) => e.type == 'pending' && e.status == 'open').length; completed = snap['completed']!.length; });
  }
  Future<void> _open(String type, String title) async { await Navigator.push(context, MaterialPageRoute(builder: (_) => RecordListScreen(type: type, title: title))); _refresh(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    body: RefreshIndicator(onRefresh: _refresh, child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 28), children: [
      Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF183E79), Color(0xFF3276C9)]), borderRadius: BorderRadius.circular(18)), child: Row(children: [_stat('Açık arıza', faults, Icons.warning_amber_rounded), _stat('Bekleyen', pending, Icons.pending_actions), _stat('Bugün tamamlanan', completed, Icons.task_alt)])),
      const SizedBox(height: 14),
      _homeTile('Arızalar', 'Açık arızaları görüntüle ve ekle', Icons.build_circle_outlined, const Color(0xFFB94B42), () => _open('fault', 'Arızalar')),
      _homeTile('Tamamlanan İşler', 'Bugün tamamlanan kayıtlar', Icons.task_alt, const Color(0xFF26845B), () => _open('completed', 'Tamamlanan İşler')),
      _homeTile('Bekleyen İşler', 'Takip edilmesi gereken işler', Icons.pending_actions, const Color(0xFFB47B22), () => _open('pending', 'Bekleyen İşler')),
      _homeTile('Kişisel Notlar', 'Rapora yansımayacak notlar', Icons.sticky_note_2_outlined, const Color(0xFF536A91), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InfoScreen(title: 'Kişisel Notlar', icon: Icons.sticky_note_2_outlined)))),
      _homeTile('Arşiv', 'Geçmiş günlerin raporları', Icons.archive_outlined, const Color(0xFF6D5AA6), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ArchiveScreen()))),
      const SizedBox(height: 8), Row(children: [Expanded(child: _smallTile('Diğer', Icons.more_horiz, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InfoScreen(title: 'Diğer', icon: Icons.more_horiz))))), const SizedBox(width: 10), Expanded(child: _smallTile('Paylaş', Icons.ios_share, () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReportPreviewScreen(day: DateTime.now()))), primary: true))]),
    ])),
  );
  Widget _stat(String label, int value, IconData icon) => Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: Colors.white70, size: 19), const SizedBox(height: 5), Text('$value', style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w800)), Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11))]));
  Widget _homeTile(String title, String subtitle, IconData icon, Color color, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .11),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 3),
                      Text(subtitle, style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 12)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.blueGrey),
              ],
            ),
          ),
        ),
      ),
    );
  }
  Widget _smallTile(String title, IconData icon, VoidCallback onTap, {bool primary = false}) => Material(color: primary ? const Color(0xFF2457A6) : Colors.white, borderRadius: BorderRadius.circular(15), child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(15), child: Padding(padding: const EdgeInsets.symmetric(vertical: 17), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, color: primary ? Colors.white : const Color(0xFF536A91), size: 19), const SizedBox(width: 8), Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: primary ? Colors.white : Colors.black87))]))));
}

class RecordListScreen extends StatefulWidget {
  final String type, title;
  const RecordListScreen({super.key, required this.type, required this.title});
  @override
  State<RecordListScreen> createState() => _RecordListScreenState();
}
class _RecordListScreenState extends State<RecordListScreen> {
  List<WorkRecord> records = [];
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final list = widget.type == 'completed' ? (await AppDatabase.instance.snapshot(DateTime.now()))['completed']! : await AppDatabase.instance.current(type: widget.type);
    if (mounted) setState(() => records = list);
  }
  Future<void> _edit([WorkRecord? record]) async {
    final descriptionOnly = widget.type == 'completed' || widget.type == 'pending';
    final title = TextEditingController(text: record?.title ?? '');
    final desc = TextEditingController(text: record?.description ?? '');
    final location = TextEditingController(text: record?.location ?? '');
    DateTime openedAt = record?.createdAt ?? DateTime.now();
    final dialogHeight = MediaQuery.of(context).size.height * (descriptionOnly ? .72 : .62);
    String validationMessage = '';
    final result = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, refreshDialog) => AlertDialog(
      title: Text(record == null ? 'Yeni kayıt' : 'Kaydı değiştir'),
      content: SizedBox(width: 440, height: dialogHeight + (validationMessage.isNotEmpty ? 54 : 0), child: Column(children: [if (validationMessage.isNotEmpty) Container(width: double.infinity, padding: const EdgeInsets.all(10), margin: const EdgeInsets.only(bottom: 8), decoration: BoxDecoration(color: const Color(0xFFFFE5E5), borderRadius: BorderRadius.circular(8)), child: Text(validationMessage, style: const TextStyle(color: Colors.red, fontSize: 17, fontWeight: FontWeight.w900))), Expanded(child: descriptionOnly
        ? TextField(controller: desc, autofocus: true, expands: true, minLines: null, maxLines: null, textAlignVertical: TextAlignVertical.top, decoration: const InputDecoration(labelText: 'Açıklama', alignLabelWithHint: true, border: OutlineInputBorder(), hintText: 'Yapılan / yapılacak işi açıklayın'))
        : SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: title, decoration: const InputDecoration(labelText: 'Başlık / Ekipman', prefixIcon: Icon(Icons.edit)), textCapitalization: TextCapitalization.sentences),
            const SizedBox(height: 8),
            SizedBox(height: MediaQuery.of(ctx).size.height * .36, child: TextField(controller: desc, expands: true, minLines: null, maxLines: null, textAlignVertical: TextAlignVertical.top, decoration: const InputDecoration(labelText: 'Açıklama', alignLabelWithHint: true, border: OutlineInputBorder()))),
            TextField(controller: location, decoration: const InputDecoration(labelText: 'Konum / Park yeri')),
            const SizedBox(height: 8),
            ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.calendar_month), title: const Text('Arıza açılış tarihi'), subtitle: Text(shortDate(openedAt)), trailing: const Icon(Icons.edit_calendar), onTap: () async { final picked = await showDatePicker(context: ctx, initialDate: openedAt, firstDate: DateTime(2020), lastDate: DateTime(2100)); if (picked != null) refreshDialog(() => openedAt = DateTime(picked.year, picked.month, picked.day, openedAt.hour, openedAt.minute)); }),
          ])))])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')), FilledButton(onPressed: () { final missingTitle = !descriptionOnly && title.text.trim().isEmpty; final missingDesc = desc.text.trim().isEmpty; if (missingTitle || missingDesc || (!descriptionOnly && title.text.trim().length <= 3)) { refreshDialog(() { validationMessage = missingTitle ? 'Ekipman numarası girin.' : missingDesc ? 'Açıklama girin.' : 'Ekipman adı en az 4 karakter olmalı. Örn: FLU13'; }); } else { Navigator.pop(ctx, true); } }, child: const Text('Kaydet'))],
    )));
    if (result != true) return;
    if (record == null) {
      final generatedTitle = descriptionOnly ? (widget.type == 'completed' ? 'Tamamlanan iş' : 'Bekleyen iş') : title.text.trim();
      final newRecord = WorkRecord(type: widget.type == 'completed' ? 'pending' : widget.type, title: generatedTitle, description: desc.text.trim(), location: descriptionOnly ? '' : location.text.trim(), createdAt: descriptionOnly ? DateTime.now() : openedAt);
      final id = await AppDatabase.instance.add(newRecord);
      if (widget.type == 'completed') { final saved = (await AppDatabase.instance.current(type: 'pending')).firstWhere((e) => e.id == id); await AppDatabase.instance.complete(saved); }
    } else {
      await AppDatabase.instance.update(record.copyWith(title: descriptionOnly ? record.title : title.text.trim(), description: desc.text.trim(), location: descriptionOnly ? record.location : location.text.trim(), createdAt: descriptionOnly ? record.createdAt : openedAt));
    }
    _load();
  }
  Future<void> _actions(WorkRecord r) async {
    final choice = await showModalBottomSheet<String>(context: context, builder: (ctx) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [ListTile(leading: const Icon(Icons.edit_outlined), title: const Text('Değiştir'), onTap: () => Navigator.pop(ctx, 'edit')), if (r.status != 'completed') ListTile(leading: const Icon(Icons.check_circle_outline, color: Colors.green), title: const Text('Tamamlandı'), onTap: () => Navigator.pop(ctx, 'done')), if (widget.type != 'fault') ListTile(leading: const Icon(Icons.arrow_upward), title: const Text('Yukarı Taşı'), onTap: () => Navigator.pop(ctx, 'up')), if (widget.type != 'fault') ListTile(leading: const Icon(Icons.arrow_downward), title: const Text('Aşağı Taşı'), onTap: () => Navigator.pop(ctx, 'down')), ListTile(leading: const Icon(Icons.delete_outline, color: Colors.red), title: const Text('Sil'), onTap: () => Navigator.pop(ctx, 'delete'))])));
    if (choice == 'edit') await _edit(r);
    if (choice == 'done') await AppDatabase.instance.complete(r);
    if (choice == 'delete') await AppDatabase.instance.softDelete(r);
    if (choice == 'up' || choice == 'down') { final i = records.indexWhere((x) => x.id == r.id); final j = choice == 'up' ? i - 1 : i + 1; if (j >= 0 && j < records.length) { setState(() { final t = records[i]; records[i] = records[j]; records[j] = t; }); await AppDatabase.instance.saveOrder(records); } }
    if (choice != 'up' && choice != 'down') _load();
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(widget.title)), floatingActionButton: FloatingActionButton.extended(onPressed: _edit, icon: const Icon(Icons.add), label: const Text('Yeni kayıt')), body: records.isEmpty ? const Center(child: Text('Bu bölümde henüz kayıt yok.')) : ListView.separated(padding: const EdgeInsets.all(16), itemCount: records.length, separatorBuilder: (_, __) => const SizedBox(height: 9), itemBuilder: (ctx, i) { final r = records[i]; return Card(color: Colors.white, child: ListTile(onLongPress: () => _actions(r), leading: CircleAvatar(backgroundColor: widget.type == 'fault' ? const Color(0xFFFFE8E5) : const Color(0xFFFFF1D9), child: Icon(widget.type == 'fault' ? Icons.build : Icons.pending_actions, color: widget.type == 'fault' ? Colors.red : Colors.orange)), title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [if (r.description.isNotEmpty) Text(r.description), Text('Oluşturulma: ${shortDate(r.createdAt)}${r.location.isNotEmpty ? ' • ${r.location}' : ''}', style: const TextStyle(fontSize: 11, color: Colors.blueGrey))]), trailing: const Icon(Icons.more_horiz))); }));
}

class ArchiveScreen extends StatefulWidget { const ArchiveScreen({super.key}); @override State<ArchiveScreen> createState() => _ArchiveScreenState(); }
class _ArchiveScreenState extends State<ArchiveScreen> {
  List<DateTime> days = []; DateTime selected = DateTime.now();
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async { final d = await AppDatabase.instance.archiveDays(); if (mounted) setState(() => days = d); }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Arşiv'), actions: [IconButton(tooltip: 'Çöp Kutusu', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TrashScreen())), icon: const Icon(Icons.delete_sweep_outlined))]), body: Column(children: [Padding(padding: const EdgeInsets.all(16), child: Row(children: [Expanded(child: Text('Geçmiş günlük raporlar', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold))), OutlinedButton.icon(onPressed: () async { final d = await showDatePicker(context: context, initialDate: selected, firstDate: DateTime(2020), lastDate: DateTime.now()); if (d != null) setState(() => selected = d); }, icon: const Icon(Icons.calendar_month), label: Text(shortDate(selected)))])), Expanded(child: days.isEmpty ? const Center(child: Text('Henüz arşiv kaydı yok.')) : ListView.builder(itemCount: days.length, itemBuilder: (ctx, i) { final d = days[i]; return Card(color: Colors.white, margin: const EdgeInsets.fromLTRB(16, 0, 16, 9), child: ListTile(leading: const Icon(Icons.calendar_today, color: Color(0xFF536A91)), title: Text(dateText(d), style: const TextStyle(fontWeight: FontWeight.w700)), trailing: Wrap(spacing: 4, children: [TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ArchiveDetailScreen(day: d))), child: const Text('Detay')), TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReportPreviewScreen(day: d))), child: const Text('Özet'))]))); }))]));
}

class ArchiveDetailScreen extends StatelessWidget {
  final DateTime day; const ArchiveDetailScreen({super.key, required this.day});
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(dateText(day))), body: FutureBuilder<Map<String,List<WorkRecord>>>(future: AppDatabase.instance.snapshot(day), builder: (ctx, snap) { if (!snap.hasData) return const Center(child: CircularProgressIndicator()); final data = snap.data!; return ListView(padding: const EdgeInsets.all(16), children: [for (final entry in [('Açık Arızalar', data['fault']!), ('Tamamlanan İşler', data['completed']!), ('Bekleyen İşler', data['pending']!), ('Tamamlanan Kişisel Notlar', data['notes'] ?? <WorkRecord>[])]) _reportSection(entry.$1, entry.$2)]); }));
}

class TrashScreen extends StatefulWidget { const TrashScreen({super.key}); @override State<TrashScreen> createState() => _TrashScreenState(); }
class _TrashScreenState extends State<TrashScreen> {
  List<WorkRecord> items = []; @override void initState(){super.initState();_load();}
  Future<void> _load() async { final v = await AppDatabase.instance.current(trash: true); if(mounted)setState(()=>items=v); }
  Future<void> _confirmDelete(WorkRecord r) async { final yes = await showDialog<bool>(context: context, builder: (ctx)=>AlertDialog(title: const Text('Kalıcı olarak silinsin mi?'), content: Text('“${r.title}” kaydı geri getirilemez.'), actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Vazgeç')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Kalıcı sil'))])); if(yes==true){await AppDatabase.instance.permanentlyDelete(r.id!);_load();} }
  @override Widget build(BuildContext context)=>Scaffold(appBar: AppBar(title: const Text('Çöp Kutusu'), actions:[TextButton(onPressed: items.isEmpty ? null : () async {final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Çöp kutusu boşaltılsın mı?'),content:const Text('Bu işlem tüm kayıtları kalıcı olarak siler.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Vazgeç')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Boşalt'))]));if(yes==true){await AppDatabase.instance.emptyTrash();_load();}},child:const Text('Boşalt'))]),body: items.isEmpty?const Center(child:Text('Çöp kutusu boş.')):ListView.builder(itemCount:items.length,itemBuilder:(ctx,i){final r=items[i];return Card(color:Colors.white,child:ListTile(title:Text(r.title),subtitle:Text('${r.type=='fault'?'Arıza':'Bekleyen iş'} • ${shortDate(r.createdAt)}'),trailing:PopupMenuButton<String>(onSelected:(v)async{if(v=='restore'){await AppDatabase.instance.restore(r);_load();}else{_confirmDelete(r);}},itemBuilder:(_)=>const [PopupMenuItem(value:'restore',child:Text('Geri yükle')),PopupMenuItem(value:'delete',child:Text('Kalıcı olarak sil'))]))); }));
}

class ReportPreviewScreen extends StatefulWidget { final DateTime day; const ReportPreviewScreen({super.key,required this.day}); @override State<ReportPreviewScreen> createState()=>_ReportPreviewScreenState(); }
class _ReportPreviewScreenState extends State<ReportPreviewScreen> {
  final GlobalKey key = GlobalKey();
  bool sharing = false;

  Future<void> _share() async {
    setState(() => sharing = true);
    try {
      final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw Exception('PNG verisi oluşturulamadı.');
      final bytes = data.buffer.asUint8List();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/atolye_rapor_${DateFormat('yyyyMMdd').format(widget.day)}.png');
      await file.writeAsBytes(bytes);
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Atölye Günlük Raporu - ${dateText(widget.day)}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Görsel oluşturulamadı: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rapor ön izlemesi'),
        actions: [
          IconButton(
            onPressed: () => setState(() {}),
            icon: const Icon(Icons.refresh),
            tooltip: 'Yenile',
          ),
        ],
      ),
      body: FutureBuilder<Map<String, List<WorkRecord>>>(
        future: AppDatabase.instance.snapshot(widget.day, refresh: true),
        builder: (ctx, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final d = snap.data!;
          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(14),
                  child: Center(
                    child: RepaintBoundary(
                      key: key,
                      child: Container(
                        width: 390,
                        color: const Color(0xFFF4F6FA),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _reportSection('AÇIK ARIZALAR', d['fault']!),
                            _reportSection('TAMAMLANAN İŞLER', d['completed']!),
                            _reportSection('BEKLEYEN İŞLER', d['pending']!),
                            Align(alignment: Alignment.centerRight, child: Padding(padding: const EdgeInsets.only(top: 3, right: 3), child: Text(shortDate(widget.day), style: const TextStyle(fontSize: 9, color: Colors.grey)))),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: sharing ? null : _share,
                    icon: const Icon(Icons.share),
                    label: Text(sharing ? 'Hazırlanıyor...' : 'Paylaş'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

Widget _reportSection(String title, List<WorkRecord> items) {
  final isFault = title.toLowerCase().contains('arıza');
  final color = isFault ? const Color(0xFFB94B42) : title.toLowerCase().contains('tamamlanan') ? const Color(0xFF26845B) : const Color(0xFFB47B22);
  return Container(
    margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(13), border: Border.all(color: color.withValues(alpha: .18))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(isFault ? Icons.warning_amber_rounded : title.toLowerCase().contains('tamamlanan') ? Icons.task_alt : Icons.pending_actions, color: color, size: 18), const SizedBox(width: 7), Expanded(child: Text(title, style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: 13))), Text('${items.length}', style: TextStyle(fontWeight: FontWeight.w900, color: color, fontSize: 18))]),
      const Divider(height: 18),
      if (items.isEmpty) const Text('Kayıt bulunmuyor.', style: TextStyle(color: Colors.blueGrey, fontSize: 12))
      else for (final r in items) Padding(padding: const EdgeInsets.only(bottom: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (isFault) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                flex: 5,
                child: Text(
                  r.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: Color(0xFF202B3A),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 4,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (r.location.isNotEmpty)
                      Flexible(
                        child: Text(
                          r.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 9,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    if (r.location.isNotEmpty) const SizedBox(width: 5),
                    Text(
                      shortDate(r.createdAt),
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 9,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(r.description, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, color: Color(0xFF39485C))),
        ] else ...[
          Text(r.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
          if (r.description.isNotEmpty) Text(r.description, style: const TextStyle(fontSize: 10.5)),
        ],
      ])),
    ]),
  );
}

class InfoScreen extends StatefulWidget { final String title; final IconData icon; const InfoScreen({super.key,required this.title,required this.icon}); @override State<InfoScreen> createState()=>_InfoScreenState(); }
class _InfoScreenState extends State<InfoScreen> {
  List<WorkRecord> items=[];
  @override void initState(){super.initState();_load();}
  Future<void> _load() async { final x=await AppDatabase.instance.current(type:'note'); if(mounted)setState(()=>items=x); }
  Future<String?> _choosePhoto() async {
    final source = await showModalBottomSheet<ImageSource>(context: context, builder: (ctx)=>SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children:[
      ListTile(leading: const Icon(Icons.camera_alt), title: const Text('Kameradan çek'), onTap: ()=>Navigator.pop(ctx,ImageSource.camera)),
      ListTile(leading: const Icon(Icons.photo_library), title: const Text('Galeriden yükle'), onTap: ()=>Navigator.pop(ctx,ImageSource.gallery)),
    ])));
    if(source==null)return null;
    final x=await ImagePicker().pickImage(source:source,imageQuality:80);
    return x?.path;
  }
  void _showPhoto(String path) { showDialog(context:context,builder:(ctx)=>Dialog(insetPadding:const EdgeInsets.all(12),child:InteractiveViewer(minScale:.5,maxScale:5,child:Image.file(File(path),fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Padding(padding:EdgeInsets.all(24),child:Text('Fotoğraf açılamadı.')))))); }
  Future<void> _edit([WorkRecord? r]) async {
    final c=TextEditingController(text:r?.description??''); String? photo=r?.photoPath;
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(title:Text(r==null?'Yeni not':'Notu düzenle'),content:SizedBox(height:MediaQuery.of(context).size.height*.65,width:420,child:Column(children:[Expanded(child:TextField(controller:c,expands:true,minLines:null,maxLines:null,textAlignVertical:TextAlignVertical.top,decoration:const InputDecoration(labelText:'Not',border:OutlineInputBorder(),alignLabelWithHint:true))),const SizedBox(height:10),Row(children:[OutlinedButton.icon(onPressed:()async{final x=await _choosePhoto();if(x!=null)refresh(()=>photo=x);},icon:const Icon(Icons.add_a_photo),label:const Text('Fotoğraf ekle')),if(photo!=null)const Padding(padding:EdgeInsets.only(left:8),child:Icon(Icons.image,color:Colors.green))]),if(photo!=null)Padding(padding:const EdgeInsets.only(top:8),child:GestureDetector(onTap:()=>_showPhoto(photo!),child:ClipRRect(borderRadius:BorderRadius.circular(8),child:Image.file(File(photo!),height:90,fit:BoxFit.cover))))])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Vazgeç')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Kaydet'))])));
    if(ok!=true||c.text.trim().isEmpty)return;
    if(r==null){await AppDatabase.instance.add(WorkRecord(type:'note',title:'Kişisel not',description:c.text.trim(),createdAt:DateTime.now(),photoPath:photo));}else{await AppDatabase.instance.update(r.copyWith(description:c.text.trim(),photoPath:photo));}
    _load();
  }
  Future<void> _menu(WorkRecord r) async {final v=await showModalBottomSheet<String>(context:context,builder:(ctx)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[ListTile(leading:const Icon(Icons.edit),title:const Text('Düzenle'),onTap:()=>Navigator.pop(ctx,'edit')),ListTile(leading:const Icon(Icons.check_circle,color:Colors.green),title:const Text('Tamamlandı'),onTap:()=>Navigator.pop(ctx,'done')),ListTile(leading:const Icon(Icons.delete,color:Colors.red),title:const Text('Sil'),onTap:()=>Navigator.pop(ctx,'delete'))])));if(v=='edit')await _edit(r);if(v=='done')await AppDatabase.instance.complete(r);if(v=='delete')await AppDatabase.instance.softDelete(r);_load();}
  void _openNote(WorkRecord r) { showDialog(context:context,builder:(ctx)=>AlertDialog(title:const Text('Kişisel Not'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[Text(r.description),if(r.photoPath!=null)Padding(padding:const EdgeInsets.only(top:12),child:GestureDetector(onTap:()=>_showPhoto(r.photoPath!),child:ClipRRect(borderRadius:BorderRadius.circular(8),child:Image.file(File(r.photoPath!),width:280,fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Text('Fotoğraf açılamadı.')))))])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Kapat'))])); }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(widget.title)),floatingActionButton:FloatingActionButton.extended(onPressed:()=>_edit(),icon:const Icon(Icons.add),label:const Text('Not ekle')),body:Column(children:[const Padding(padding:EdgeInsets.fromLTRB(16,8,16,4),child:Align(alignment:Alignment.centerLeft,child:Text('Rapora yansımayacak notlar',style:TextStyle(color:Colors.blueGrey,fontSize:13)))),Expanded(child:items.isEmpty?const Center(child:Text('Henüz not yok.')):ListView.builder(itemCount:items.length,itemBuilder:(ctx,i){final r=items[i];return Card(color:Colors.white,margin:const EdgeInsets.fromLTRB(12,4,12,5),child:ListTile(onTap:()=>_openNote(r),onLongPress:()=>_menu(r),leading:r.photoPath==null?const Icon(Icons.sticky_note_2_outlined):GestureDetector(onTap:()=>_showPhoto(r.photoPath!),child:ClipRRect(borderRadius:BorderRadius.circular(6),child:Image.file(File(r.photoPath!),width:48,height:48,fit:BoxFit.cover,errorBuilder:(_,__,___)=>const Icon(Icons.image_outlined)))),title:Text(r.description,maxLines:3,overflow:TextOverflow.ellipsis),trailing:const Icon(Icons.more_horiz)));}))]));
}
