import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ui.dart';

const _accent = Color(0xFF22D3EE);

void main() => runApp(const SanadApp());

class SanadApp extends StatelessWidget {
  const SanadApp({super.key});
  @override
  Widget build(BuildContext context) =>
      MaterialApp(debugShowCheckedModeBanner: false, theme: appTheme(_accent), home: const Home());
}

class Doc {
  Doc(this.name, this.date);
  String name;
  String date;
  Map<String, dynamic> toJson() => {'n': name, 'd': date};
  static Doc from(Map<String, dynamic> j) => Doc(j['n'] as String, j['d'] as String);
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool ar = false;
  List<Doc> docs = [];
  S get s => S(ar);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('sanad.docs');
    setState(() {
      ar = p.getBool('sanad.ar') ?? false;
      docs = raw == null
          ? <Doc>[]
          : (jsonDecode(raw) as List).map((e) => Doc.from(e as Map<String, dynamic>)).toList();
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('sanad.docs', jsonEncode(docs.map((d) => d.toJson()).toList()));
  }

  int _days(String day) {
    final d = DateTime.tryParse(day);
    if (d == null) return 9999;
    final now = DateTime.now();
    return d.difference(DateTime(now.year, now.month, now.day)).inDays;
  }

  Future<void> _add() async {
    final name = TextEditingController();
    DateTime when = DateTime.now().add(const Duration(days: 365));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => Directionality(
          textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
          child: AlertDialog(
            backgroundColor: const Color(0xFF11141F),
            title: Text(s.t('New document', 'مستند جديد')),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                  controller: name,
                  decoration: InputDecoration(labelText: s.t('What is it', 'إيه هو'))),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: Text(s.t('Expires', 'ينتهي في'))),
                TextButton(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: when,
                      firstDate: DateTime.now().subtract(const Duration(days: 3650)),
                      lastDate: DateTime.now().add(const Duration(days: 3650)),
                    );
                    if (d != null) setD(() => when = d);
                  },
                  child: Text(iso(when)),
                ),
              ]),
            ]),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('Cancel', 'إلغاء'))),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('Add', 'إضافة'))),
            ],
          ),
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    setState(() => docs.add(Doc(name.text.trim(), iso(when))));
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final sorted = [...docs]..sort((a, b) => a.date.compareTo(b.date));
    final expired = sorted.where((d) => _days(d.date) < 0).length;
    final soon = sorted.where((d) {
      final n = _days(d.date);
      return n >= 0 && n <= 60;
    }).length;
    return Screen(
      title: 'SANAD',
      accent: _accent,
      ar: ar,
      onLang: () {
        setState(() => ar = !ar);
        SharedPreferences.getInstance().then((p) => p.setBool('sanad.ar', ar));
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          Text(s.t('Nothing expires on you.', 'مفيش ورقة تنتهي وأنت مش واخد بالك.'),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, height: 1.15)),
          const SizedBox(height: 6),
          Text(
              s.t('The passport, the licence, the insurance, the ID. Add the date once and the app counts down.',
                  'الباسبور والرخصة والتأمين والبطاقة. سجّل التاريخ مرة والتطبيق يعدّ الأيام.'),
              style: const TextStyle(color: Color(0xFF9AA3B8), height: 1.5)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _stat(s.t('Documents', 'المستندات'), '${docs.length}', Colors.white)),
            const SizedBox(width: 10),
            Expanded(child: _stat(s.t('Within 60 days', 'خلال ٦٠ يوم'), '$soon', _accent)),
            const SizedBox(width: 10),
            Expanded(child: _stat(s.t('Expired', 'منتهي'), '$expired', const Color(0xFFF87171))),
          ]),
          const SizedBox(height: 16),
          Solid(label: s.t('Add a document', 'ضيف مستند'), accent: _accent, icon: Icons.add, onTap: _add),
          const SizedBox(height: 20),
          if (sorted.isEmpty)
            Panel(
                child: Text(s.t('Nothing added yet.', 'مفيش حاجة مضافة لسه.'),
                    style: const TextStyle(color: Color(0xFF9AA3B8)))),
          ...sorted.map((d) {
            final n = _days(d.date);
            final color =
                n < 0 ? const Color(0xFFF87171) : (n <= 60 ? const Color(0xFFFBBF24) : _accent);
            final label = n < 0
                ? s.t('expired ${-n} days ago', 'انتهى من ${-n} يوم')
                : s.t('$n days left', 'فاضل $n يوم');
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(
                pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(children: [
                  Container(
                      width: 6,
                      height: 40,
                      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(d.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      const SizedBox(height: 4),
                      Text('${d.date} · $label',
                          style: TextStyle(color: color.withOpacity(0.9), fontSize: 12)),
                    ]),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFF6E778C)),
                    onPressed: () {
                      setState(() => docs.remove(d));
                      _save();
                    },
                  ),
                ]),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, Color color) => Panel(
        pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, maxLines: 2, style: const TextStyle(fontSize: 10, color: Color(0xFF8C96AE), height: 1.3)),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
        ]),
      );
}
