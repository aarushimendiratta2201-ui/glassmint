// Glassmint · Frutiger Zen student finance dashboard (Flutter, no extra packages)
// Usage: flutter create glassmint && replace lib/main.dart with this file && flutter run
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';

const blue = Color(0xFF3A7CA5), green = Color(0xFF2A5A44), leaf = Color(0xFF88B04B), amber = Color(0xFFC98A3B);
const names = {'housing': 'Housing / Rent', 'groceries': 'Groceries', 'dining': 'Dining & Coffee', 'books': 'Books & Materials', 'phone': 'Phone & Utilities', 'transit': 'Transit', 'fun': 'Fun & Entertainment', 'health': 'Health & Pharmacy', 'clothing': 'Clothing', 'subs': 'Subscriptions', 'personal': 'Personal Care', 'gifts': 'Gifts & Giving', 'other': 'Other'};
const fix = {'housing': 'rent', 'books': 'books', 'phone': 'phone'}; // fixed buckets: purchases draw from the reserved amount
const pcts = {'groceries': .2, 'dining': .25, 'transit': .1, 'fun': .15, 'health': .05, 'clothing': .05, 'subs': .05, 'personal': .05, 'gifts': .03, 'other': .07};

String m(double v) {
  final s = v.round().abs().toString(), b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return '${v < 0 ? '-' : ''}\$$b';
}

DateTime today() { final n = DateTime.now(); return DateTime(n.year, n.month, n.day); }
DateTime ago(int k) { final t = today(); return DateTime(t.year, t.month, t.day - k); }

class Tx {
  final DateTime d; final String n, c; final double a; final bool coffee;
  Tx(this.d, this.n, this.c, this.a, [this.coffee = false]);
}

/// App state: all budget math lives here.
class Budget extends ChangeNotifier {
  String period = 'Semester';
  double income = 6000, spentBase = 450;
  late DateTime start, end;
  Map<String, double> fixed = {'rent': 2400, 'books': 350, 'phone': 320, 'savings': 600};
  late Map<String, double> cats;
  bool applied = false; double? delta;
  late List<Tx> tx;

  Budget() {
    setPeriod('Semester');
    cats = initCats();
    tx = [
      for (var k = 0; k < 7; k++) Tx(ago(k), 'Coffee', 'dining', 6, true),
      Tx(ago(1), 'Lunch', 'dining', 12), Tx(ago(4), 'Lunch', 'dining', 12),
      Tx(ago(3), 'Rideshare', 'transit', 14), Tx(ago(5), 'Movie night', 'fun', 15), Tx(ago(2), 'Notebooks', 'books', 22),
      Tx(ago(20), 'Rent payment', 'housing', 1200), Tx(ago(6), 'Groceries', 'groceries', 54), Tx(ago(2), 'Groceries', 'groceries', 38),
    ];
  }

  void set(VoidCallback f) { f(); notifyListeners(); }

  void setPeriod(String p) {
    period = p; final t = today();
    if (p == 'Monthly') { start = DateTime(t.year, t.month, 1); end = DateTime(t.year, t.month + 1, 0); }
    else if (t.month >= 8) { start = DateTime(t.year, 8, 24); end = DateTime(t.year, 12, 18); }
    else { start = DateTime(t.year, 1, 12); end = DateTime(t.year, 5, 8); }
    notifyListeners();
  }

  Map<String, double> initCats() => {for (final k in pcts.keys) k: (flex * pcts[k]!).roundToDouble()};

  int get n => end.difference(start).inDays + 1;
  int get el => math.max(1, math.min(n, today().difference(start).inDays + 1));
  int get left => n - el + 1;
  double get fixedT => fixed.values.fold<double>(0, (a, b) => a + b);
  double get flex => income - fixedT;
  double get spent => spentBase + tx.where((t) => !fix.containsKey(t.c)).fold<double>(0, (a, t) => a + t.a);
  double get pool => flex - spent;
  double get daily => math.max(pool, 0) / left;
  double get weekly => daily * math.min(7, left);

