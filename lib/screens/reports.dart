import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const DefaultTabController(
      length: 2,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Text('Reports', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            ),
            TabBar(tabs: [Tab(text: 'Difference'), Tab(text: 'Most expenses')]),
            Expanded(child: TabBarView(children: [DifferenceTab(), MostExpensesTab()])),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Income vs expense difference
// ---------------------------------------------------------------------------

class DifferenceTab extends StatefulWidget {
  const DifferenceTab({super.key});

  @override
  State<DifferenceTab> createState() => _DifferenceTabState();
}

class _DifferenceTabState extends State<DifferenceTab> {
  DateTime _month = monthStart(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final s = AppStore.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final end = addMonths(_month, 1);
        final inc = s.sum(TxnType.income, _month, end);
        final exp = s.sum(TxnType.expense, _month, end);
        final diff = inc - exp;
        final saved = inc > 0 ? (diff / inc * 100).round() : 0;
        final months = [for (var i = 5; i >= 0; i--) addMonths(_month, -i)];
        final incs = [for (final m in months) s.sum(TxnType.income, m, addMonths(m, 1))];
        final exps = [for (final m in months) s.sum(TxnType.expense, m, addMonths(m, 1))];
        var maxY = 0.0;
        for (var i = 0; i < 6; i++) {
          if (incs[i] > maxY) maxY = incs[i];
          if (exps[i] > maxY) maxY = exps[i];
        }
        final isCurrent = _month == monthStart(DateTime.now());

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 140),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: cardBox(color: C.ink, radius: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        color: Colors.white,
                        onPressed: () => setState(() => _month = addMonths(_month, -1)),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Text(DateFormat('MMMM yyyy').format(_month),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        color: Colors.white,
                        disabledColor: C.ink3,
                        onPressed: isCurrent ? null : () => setState(() => _month = addMonths(_month, 1)),
                        icon: const Icon(Icons.chevron_right),
                      ),
                      const Spacer(),
                      if (inc > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: cardBox(color: diff >= 0 ? C.greenBright : C.orangeLight, radius: 10),
                          child: Text(diff >= 0 ? 'Saved $saved%' : 'Over by ${-saved}%',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: C.ink)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text('Difference (income − expense)', style: TextStyle(fontSize: 12, color: C.mutedDark)),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${diff >= 0 ? '+' : '−'} ${s.currency} ${money(diff.abs())}',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        color: diff >= 0 ? C.greenBright : C.orangeLight,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _bar('Income', inc, inc >= exp ? 1 : (exp == 0 ? 0 : inc / exp), C.green),
                      const SizedBox(width: 8),
                      _bar('Expense', exp, exp >= inc ? 1 : (inc == 0 ? 0 : exp / inc), C.orange),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              decoration: cardBox(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Text('Last 6 months', style: TextStyle(fontWeight: FontWeight.w600)),
                      Spacer(),
                      _Legend(color: C.green, label: 'Income'),
                      SizedBox(width: 10),
                      _Legend(color: C.orange, label: 'Expense'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 170,
                    child: BarChart(
                      BarChartData(
                        maxY: maxY <= 0 ? 1 : maxY * 1.1,
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        barTouchData: BarTouchData(enabled: false),
                        titlesData: FlTitlesData(
                          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 24,
                              getTitlesWidget: (value, meta) {
                                final i = value.toInt();
                                if (i < 0 || i >= months.length) return const SizedBox.shrink();
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(DateFormat('MMM').format(months[i]),
                                      style: const TextStyle(fontSize: 11, color: C.muted)),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: [
                          for (var i = 0; i < 6; i++)
                            BarChartGroupData(
                              x: i,
                              barsSpace: 3,
                              barRods: [
                                BarChartRodData(
                                  toY: incs[i],
                                  color: C.green,
                                  width: 10,
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                                ),
                                BarChartRodData(
                                  toY: exps[i],
                                  color: C.orange,
                                  width: 10,
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: cardBox(),
              child: Column(
                children: [
                  for (var i = 5; i >= 0; i--)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(DateFormat('MMMM yyyy').format(months[i]),
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                      subtitle: Text('In ${money(incs[i])} · Out ${money(exps[i])}',
                          style: const TextStyle(fontSize: 12, color: C.muted)),
                      trailing: Text(
                        '${incs[i] - exps[i] >= 0 ? '+' : '−'}${money((incs[i] - exps[i]).abs())}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: incs[i] - exps[i] >= 0 ? C.green : const Color(0xFFC2410C),
                        ),
                      ),
                      onTap: () => setState(() => _month = months[i]),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _bar(String label, double value, double frac, Color color) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: cardBox(color: C.ink2, radius: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: C.mutedDark)),
              const SizedBox(height: 4),
              Text(money(value), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: frac.clamp(0.0, 1.0).toDouble(),
                  minHeight: 6,
                  backgroundColor: C.ink3,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      );
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 11, color: C.muted)),
        ],
      );
}

// ---------------------------------------------------------------------------
// Most expenses by category, filtered by month
// ---------------------------------------------------------------------------

class MostExpensesTab extends StatefulWidget {
  const MostExpensesTab({super.key});

  @override
  State<MostExpensesTab> createState() => _MostExpensesTabState();
}

class _MostExpensesTabState extends State<MostExpensesTab> {
  DateTime _month = monthStart(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final s = AppStore.instance;
    final now = monthStart(DateTime.now());
    final months = [for (var i = 0; i < 12; i++) addMonths(now, -i)];
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final list = s.inRange(_month, addMonths(_month, 1), type: TxnType.expense);
        final total = list.fold<double>(0, (a, t) => a + t.amount);
        final byCat = <String, double>{};
        final places = <String, (int, double)>{};
        for (final t in list) {
          byCat[t.category] = (byCat[t.category] ?? 0) + t.amount;
          final name = t.note.isEmpty ? categoryById(t.category).label : t.note;
          final prev = places[name] ?? (0, 0.0);
          places[name] = (prev.$1 + 1, prev.$2 + t.amount);
        }
        final cats = byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        final top = places.entries.toList()..sort((a, b) => b.value.$2.compareTo(a.value.$2));
        final maxCat = cats.isEmpty ? 1.0 : cats.first.value;

        return ListView(
          padding: const EdgeInsets.fromLTRB(0, 14, 0, 140),
          children: [
            SizedBox(
              height: 40,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                itemCount: months.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (_, i) {
                  final m = months[i];
                  final on = m == _month;
                  return ChoiceChip(
                    label: Text(m.year == now.year ? DateFormat('MMM').format(m) : DateFormat('MMM yy').format(m)),
                    selected: on,
                    showCheckmark: false,
                    selectedColor: C.ink,
                    labelStyle: TextStyle(color: on ? Colors.white : C.ink, fontWeight: FontWeight.w600),
                    onSelected: (_) => setState(() => _month = m),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: cardBox(color: C.ink),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Spent in ${DateFormat('MMMM').format(_month)}',
                                  style: const TextStyle(fontSize: 12, color: C.mutedDark)),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('${s.currency} ${money(total)}',
                                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Colors.white)),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('Top category', style: TextStyle(fontSize: 11, color: C.mutedDark)),
                            const SizedBox(height: 2),
                            Text(cats.isEmpty ? '—' : categoryById(cats.first.key).label,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: C.orangeLight)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: cardBox(),
                    child: cats.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('No expenses this month', textAlign: TextAlign.center, style: TextStyle(color: C.muted)),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('By category', style: TextStyle(fontWeight: FontWeight.w600)),
                              const SizedBox(height: 8),
                              SizedBox(
                                height: 170,
                                child: PieChart(
                                  PieChartData(
                                    centerSpaceRadius: 46,
                                    sectionsSpace: 2,
                                    sections: [
                                      for (final e in cats)
                                        PieChartSectionData(
                                          value: e.value,
                                          color: categoryById(e.key).color,
                                          radius: 30,
                                          title: '',
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              for (final e in cats) ...[
                                Row(
                                  children: [
                                    Icon(categoryById(e.key).icon, size: 16, color: categoryById(e.key).color),
                                    const SizedBox(width: 6),
                                    Expanded(child: Text(categoryById(e.key).label, style: const TextStyle(fontSize: 13))),
                                    Text(money(e.value), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                    const SizedBox(width: 6),
                                    SizedBox(
                                      width: 40,
                                      child: Text('${(e.value / (total == 0 ? 1 : total) * 100).round()}%',
                                          textAlign: TextAlign.right,
                                          style: const TextStyle(fontSize: 12, color: C.muted)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(5),
                                  child: LinearProgressIndicator(
                                    value: e.value / maxCat,
                                    minHeight: 10,
                                    backgroundColor: C.soft,
                                    color: categoryById(e.key).color,
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                            ],
                          ),
                  ),
                  if (top.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                      decoration: cardBox(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Top places', style: TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          for (var i = 0; i < top.length && i < 5; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 28,
                                    child: Text('#${i + 1}',
                                        style: const TextStyle(fontWeight: FontWeight.w700, color: C.muted, fontSize: 13)),
                                  ),
                                  Expanded(
                                    child: Text(top[i].key, maxLines: 1, overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 14)),
                                  ),
                                  Text('${top[i].value.$1}×', style: const TextStyle(fontSize: 12, color: C.muted)),
                                  const SizedBox(width: 10),
                                  Text(money(top[i].value.$2),
                                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
