import 'dart:math';
import 'package:flutter/material.dart';

void main() => runApp(const PR6App());

class PR6App extends StatelessWidget {
  const PR6App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ПР6 — Електричні навантаження (УД)',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
      home: const PR6Page(),
    );
  }
}

/// Модель одного рядка таблиці ЕП (електроприймача)
class EquipmentRow {
  EquipmentRow({
    required this.name,
    required this.eta,
    required this.cosPhi,
    required this.unKV,
    required this.n,
    required this.pnKW,
    required this.kv,
    required this.tgPhi,
  });

  String name;
  double eta; // ηн
  double cosPhi; // cosφ
  double unKV; // Uн, кВ
  int n; // кількість, шт
  double pnKW; // Pн, кВт
  double kv; // Кв
  double tgPhi; // tgφ

  // Допоміжні обчислення для таблиці
  double get nPn => n * pnKW;
  double get nPnKv => nPn * kv;
  double get nPnKvTg => nPnKv * tgPhi;
  double get nPn2 => n * pnKW * pnKW;

  /// Розрахунковий струм І рівня для групи однакових ЕП:
  /// Ip = (n*Pн) / (sqrt(3) * Uн * cosφ * ηн)
  /// (приклад у методичці) :contentReference[oaicite:3]{index=3}
  double ipLevel1A() {
    final denom = sqrt(3) * unKV * cosPhi * eta;
    if (denom == 0) return double.nan;
    return nPn / denom;
  }
}

/// Парсер чисел (і кома, і крапка)
double parseD(String s) => double.tryParse(s.replaceAll(',', '.').trim()) ?? double.nan;

String fmt(double x, {int d = 4}) => x.isNaN ? '—' : x.toStringAsFixed(d);

class PR6Page extends StatefulWidget {
  const PR6Page({super.key});

  @override
  State<PR6Page> createState() => _PR6PageState();
}

class _PR6PageState extends State<PR6Page> {
  // Налаштування мережі
  final _unGroup = TextEditingController(text: '0.38'); // кВ (для групового струму)
  final _krGroup = TextEditingController(text: '1.25'); // Кр (для ШР) — в прикладі таке значення :contentReference[oaicite:4]{index=4}

  // Варіант (22 => остання цифра 2)
  // З табл. 6.8: Рн(шліф)=21; Кв(полір)=0.22; tgφ(цирк)=1.56 :contentReference[oaicite:5]{index=5}
  int _variantLastDigit = 2;

  // Дані ЕП (базово — як у контрольному прикладі/табл. 6.6, що видно у фрагменті) :contentReference[oaicite:6]{index=6}
  late List<EquipmentRow> rows;

  String _out = '';

  @override
  void initState() {
    super.initState();

    rows = [
      EquipmentRow(
        name: 'Шліфувальний верстат (1–4)',
        eta: 0.92,
        cosPhi: 0.9,
        unKV: 0.38,
        n: 4,
        pnKW: 20, // буде змінено за варіантом
        kv: 0.15,
        tgPhi: 1.33,
      ),
      EquipmentRow(
        name: 'Свердлильний верстат (5–6)',
        eta: 0.92,
        cosPhi: 0.9,
        unKV: 0.38,
        n: 2,
        pnKW: 14,
        kv: 0.12,
        tgPhi: 1.0,
      ),
      EquipmentRow(
        name: 'Фугувальний верстат (9–12)',
        eta: 0.92,
        cosPhi: 0.9,
        unKV: 0.38,
        n: 4,
        pnKW: 42,
        kv: 0.15,
        tgPhi: 1.33,
      ),
      EquipmentRow(
        name: 'Циркулярна пила (13)',
        eta: 0.92,
        cosPhi: 0.9,
        unKV: 0.38,
        n: 1,
        pnKW: 36,
        kv: 0.3,
        tgPhi: 1.52, // буде змінено за варіантом
      ),
      EquipmentRow(
        name: 'Прес (16)',
        eta: 0.92,
        cosPhi: 0.9,
        unKV: 0.38,
        n: 1,
        pnKW: 20,
        kv: 0.5,
        tgPhi: 0.75,
      ),
      EquipmentRow(
        name: 'Полірувальний верстат (24)',
        eta: 0.92,
        cosPhi: 0.9,
        unKV: 0.38,
        n: 1,
        pnKW: 40,
        kv: 0.2, // буде змінено за варіантом
        tgPhi: 1.0,
      ),
      EquipmentRow(
        name: 'Фрезерний верстат (26–27)',
        eta: 0.92,
        cosPhi: 0.9,
        unKV: 0.38,
        n: 2,
        pnKW: 32,
        kv: 0.2,
        tgPhi: 1.0,
      ),
    ];

    _applyVariant();
  }