  double catSpent(String c, {bool week = false}) => tx
      .where((t) => t.c == c && (!week || today().difference(t.d).inDays < 7))
      .fold<double>(0, (a, t) => a + t.a);
  double get weekBudget => cats['dining']! / (n / 7);
  bool get hot => catSpent('dining', week: true) > 1.15 * weekBudget;
  double get over => math.max(0, (catSpent('dining', week: true) - weekBudget) * left / 7);
  double get cut => math.max(0, (cats['dining']! - catSpent('dining')) / left);
  double get coffee7 => tx.where((t) => t.coffee && today().difference(t.d).inDays < 7).fold<double>(0, (a, t) => a + t.a);

  void add(String nm, String c, double a, {bool coffee = false}) {
    final b = daily; tx.add(Tx(today(), nm, c, a, coffee)); applied = false; delta = daily - b; notifyListeners();
  }

  void rebalance(bool fromFun) {
    final b = daily;
    if (fromFun) { cats['fun'] = cats['fun']! - 25; } else { fixed['savings'] = fixed['savings']! - 25; }
    cats['dining'] = cats['dining']! + 25; applied = true; delta = daily - b; notifyListeners();
  }

  void launch() { cats = initCats(); applied = false; delta = null; notifyListeners(); }
}

final model = Budget();

void main() => runApp(const GlassmintApp());

class GlassmintApp extends StatelessWidget {
  const GlassmintApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Glassmint', debugShowCheckedModeBanner: false,
        theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: green), fontFamily: 'Roboto'),
        home: const Home(),
      );
}

class Glass extends StatelessWidget {
  final Widget child;
  const Glass({super.key, required this.child});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white.withOpacity(.85), Colors.white.withOpacity(.5)]),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white.withOpacity(.9), width: 1.5),
            ),
            child: child,
          ),
        ),
      );
}

const note = TextStyle(color: Color(0xFF5D7A72), fontSize: 13);
const h2 = TextStyle(color: green, fontWeight: FontWeight.w700, fontSize: 16);
final btnStyle = FilledButton.styleFrom(backgroundColor: green, shape: const StadiumBorder(), padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14));

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFDCEFF7), Color(0xFFE8F3DF)]),
          ),
          child: Stack(children: [
            Positioned.fill(child: CustomPaint(painter: SkyPainter())),
            SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Row(children: [
                  const Icon(Icons.eco, color: leaf), const SizedBox(width: 8),
                  const Text('Glassmint', style: TextStyle(color: green, fontWeight: FontWeight.w700, fontSize: 20)),
                  const Spacer(),
                  SegmentedButton<int>(
                    segments: const [ButtonSegment(value: 0, label: Text('Survey')), ButtonSegment(value: 1, label: Text('Dashboard'))],
                    selected: {tab}, showSelectedIcon: false,
                    onSelectionChanged: (s) => setState(() => tab = s.first),
                  ),
                ]),
              ),
              Expanded(child: tab == 0 ? Survey(onLaunch: () { model.launch(); setState(() => tab = 1); }) : const Dashboard()),
            ]),
          ),
          ]),
        ),
      );
}

/// ---------- Onboarding survey ----------
class Survey extends StatefulWidget {
  final VoidCallback onLaunch;
  const Survey({super.key, required this.onLaunch});
  @override
  State<Survey> createState() => _SurveyState();
}

class _SurveyState extends State<Survey> {
  int step = 1;

