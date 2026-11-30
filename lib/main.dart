import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shamsi_date/shamsi_date.dart' as shamsi;
import 'dart:convert';

const green = Color(0xFF168B72);
const bg = Color(0xFFF4F7F6);

void main() => runApp(const TarazApp());

class TarazApp extends StatefulWidget {
  const TarazApp({super.key});
  @override
  State<TarazApp> createState() => _TarazAppState();
}

class _TarazAppState extends State<TarazApp> {
  bool dark = false;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'تراز | مدیریت مالی',
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: green, brightness: dark ? Brightness.dark : Brightness.light),
      scaffoldBackgroundColor: dark ? const Color(0xFF101A1F) : bg,
      fontFamily: 'Roboto',
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
    ),
    builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
    home: FinanceHome(dark: dark, onDarkChanged: (v) => setState(() => dark = v)),
  );
}

class Entry {
  Entry(this.id, this.title, this.amount, this.category, this.income, this.date);
  final String id, title, category;
  final int amount;
  final bool income;
  final DateTime date;
  Map<String, dynamic> toMap() => {'id': id, 'title': title, 'amount': amount, 'category': category, 'income': income, 'date': date.toIso8601String()};
  factory Entry.fromMap(Map<String, dynamic> m) => Entry(m['id'], m['title'], m['amount'], m['category'], m['income'], DateTime.parse(m['date']));
}

class FinanceHome extends StatefulWidget {
  const FinanceHome({super.key, required this.dark, required this.onDarkChanged});
  final bool dark;
  final ValueChanged<bool> onDarkChanged;
  @override
  State<FinanceHome> createState() => _FinanceHomeState();
}