  void _applyVariant() {
    // Табл. 6.8: залежить від останньої цифри студентського квитка :contentReference[oaicite:7]{index=7}
    final map = <int, Map<String, double>>{
      1: {'grinderPn': 20, 'polisherKv': 0.21, 'circularTg': 1.55},
      2: {'grinderPn': 21, 'polisherKv': 0.22, 'circularTg': 1.56},
      3: {'grinderPn': 22, 'polisherKv': 0.23, 'circularTg': 1.57},
      4: {'grinderPn': 23, 'polisherKv': 0.24, 'circularTg': 1.58},
      5: {'grinderPn': 24, 'polisherKv': 0.25, 'circularTg': 1.59},
      6: {'grinderPn': 25, 'polisherKv': 0.26, 'circularTg': 1.61},
      7: {'grinderPn': 26, 'polisherKv': 0.27, 'circularTg': 1.62},
      8: {'grinderPn': 27, 'polisherKv': 0.28, 'circularTg': 1.63},
      9: {'grinderPn': 28, 'polisherKv': 0.29, 'circularTg': 1.64},
      0: {'grinderPn': 29, 'polisherKv': 0.31, 'circularTg': 1.65},
    };

    final v = map[_variantLastDigit]!;
    setState(() {
      // Шліфувальний
      rows[0].pnKW = v['grinderPn']!;

      // Полірувальний
      rows[5].kv = v['polisherKv']!;

      // Циркулярна
      rows[3].tgPhi = v['circularTg']!;
      _out = '';
    });
  }

