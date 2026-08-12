import 'dart:math';

import 'package:flutter/material.dart';

import '../app.dart';
import '../models.dart';
import '../widgets/common.dart';

enum _BetType {
  win('単勝', 1, false),
  place('複勝', 1, false),
  quinella('馬連', 2, true),
  exacta('馬単', 2, false),
  wide('ワイド', 2, true),
  trio('三連複', 3, true),
  trifecta('三連単', 3, false);

  const _BetType(this.label, this.legs, this.unordered);
  final String label;
  final int legs;
  final bool unordered;
}

class BetScreen extends StatefulWidget {
  const BetScreen({super.key, required this.race});
  final Race race;

  @override
  State<BetScreen> createState() => _BetScreenState();
}

class _BetScreenState extends State<BetScreen> {
  _BetType type = _BetType.win;
  int activeLeg = 0;
  int unit = 100;
  int medals = 10000;
  final selections = List.generate(3, (_) => <int>{});

  List<List<int>> get combinations {
    final legs = selections
        .take(type.legs)
        .map((items) => items.toList())
        .toList();
    if (legs.any((items) => items.isEmpty)) return const [];
    final generated = <List<int>>[];

    void build(int index, List<int> current) {
      if (index == legs.length) {
        if (current.toSet().length != current.length) return;
        generated.add([...current]);
        return;
      }
      for (final number in legs[index]) {
        build(index + 1, [...current, number]);
      }
    }

    build(0, const []);
    if (!type.unordered) return generated;
    final unique = <String, List<int>>{};
    for (final combination in generated) {
      final sorted = [...combination]..sort();
      unique.putIfAbsent(sorted.join('-'), () => sorted);
    }
    return unique.values.toList();
  }