  Widget num(String l, double v, void Function(double) f) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: TextFormField(
          initialValue: v.round().toString(), keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: l, prefixText: '\$ ', filled: true, fillColor: Colors.white.withOpacity(.7),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          ),
          onChanged: (s) => model.set(() => f(double.tryParse(s) ?? 0)),
        ),
      );

  Widget date(String l, DateTime d, void Function(DateTime) f) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: OutlinedButton(
          onPressed: () async {
            final p = await showDatePicker(context: context, initialDate: d, firstDate: DateTime(2020), lastDate: DateTime(2035));
            if (p != null) model.set(() => f(p));
          },
          child: Text('$l: ${d.month}/${d.day}/${d.year}'),
        ),
      );

  Widget row(String a, String b, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(child: Text(a, style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w400))),
          Text(b, style: const TextStyle(fontWeight: FontWeight.w700, color: green)),
        ]),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: model,
        builder: (context, _) {
          final s = model;
          final body = switch (step) {
            1 => [
                const Text('Step 1 · Income & period', style: h2),
                num('Total income / funds', s.income, (v) => s.income = v),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [ButtonSegment(value: 'Monthly', label: Text('Monthly')), ButtonSegment(value: 'Semester', label: Text('Semester'))],
                  selected: {s.period}, onSelectionChanged: (v) => s.setPeriod(v.first),
                ),
                date('Start', s.start, (d) => s.start = d),
                date('End', s.end, (d) => s.end = d),
                num('Already spent so far (flexible)', s.spentBase, (v) => s.spentBase = v),
                const SizedBox(height: 12),
                Text('Day ${s.el} of ${s.n}: budget is spread over the ${s.left} days left, after what you have already spent.', style: note),
              ],
            2 => [
                const Text('Step 2 · Fixed costs (period totals)', style: h2),
                num('Housing / Rent', s.fixed['rent']!, (v) => s.fixed['rent'] = v),
                num('Books & Materials', s.fixed['books']!, (v) => s.fixed['books'] = v),
                num('Phone & Utilities', s.fixed['phone']!, (v) => s.fixed['phone'] = v),
                num('Target Savings', s.fixed['savings']!, (v) => s.fixed['savings'] = v),
              ],
            _ => [
                const Text('Step 3 · Your Auto-Budget', style: h2),
                row('Total income / funds', m(s.income)),
                row('− Fixed costs', m(s.fixedT)),
                row('− Already spent', m(s.spentBase)),
                row('= Flexible spending pool', m(s.income - s.fixedT - s.spentBase), bold: true),
                row('Safe to spend / day (${s.left} days left)', '\$${s.daily.toStringAsFixed(2)}'),
                row('Safe to spend / week', '\$${s.weekly.toStringAsFixed(2)}'),
                if (s.pool < 0) const Text('Your costs exceed your funds. Try lowering the savings target.', style: TextStyle(color: amber)),
              ],
          };
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Glass(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [for (var i = 1; i <= 3; i++) Expanded(child: Container(height: 6, margin: const EdgeInsets.only(right: 6, bottom: 14), decoration: BoxDecoration(color: i <= step ? leaf : green.withOpacity(.12), borderRadius: BorderRadius.circular(9))))]),
                    ...body,
                    const SizedBox(height: 20),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      step > 1 ? OutlinedButton(onPressed: () => setState(() => step--), child: const Text('Back')) : const SizedBox(),
                      step < 3
                          ? GlossButton(style: btnStyle, onPressed: () => setState(() => step++), child: const Text('Next'))
                          : GlossButton(style: btnStyle, onPressed: widget.onLaunch, child: const Text('Save & open dashboard')),
                    ]),
                  ]),
                ),
              ),
            ),
          );
        },
      );
}