  void _calc() {
    final unGroup = parseD(_unGroup.text);
    final kr = parseD(_krGroup.text);

    if (unGroup.isNaN || kr.isNaN || unGroup <= 0) {
      setState(() => _out = 'Помилка: перевір Uн та Кр.');
      return;
    }

    // Суми для групи
    final sumNPn = rows.fold<double>(0.0, (a, r) => a + r.nPn);
    final sumNPnKv = rows.fold<double>(0.0, (a, r) => a + r.nPnKv);
    final sumNPnKvTg = rows.fold<double>(0.0, (a, r) => a + r.nPnKvTg);
    final sumNPn2 = rows.fold<double>(0.0, (a, r) => a + r.nPn2);

    // Груповий коефіцієнт використання Кв (див. формули групових показників)
    final kvGroup = sumNPn == 0 ? double.nan : (sumNPnKv / sumNPn);

    // Ефективна кількість ЕП: ne = (Σ(nPн))^2 / Σ(nPн^2)
    final ne = sumNPn2 == 0 ? double.nan : (sumNPn * sumNPn / sumNPn2);

    // Розрахункові навантаження:
    // Pp = Кр * Σ(nPнКв)
    // Qp = Кр * Σ(nPнКвtgφ)
    final pp = kr * sumNPnKv;
    final qp = kr * sumNPnKvTg;
    final sp = sqrt(pp * pp + qp * qp);

    // У прикладі методички груповий струм рахують як Ip = Pp / Uн :contentReference[oaicite:8]{index=8}
    final ipGroupA = pp / unGroup;

    final buf = StringBuffer();
    buf.writeln('Варіант (остання цифра): $_variantLastDigit');
    buf.writeln('');
    buf.writeln('1) Розрахункові струми І рівня (для кожного рядка):');
    for (final r in rows) {
      buf.writeln('• ${r.name}: Ip = ${fmt(r.ipLevel1A(), d: 2)} А');
    }

    buf.writeln('\n2) Групові підсумки:');
    buf.writeln('Σ(n·Pн) = ${fmt(sumNPn, d: 2)} кВт');
    buf.writeln('Σ(n·Pн·Кв) = ${fmt(sumNPnKv, d: 2)} кВт');
    buf.writeln('Σ(n·Pн·Кв·tgφ) = ${fmt(sumNPnKvTg, d: 2)} квар');
    buf.writeln('Σ(n·Pн²) = ${fmt(sumNPn2, d: 2)}');
    buf.writeln('');
    buf.writeln('Кв (груповий) = ${fmt(kvGroup, d: 4)}');
    buf.writeln('ne = ${fmt(ne, d: 2)}');
    buf.writeln('Кр (введено) = ${fmt(kr, d: 3)}');
    buf.writeln('');
    buf.writeln('Pp = ${fmt(pp, d: 3)} кВт');
    buf.writeln('Qp = ${fmt(qp, d: 3)} квар');
    buf.writeln('Sp = ${fmt(sp, d: 3)} кВ·А');
    buf.writeln('Ip (груповий) = Pp/Uн = ${fmt(ipGroupA, d: 2)} А');

    setState(() => _out = buf.toString());
  }

  @override
  void dispose() {
    _unGroup.dispose();
    _krGroup.dispose();
    super.dispose();
  }

  Widget _numField(String label, TextEditingController c) {
    return TextField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    );
  }

  Widget _rowCard(int i) {
    final r = rows[i];

    final pnCtrl = TextEditingController(text: r.pnKW.toStringAsFixed(2));
    final kvCtrl = TextEditingController(text: r.kv.toStringAsFixed(3));
    final tgCtrl = TextEditingController(text: r.tgPhi.toStringAsFixed(3));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(r.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: Text('ηн=${fmt(r.eta, d: 2)}  cosφ=${fmt(r.cosPhi, d: 2)}  Uн=${fmt(r.unKV, d: 2)} кВ  n=${r.n}')),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: pnCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Pн, кВт',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) => r.pnKW = parseD(v),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: kvCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Кв',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) => r.kv = parseD(v),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: tgCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'tgφ',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) => r.tgPhi = parseD(v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'n·Pн=${fmt(r.nPn, d: 2)} кВт;  n·Pн·Кв=${fmt(r.nPnKv, d: 2)} кВт;  n·Pн·Кв·tgφ=${fmt(r.nPnKvTg, d: 2)} квар;  Ip(І рів.)=${fmt(r.ipLevel1A(), d: 2)} А',
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Практична №6 — метод упорядкованих діаграм'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Налаштування', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _numField('Uн для групового струму, кВ', _unGroup)),
                      const SizedBox(width: 10),
                      Expanded(child: _numField('Кр (ввести вручну)', _krGroup)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: _variantLastDigit,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            labelText: 'Остання цифра варіанту',
                            isDense: true,
                          ),
                          items: const [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
                              .map((v) => DropdownMenuItem(value: v, child: Text('$v')))
                              .toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            _variantLastDigit = v;
                            _applyVariant();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: _calc,
                        icon: const Icon(Icons.calculate),
                        label: const Text('Розрахувати'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Примітка: Кр береться з довідкових таблиць, тому тут він вводиться вручну (як у прикладі).',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text('Дані ЕП (можна редагувати)', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (int i = 0; i < rows.length; i++) _rowCard(i),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                _out.isEmpty ? 'Натисни "Розрахувати".' : _out,
                style: const TextStyle(fontFamily: 'monospace'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}