  int get totalBet => combinations.length * unit;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF030A20),
    appBar: AppBar(
      backgroundColor: const Color(0xF207102B),
      foregroundColor: Colors.white,
      title: const Brand(compact: true),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Center(child: _medalBalance()),
        ),
      ],
    ),
    body: Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            'assets/images/setup_neon_background.png',
            fit: BoxFit.cover,
          ),
        ),
        const Positioned.fill(child: ColoredBox(color: Color(0x77030A20))),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            final selector = _selector();
            final slip = _betSlip();
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _raceHeader(),
                      const SizedBox(height: 14),
                      _typeTabs(),
                      const SizedBox(height: 14),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: selector),
                            const SizedBox(width: 14),
                            SizedBox(width: 330, child: slip),
                          ],
                        )
                      else ...[
                        selector,
                        const SizedBox(height: 14),
                        slip,
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    ),
  );

  Widget _raceHeader() => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.race.venue} ${widget.race.number}R　${widget.race.displayName}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.race.course}　${widget.race.startTime}発走',
              style: const TextStyle(color: Color(0xFF8FEAFF)),
            ),
          ],
        ),
      ),
      _medalBalance(),
    ],
  );

  Widget _medalBalance() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF7A5311), Color(0xFF2A210E)],
      ),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: SimKeibaApp.gold),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.monetization_on, color: Color(0xFFFFD86B), size: 18),
        const SizedBox(width: 6),
        Text(
          '$medals 枚',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );

  Widget _typeTabs() => SizedBox(
    height: 46,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: _BetType.values.length,
      separatorBuilder: (_, _) => const SizedBox(width: 7),
      itemBuilder: (context, index) {
        final item = _BetType.values[index];
        return ChoiceChip(
          label: Text(item.label),
          selected: item == type,
          onSelected: (_) => setState(() {
            type = item;
            activeLeg = 0;
            for (final selection in selections) {
              selection.clear();
            }
          }),
          selectedColor: const Color(0xFF55E8FF),
          backgroundColor: const Color(0xDD101D3B),
          labelStyle: TextStyle(
            color: item == type ? const Color(0xFF041425) : Colors.white,
            fontWeight: FontWeight.w900,
          ),
          side: const BorderSide(color: Color(0xFF18CFEA)),
        );
      },
    ),
  );

  Widget _selector() => Container(
    decoration: BoxDecoration(
      color: const Color(0xEE09142F),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFF18CFEA)),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        if (type.legs > 1)
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                for (var index = 0; index < type.legs; index++) ...[
                  if (index > 0) const SizedBox(width: 7),
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () => setState(() => activeLeg = index),
                      style: FilledButton.styleFrom(
                        backgroundColor: activeLeg == index
                            ? const Color(0xFF55E8FF)
                            : const Color(0xFF17284A),
                        foregroundColor: activeLeg == index
                            ? const Color(0xFF041425)
                            : Colors.white,
                      ),
                      child: Text('${index + 1}頭目'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              TextButton.icon(
                onPressed: () => setState(() {
                  selections[activeLeg]
                    ..clear()
                    ..addAll(
                      widget.race.activeHorses.map((horse) => horse.number),
                    );
                }),
                icon: const Icon(Icons.select_all),
                label: const Text('全頭'),
              ),
              TextButton.icon(
                onPressed: () => setState(() => selections[activeLeg].clear()),
                icon: const Icon(Icons.restart_alt),
                label: const Text('クリア'),
              ),
              const Spacer(),
              Text(
                '${selections[activeLeg].length}頭選択',
                style: const TextStyle(
                  color: Color(0xFF67F5D5),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        for (final horse in widget.race.horses) _horseChoice(horse),
      ],
    ),
  );

  Widget _horseChoice(Horse horse) {
    final selected = selections[activeLeg].contains(horse.number);
    final popularity = _popularity(horse);
    return Material(
      color: selected ? const Color(0xCC123E59) : Colors.transparent,
      child: InkWell(
        onTap: horse.isWithdrawn
            ? null
            : () => setState(() {
                selected
                    ? selections[activeLeg].remove(horse.number)
                    : selections[activeLeg].add(horse.number);
              }),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Color(0x4438A8D0))),
          ),
          child: Row(
            children: [
              Checkbox(
                value: selected,
                onChanged: horse.isWithdrawn
                    ? null
                    : (_) => setState(() {
                        selected
                            ? selections[activeLeg].remove(horse.number)
                            : selections[activeLeg].add(horse.number);
                      }),
              ),
              GateNumberBadge(
                gate: horse.gate,
                number: horse.number,
                width: 34,
                height: 34,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      horse.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      '${horse.jockey}　${horse.style}',
                      style: const TextStyle(
                        color: Color(0xFF9BBED0),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$popularity人気',
                style: const TextStyle(color: Color(0xFF9BBED0), fontSize: 11),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 52,
                child: Text(
                  horse.oddsLabel,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: Color(0xFFFFD86B),
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _betSlip() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xF20A1535),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: SimKeibaApp.gold),
      boxShadow: const [BoxShadow(color: Color(0x44FFB82E), blurRadius: 16)],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'BET SLIP',
          style: TextStyle(
            color: Color(0xFFFFD86B),
            fontSize: 17,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const Text('1点あたり', style: TextStyle(color: Color(0xFF9BBED0))),
            const Spacer(),
            DropdownButton<int>(
              value: unit,
              dropdownColor: const Color(0xFF10264A),
              style: const TextStyle(color: Colors.white),
              items: [
                for (final value in const [10, 50, 100, 500, 1000])
                  DropdownMenuItem(value: value, child: Text('$value枚')),
              ],
              onChanged: (value) => setState(() => unit = value ?? unit),
            ),
          ],
        ),
        const Divider(color: Color(0x5555E8FF)),
        _summaryRow('式別', type.label),
        _summaryRow('買い目', '${combinations.length}点'),
        _summaryRow('合計BET', '$totalBet枚', highlight: true),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 120),
          child: combinations.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text(
                      '馬を選択してください',
                      style: TextStyle(color: Color(0xFF9BBED0)),
                    ),
                  ),
                )
              : ListView(
                  shrinkWrap: true,
                  children: [
                    for (final item in combinations.take(30))
                      Text(
                        '${type.label}　${item.join(type.unordered ? '－' : '→')}',
                        style: const TextStyle(
                          color: Color(0xFFD7F8FF),
                          fontSize: 12,
                        ),
                      ),
                    if (combinations.length > 30)
                      Text(
                        'ほか${combinations.length - 30}点',
                        style: const TextStyle(color: Color(0xFF8FEAFF)),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: totalBet <= 0 ? null : _purchase,
            icon: const Icon(Icons.confirmation_number_outlined),
            label: const Text('メダルでBETする'),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          '※メダルはゲーム内専用です。換金・譲渡・景品交換はできません。',
          style: TextStyle(color: Color(0xFF9BBED0), fontSize: 10, height: 1.4),
        ),
      ],
    ),
  );

  Widget _summaryRow(String label, String value, {bool highlight = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Text(label, style: const TextStyle(color: Color(0xFF9BBED0))),
            const Spacer(),
            Text(
              value,
              style: TextStyle(
                color: highlight ? const Color(0xFFFFD86B) : Colors.white,
                fontSize: highlight ? 18 : 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      );

  int _popularity(Horse horse) {
    final ordered = [...widget.race.activeHorses]
      ..sort((a, b) => a.odds.compareTo(b.odds));
    return max(
      1,
      ordered.indexWhere((item) => item.number == horse.number) + 1,
    );
  }

  void _purchase() {
    if (totalBet > medals) {
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('メダルが不足しています'),
          content: Text('必要：$totalBet枚　所持：$medals枚'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }
    final purchased = combinations.length;
    setState(() {
      medals -= totalBet;
      for (final selection in selections) {
        selection.clear();
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${type.label} $purchased点を購入しました'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