/// ---------- Dashboard ----------
class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final nameC = TextEditingController(), amtC = TextEditingController();
  String cat = 'groceries';
  DateTime when = today();

  InputDecoration deco(String l) => InputDecoration(labelText: l, filled: true, fillColor: Colors.white.withOpacity(.7), border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none));

  Future<void> pickDate() async {
    final p = await showDatePicker(context: context, initialDate: when, firstDate: DateTime(2020), lastDate: today());
    if (p != null) setState(() => when = p);
  }

  void logPurchase() {
    final a = double.tryParse(amtC.text.replaceAll(',', ''));
    if (a == null || a <= 0) { toast('Enter an amount first'); return; }
    final nm = nameC.text.trim().isEmpty ? names[cat]! : nameC.text.trim();
    final b = model.daily;
    model.tx.add(Tx(when, nm, cat, a, RegExp('coffee|starbucks|latte', caseSensitive: false).hasMatch(nm)));
    model.applied = false; model.delta = model.daily - b;
    nameC.clear(); amtC.clear(); when = today();
    model.set(() {});
    final left = fix.containsKey(cat) ? ' · ${names[cat]}: ${m(math.max(0.0, model.fixed[fix[cat]!]! - model.catSpent(cat)))} left' : ' · now ${m(model.daily)}/day';
    toast('$nm −\$${a.toStringAsFixed(2)}$left');
  }

  Widget bucket(String k) {
    final fx = fix.containsKey(k), tot = fx ? model.fixed[fix[k]!]! : model.cats[k]!, a = model.catSpent(k), q = tot > 0 ? a / tot : 0.0, left = tot - a;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Flexible(child: Text(names[k]!)),
        Text('${fx ? 'Paid' : 'Spent'} ${m(a)} of ${m(tot)} · ${left >= 0 ? '${m(left)} left' : '${m(-left)} over'}', style: note),
      ]),
      const SizedBox(height: 4),
      LinearProgressIndicator(value: q.clamp(0.0, 1.0), minHeight: 10, borderRadius: BorderRadius.circular(9), backgroundColor: green.withOpacity(.12), color: fx ? blue : (q > .85 ? amber : leaf)),
      const SizedBox(height: 12),
    ]);
  }

  void toast(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s), behavior: SnackBarBehavior.floating, backgroundColor: green, duration: const Duration(seconds: 2)));

  void openRebalance() {
    var fromFun = true;
    showModalBottomSheet(
      context: context, backgroundColor: const Color(0xFFE8F3DF), isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.of(ctx).padding.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Auto-Rebalance Suggestion', style: h2),
            const SizedBox(height: 8),
            const Text('Move \$25 from “Fun & Entertainment” or “Savings” to cover Coffee overspend.'),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: true, label: Text('Fun ${m(model.cats['fun']!)} → ${m(model.cats['fun']! - 25)}')),
                ButtonSegment(value: false, label: Text('Savings ${m(model.fixed['savings']!)} → ${m(model.fixed['savings']! - 25)}')),
              ],
              selected: {fromFun}, onSelectionChanged: (v) => setS(() => fromFun = v.first),
            ),
            const SizedBox(height: 8),
            Text('Dining & Coffee budget: ${m(model.cats['dining']!)} → ${m(model.cats['dining']! + 25)}', style: note),
            const SizedBox(height: 16),
            GlossButton(
              style: btnStyle,
              onPressed: () { model.rebalance(fromFun); Navigator.pop(ctx); toast('Rebalanced: \$25 moved to Dining & Coffee'); },
              child: const Text('Apply Rebalance'),
            ),
          ]),
        ),
      ),
    );
  }

  Widget quick(String label, String nm, String c, double a, {bool coffee = false}) => GlossButton(
        style: btnStyle,
        onPressed: () { model.add(nm, c, a, coffee: coffee); toast('$nm −\$${a.round()} · now ${m(model.daily)}/day'); },
        child: Text(label),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: model,
        builder: (context, _) {
          final s = model;
          final used = math.max(0.0, s.spent / s.flex), time = s.el / s.n;
          final feed = [...s.tx]..sort((a, b) => b.d.compareTo(a.d));

          final hero = Glass(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Day ${s.el} of ${s.n} · ${s.left} days left', style: note),
              const SizedBox(height: 8),
              const Text('Safe to spend', style: h2),
              Wrap(spacing: 28, crossAxisAlignment: WrapCrossAlignment.end, children: [
                Text.rich(TextSpan(text: m(s.daily), style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w700, color: green), children: const [TextSpan(text: ' /day', style: TextStyle(fontSize: 20, color: Color(0xFF5D7A72), fontWeight: FontWeight.w400))])),
                Text.rich(TextSpan(text: m(s.weekly), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: blue), children: const [TextSpan(text: ' /week', style: TextStyle(fontSize: 15, color: Color(0xFF5D7A72), fontWeight: FontWeight.w400))])),
              ]),
              Text('${m(s.pool)} flexible left of ${m(s.flex)}', style: note),
              if (s.delta != null) Text('${s.delta! < 0 ? '▼' : '▲'} \$${s.delta!.abs().toStringAsFixed(2)}/day since your last change', style: note),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final e in {'Rent': 'housing', 'Books': 'books', 'Phone': 'phone'}.entries)
                  Chip(label: Text('${e.key} ${m(s.catSpent(e.value))} paid · ${m(math.max(0.0, s.fixed[fix[e.value]!]! - s.catSpent(e.value)))} left'), backgroundColor: Colors.white.withOpacity(.7), side: BorderSide.none),
                Chip(label: Text('Savings ${m(s.fixed['savings']!)} reserved'), backgroundColor: Colors.white.withOpacity(.7), side: BorderSide.none),
              ]),
              const Text('Fixed costs', style: note),
            ]),
          );

          final ringCard = Glass(
            child: Column(children: [
              const Text('Budget vs. time', style: h2),
              const SizedBox(height: 12),
              SizedBox(width: 160, height: 160, child: CustomPaint(painter: RingPainter(used, time), child: Center(child: Text('${(used * 100).round()}%', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: green))))),
              const SizedBox(height: 8),
              Text('Outer: ${(time * 100).round()}% of days elapsed\nInner: ${(used * 100).round()}% of budget used', textAlign: TextAlign.center, style: note),
            ]),
          );

          final alert = Glass(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Spending alert', style: h2),
              const SizedBox(height: 12),
              if (s.hot) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: amber.withOpacity(.2), borderRadius: BorderRadius.circular(18)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('You’re spending too much on coffee this week (${m(s.coffee7)} spent). You’re on pace to overspend by ${m(s.over)} on Dining & Coffee this period. Cut back to \$${s.cut.toStringAsFixed(2)}/day to land on target.'),
                    const SizedBox(height: 12),
                    GlossButton(style: btnStyle, onPressed: s.applied ? null : openRebalance, child: Text(s.applied ? 'Rebalance applied' : 'View Auto-Rebalance Suggestion')),
                  ]),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: blue.withOpacity(.12), borderRadius: BorderRadius.circular(18)),
                  child: const Text('Coffee is running hot! Switch to the Campus Cafe \$2.50 student drip special or use your student discount at Local Roasters.'),
                ),
              ] else
                Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: leaf.withOpacity(.2), borderRadius: BorderRadius.circular(18)), child: const Text('All calm. No overspend predicted at your current pace.')),
            ]),
          );

          final quickCard = Glass(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Quick-add expense', style: h2),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                quick('Coffee \$5', 'Coffee', 'dining', 5, coffee: true),
                quick('Lunch \$12', 'Lunch', 'dining', 12),
                quick('Groceries \$30', 'Groceries', 'groceries', 30),
              ]),
              const SizedBox(height: 8),
              const Text('Each tap recalculates your daily safe-to-spend.', style: note),
            ]),
          );

          final paceCard = Glass(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Spending pace', style: h2),
              const SizedBox(height: 12),
              SizedBox(height: 170, width: double.infinity, child: CustomPaint(painter: PacePainter(s))),
              const SizedBox(height: 8),
              const Text('Dashed blue: ideal pace · Green: actual cumulative spend', style: note),
            ]),
          );

          final catCard = Glass(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Budget buckets', style: h2),
              const SizedBox(height: 12),
              for (final k in [...fix.keys, ...pcts.keys]) bucket(k),
            ]),
          );

          final logCard = Glass(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Log a purchase', style: h2),
              const SizedBox(height: 12),
              TextField(controller: nameC, decoration: deco('What did you buy? (optional)')),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: TextField(controller: amtC, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: deco('Amount').copyWith(prefixText: '\$ '))),
                const SizedBox(width: 10),
                Expanded(flex: 2, child: DropdownButtonFormField<String>(value: cat, isExpanded: true, decoration: deco('Category'), items: [for (final k in names.keys) DropdownMenuItem(value: k, child: Text(names[k]! + (fix.containsKey(k) ? '  (fixed)' : '')))], onChanged: (v) => setState(() => cat = v!))),
              ]),
              const SizedBox(height: 10),
              Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                OutlinedButton(onPressed: pickDate, child: Text('Date: ${when.month}/${when.day}/${when.year}')),
                GlossButton(onPressed: logPurchase, child: const Text('Add purchase')),
              ]),
              const SizedBox(height: 8),
              const Text('Rent, books and phone payments come out of their reserved buckets. Everything else comes out of your flexible pool.', style: note),
            ]),
          );

          final feedCard = Glass(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Recent purchases', style: h2),
              const SizedBox(height: 8),
              for (final t in feed.take(7))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Flexible(child: Text('${t.n}  ·  ${names[t.c]}${fix.containsKey(t.c) ? ' · paid' : ''}')),
                    Text('−\$${t.a.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w600)),
                  ]),
                ),
            ]),
          );

          return LayoutBuilder(builder: (context, box) {
            final w = box.maxWidth - 40, wide = w > 760, half = wide ? (w - 16) / 2 : w;
            Widget cell(Widget c, [bool full = false]) => SizedBox(width: full ? w : half, child: c);
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Wrap(spacing: 16, runSpacing: 16, children: [
                    cell(logCard), cell(quickCard), cell(hero, true), cell(alert), cell(feedCard), cell(ringCard), cell(paceCard), cell(catCard),
                  ]),
                ),
              ),
            );
          });
        },
      );
}