class _FinanceHomeState extends State<FinanceHome> {
  int tab = 0;
  bool loading = true;
  List<Entry> entries = [];

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('taraz_entries');
    if (raw != null) {
      try { entries = (jsonDecode(raw) as List).map((e) => Entry.fromMap(e)).toList(); } catch (_) { entries = []; }
    } else {
      final now = DateTime.now();
      entries = [
        Entry('1', 'حقوق ماهانه', 42000000, 'حقوق', true, now),
        Entry('2', 'خرید روزانه', 1850000, 'خرید', false, now.subtract(const Duration(hours: 4))),
        Entry('3', 'قبض اینترنت', 420000, 'قبوض', false, now.subtract(const Duration(days: 1))),
        Entry('4', 'درآمد پروژه', 6500000, 'درآمد جانبی', true, now.subtract(const Duration(days: 2))),
      ];
    }
    if (mounted) setState(() => loading = false);
    save();
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('taraz_entries', jsonEncode(entries.map((e) => e.toMap()).toList()));
  }

  int get income => entries.where((e) => e.income).fold(0, (a, e) => a + e.amount);
  int get expense => entries.where((e) => !e.income).fold(0, (a, e) => a + e.amount);
  String fmt(int n) => NumberFormat('#,###', 'en_US').format(n).replaceAllMapped(RegExp(r'\d'), (m) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(m[0]!)]);
  String date(DateTime d) { final j = shamsi.Jalali.fromDateTime(d); return fmt(j.year) + '/' + fmt(j.month).padLeft(2, '۰') + '/' + fmt(j.day).padLeft(2, '۰'); }

  Future<void> addEntry({Entry? existing}) async {
    final title = TextEditingController(text: existing?.title ?? '');
    final amount = TextEditingController(text: existing?.amount.toString() ?? '');
    bool isIncome = existing?.income ?? false;
    String category = existing?.category ?? 'خرید';
    final result = await showModalBottomSheet<Entry>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, refresh) => Padding(
        padding: EdgeInsets.fromLTRB(22, 24, 22, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('ثبت تراکنش جدید', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 18),
          SegmentedButton<bool>(
            segments: const [ButtonSegment(value: false, label: Text('هزینه')), ButtonSegment(value: true, label: Text('درآمد'))],
            selected: {isIncome},
            onSelectionChanged: (v) => refresh(() { isIncome = v.first; category = isIncome ? 'حقوق' : 'خرید'; }),
          ),
          const SizedBox(height: 12),
          TextField(controller: title, decoration: const InputDecoration(labelText: 'عنوان تراکنش', prefixIcon: Icon(Icons.edit_note))),
          const SizedBox(height: 10),
          TextField(controller: amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'مبلغ به تومان', prefixIcon: Icon(Icons.payments_outlined))),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: category,
            decoration: const InputDecoration(labelText: 'دسته‌بندی'),
            items: (isIncome ? ['حقوق', 'درآمد جانبی', 'هدیه', 'سایر درآمد'] : ['خرید', 'قبوض', 'حمل‌ونقل', 'خوراک', 'سلامت', 'تفریح', 'سایر هزینه‌ها']).map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (v) => refresh(() => category = v!),
          ),
          const SizedBox(height: 18),
          SizedBox(width: double.infinity, child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: green, padding: const EdgeInsets.all(15)),
            onPressed: () {
              final n = int.tryParse(amount.text.replaceAll(',', ''));
              if (title.text.trim().isEmpty || n == null || n <= 0) return;
              Navigator.pop(ctx, Entry(existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(), title.text.trim(), n, category, isIncome, existing?.date ?? DateTime.now()));
            },
            child: const Text('ذخیره تراکنش'),
          )),
        ]),
      )),
    );
    title.dispose(); amount.dispose();
    if (result != null) { setState(() { entries.removeWhere((e) => e.id == result.id); entries.insert(0, result); }); save(); }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [homePage(), listPage(), reportsPage(), settingsPage()];
    return Scaffold(
      body: SafeArea(child: loading ? const Center(child: CircularProgressIndicator()) : IndexedStack(index: tab, children: pages)),
      floatingActionButton: tab < 2 ? FloatingActionButton.extended(
        onPressed: addEntry, backgroundColor: green, foregroundColor: Colors.white,
        icon: const Icon(Icons.add), label: const Text('ثبت تراکنش'),
      ) : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), label: 'خانه'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'تراکنش‌ها'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), label: 'گزارش‌ها'),
          NavigationDestination(icon: Icon(Icons.tune), label: 'تنظیمات'),
        ],
      ),
    );
  }

  Widget header(String title, String subtitle) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
      const SizedBox(height: 5),
      Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 12)),
    ]),
  );

  Widget homePage() => ListView(padding: const EdgeInsets.only(bottom: 100), children: [
    header('سلام، خوش آمدید', 'مدیریت هوشمند دخل‌وخرج شما'),
    Container(
      margin: const EdgeInsets.symmetric(horizontal: 18),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF176B5B), Color(0xFF15977A)], begin: Alignment.topRight, end: Alignment.bottomLeft),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [BoxShadow(color: green.withOpacity(.2), blurRadius: 22, offset: const Offset(0, 9))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [Icon(Icons.account_balance_wallet_outlined, color: Colors.white70), SizedBox(width: 8), Text('موجودی کل', style: TextStyle(color: Colors.white70))]),
        const SizedBox(height: 12),
        Text(fmt(income - expense) + ' تومان', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
        const SizedBox(height: 22),
        Row(children: [
          Expanded(child: metric('درآمد', income, Icons.south_west, Colors.white)),
          Container(width: 1, height: 38, color: Colors.white30),
          Expanded(child: metric('هزینه', expense, Icons.north_east, Colors.white)),
        ]),
      ]),
    ),
    Padding(padding: const EdgeInsets.fromLTRB(20, 24, 20, 12), child: Row(children: [
      const Text('نمای کلی', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
      const Spacer(), Text('همه تراکنش‌ها', style: TextStyle(color: green, fontSize: 12, fontWeight: FontWeight.w700)),
    ])),
    Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: Row(children: [
      Expanded(child: statCard('کل درآمد', income, Icons.trending_up, green)),
      const SizedBox(width: 10),
      Expanded(child: statCard('کل هزینه', expense, Icons.trending_down, const Color(0xFFE18A4B))),
    ])),
    Padding(padding: const EdgeInsets.fromLTRB(20, 24, 20, 8), child: const Text('تراکنش‌های اخیر', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900))),
    ...entries.take(4).map(tile),
  ]);

  Widget metric(String label, int value, IconData icon, Color color) => Row(children: [
    Icon(icon, color: color, size: 18), const SizedBox(width: 7),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(color: color.withOpacity(.75), fontSize: 11)),
      Text(fmt(value), style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 13), overflow: TextOverflow.ellipsis),
    ])),
  ]);

  Widget statCard(String title, int value, IconData icon, Color color) => Card(child: Padding(
    padding: const EdgeInsets.all(15),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      CircleAvatar(radius: 17, backgroundColor: color.withOpacity(.12), child: Icon(icon, color: color, size: 18)),
      const SizedBox(height: 12),
      Text(title, style: const TextStyle(color: Colors.grey, fontSize: 11)),
      const SizedBox(height: 5),
      Text(fmt(value), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
      const Text('تومان', style: TextStyle(color: Colors.grey, fontSize: 10)),
    ]),
  ));

  Widget listPage() => Column(children: [
    header('تراکنش‌ها', 'فهرست دریافت‌ها و پرداخت‌های شما'),
    Expanded(child: entries.isEmpty
      ? const Center(child: Text('هنوز تراکنشی ثبت نشده است'))
      : ListView(padding: const EdgeInsets.only(bottom: 90), children: entries.map(tile).toList())),
  ]);

  Widget tile(Entry e) {
    final color = e.income ? green : const Color(0xFFE18A4B);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: color.withOpacity(.12), child: Icon(e.income ? Icons.south_west : Icons.north_east, color: color)),
        title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
        subtitle: Text(e.category + ' • ' + date(e.date), style: const TextStyle(fontSize: 10, color: Colors.grey)),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Text((e.income ? '+' : '−') + fmt(e.amount), style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 12)),
          PopupMenuButton<String>(onSelected: (v) { if (v == 'edit') addEntry(existing: e); if (v == 'delete') { setState(() => entries.removeWhere((x) => x.id == e.id)); save(); } }, itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('ویرایش')), PopupMenuItem(value: 'delete', child: Text('حذف'))]),
        ]),
      ),
    );
  }

  Widget reportsPage() => ListView(children: [
    header('گزارش‌های مالی', 'مروری بر وضعیت درآمد و هزینه'),
    Card(margin: const EdgeInsets.symmetric(horizontal: 18), child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('مقایسه درآمد و هزینه', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
      const SizedBox(height: 22),
      reportBar('درآمد', income, green),
      const SizedBox(height: 18),
      reportBar('هزینه', expense, const Color(0xFFE18A4B)),
      const Divider(height: 30),
      Text('مانده حساب: ' + fmt(income - expense) + ' تومان', style: const TextStyle(fontWeight: FontWeight.w900)),
    ]))),
  ]);

  Widget reportBar(String label, int value, Color color) {
    final max = income > expense ? income : expense;
    final fraction = max == 0 ? 0.0 : value / max;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Text(label), const Spacer(), Text(fmt(value) + ' تومان', style: const TextStyle(fontWeight: FontWeight.w800))]),
      const SizedBox(height: 8),
      ClipRRect(borderRadius: BorderRadius.circular(20), child: LinearProgressIndicator(value: fraction, minHeight: 11, color: color, backgroundColor: color.withOpacity(.12))),
    ]);
  }

  Widget settingsPage() => ListView(children: [
    header('تنظیمات', 'شخصی‌سازی تجربه کاربری تراز'),
    Card(margin: const EdgeInsets.symmetric(horizontal: 18), child: Column(children: [
      SwitchListTile(
        value: widget.dark, onChanged: widget.onDarkChanged,
        secondary: const CircleAvatar(backgroundColor: Color(0xFFE7F4EF), child: Icon(Icons.dark_mode_outlined, color: green)),
        title: const Text('حالت تیره', style: TextStyle(fontWeight: FontWeight.w800)),
        subtitle: const Text('تغییر ظاهر برنامه', style: TextStyle(fontSize: 11)),
      ),
      const Divider(height: 1, indent: 18, endIndent: 18),
      const ListTile(
        leading: CircleAvatar(backgroundColor: Color(0xFFE7F4EF), child: Icon(Icons.lock_outline, color: green)),
        title: Text('حریم خصوصی', style: TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text('اطلاعات روی دستگاه شما ذخیره می‌شود', style: TextStyle(fontSize: 11)),
      ),
      const Divider(height: 1, indent: 18, endIndent: 18),
      const ListTile(
        leading: CircleAvatar(backgroundColor: Color(0xFFE7F4EF), child: Icon(Icons.info_outline, color: green)),
        title: Text('درباره تراز', style: TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text('نسخه ۱.۰.۰', style: TextStyle(fontSize: 11)),
      ),
    ])),
  ]);
}
