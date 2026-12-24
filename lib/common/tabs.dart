import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Memungkinkan layar di dalam tab berpindah ke tab lain (misalnya Beranda -> Chat).
class ShellTabs extends InheritedWidget {
  final void Function(int index) go;
  const ShellTabs({super.key, required this.go, required super.child});

  static ShellTabs? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ShellTabs>();

  @override
  bool updateShouldNotify(ShellTabs old) => false;
}

/// Navigasi bawah lima menu, menu aktif hijau (.tabbar).
class KTabBar extends StatelessWidget {
  final List<(IconData, String)> items;
  final int index;
  final ValueChanged<int> onTap;
  final Map<int, int> badges;
  const KTabBar({super.key, required this.items, required this.index, required this.onTap, this.badges = const {}});

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: K.surface,
      border: Border(top: BorderSide(color: K.line)),
    ),
    padding: EdgeInsets.fromLTRB(6, 6, 6, 10 + MediaQuery.of(context).padding.bottom),
    child: Row(
      children: [
        for (var i = 0; i < items.length; i++)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onTap(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                height: 48,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: i == index ? K.accentSoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(K.rControl),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Badge(
                      isLabelVisible: (badges[i] ?? 0) > 0,
                      label: Text('${badges[i] ?? 0}'),
                      backgroundColor: K.bad,
                      child: Icon(items[i].$1, size: 22, color: i == index ? K.accent : K.muted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      items[i].$2,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: i == index ? K.accent : K.muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Pergantian isi tab dengan transisi yang sama seperti pindah layar di prototype.
class TabBody extends StatelessWidget {
  final int index;
  final Widget child;
  const TabBody({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: K.navDuration,
    switchInCurve: K.navCurve,
    switchOutCurve: Curves.linear,
    layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [?current]),
    transitionBuilder: (child, a) => FadeTransition(
      opacity: a,
      child: AnimatedBuilder(
        animation: a,
        child: child,
        builder: (_, c) => Transform.translate(offset: Offset(18 * (1 - a.value), 0), child: c),
      ),
    ),
    child: KeyedSubtree(key: ValueKey(index), child: child),
  );
}