class RingPainter extends CustomPainter {
  final double used, time;
  RingPainter(this.used, this.time);
  @override
  void paint(Canvas c, Size s) {
    final ctr = s.center(Offset.zero);
    void ring(double r, double p, Color col) {
      final base = Paint()..style = PaintingStyle.stroke..strokeWidth = 11..color = green.withOpacity(.12);
      final fg = Paint()..style = PaintingStyle.stroke..strokeWidth = 11..strokeCap = StrokeCap.round..color = col;
      c.drawCircle(ctr, r, base);
      c.drawArc(Rect.fromCircle(center: ctr, radius: r), -math.pi / 2, 2 * math.pi * p.clamp(0.0, 1.0), false, fg);
    }
    ring(72, time, blue);
    ring(52, used, used > time ? amber : leaf);
  }
  @override
  bool shouldRepaint(RingPainter o) => o.used != used || o.time != time;
}

class PacePainter extends CustomPainter {
  final Budget b;
  PacePainter(this.b);
  @override
  void paint(Canvas c, Size s) {
    final ymax = math.max(b.flex, b.spent) * 1.05;
    double x(num i) => s.width * i / b.n;
    double y(num v) => s.height - s.height * v / ymax;
    final axis = Paint()..color = green.withOpacity(.15)..strokeWidth = 1;
    c.drawLine(Offset(0, y(0)), Offset(s.width, y(0)), axis);

    // Ideal pace (dashed)
    final p0 = Offset(x(0), y(0)), p1 = Offset(x(b.n), y(b.flex));
    final ideal = Paint()..color = blue..strokeWidth = 2.5..strokeCap = StrokeCap.round;
    for (var t = 0.0; t < 1; t += .05) { c.drawLine(Offset.lerp(p0, p1, t)!, Offset.lerp(p0, p1, t + .027)!, ideal); }

    // Actual cumulative spend
    final path = Path()..moveTo(x(0), y(0));
    var last = 0.0;
    for (var i = 1; i <= b.el; i++) {
      final t = b.tx.where((t) => !fix.containsKey(t.c) && b.el - today().difference(t.d).inDays <= i).fold<double>(0, (a, t) => a + t.a);
      last = b.spentBase * i / b.el + t;
      path.lineTo(x(i), y(last));
    }
    final col = b.spent > b.flex * b.el / b.n ? amber : leaf;
    c.drawPath(path, Paint()..style = PaintingStyle.stroke..color = col..strokeWidth = 3.5..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
    c.drawCircle(Offset(x(b.el), y(last)), 5, Paint()..color = col);
  }
  @override
  bool shouldRepaint(PacePainter o) => true;
}

/// Glossy aqua button (top highlight, blue-to-green body).
class GlossButton extends StatelessWidget {
  final VoidCallback? onPressed; final Widget child; final ButtonStyle? style;
  const GlossButton({super.key, required this.onPressed, required this.child, this.style});
  @override
  Widget build(BuildContext context) => Opacity(
        opacity: onPressed != null ? 1 : .5,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(40),
            boxShadow: [BoxShadow(color: green.withOpacity(.3), blurRadius: 14, offset: const Offset(0, 6))],
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [blue, green]),
          ),
          child: Stack(children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(40), onTap: onPressed,
                child: Padding(padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14), child: DefaultTextStyle(style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14), child: child)),
              ),
            ),
          ]),
        ),
      );
}

/// Sky, sun rays, water ripples, sparkles and bamboo (Frutiger Aero / Zen scenery).
class SkyPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    c.drawRect(r, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF8FD0F0), Color(0xFFC9ECF5), Color(0xFFCFEAB0), Color(0xFF8CC25A)], stops: [0, .3, .62, 1]).createShader(r));
    final sun = Offset(s.width * .5, -s.height * .04);
    c.drawCircle(sun, s.height * .5, Paint()..shader = RadialGradient(colors: [Colors.white.withOpacity(.9), Colors.white.withOpacity(0)]).createShader(Rect.fromCircle(center: sun, radius: s.height * .5)));
    final ray = Paint()..color = Colors.white.withOpacity(.14);
    final len = s.height * 1.4;
    for (var i = 0; i < 14; i++) {
      final a = math.pi * .1 + i * (math.pi * .8 / 14);
      c.drawPath(Path()..moveTo(sun.dx, sun.dy)..lineTo(sun.dx + math.cos(a) * len, sun.dy + math.sin(a) * len)..lineTo(sun.dx + math.cos(a + .07) * len, sun.dy + math.sin(a + .07) * len)..close(), ray);
    }
    final rip = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..color = Colors.white.withOpacity(.3);
    for (var i = 1; i < 9; i++) { c.drawOval(Rect.fromCenter(center: Offset(s.width * .3, s.height * 1.05), width: i * s.width * .18, height: i * s.height * .05), rip); }
    final rnd = math.Random(7), sp = Paint()..color = Colors.white.withOpacity(.85);
    for (var i = 0; i < 46; i++) { c.drawCircle(Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height * .8), rnd.nextDouble() * 1.6 + .6, sp); }
    for (var i = 0; i < 3; i++) {
      final x = 6.0 + i * 16;
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, 0, 9, s.height), const Radius.circular(5)), Paint()..color = green.withOpacity(.28 - .06 * i));
      for (double y = 90.0 + i * 40; y < s.height; y += 170) { c.drawRect(Rect.fromLTWH(x - 1, y, 11, 3), Paint()..color = green.withOpacity(.35)); }
    }
  }
  @override
  bool shouldRepaint(SkyPainter o) => false;
}