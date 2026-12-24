import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../common/chat.dart';
import '../common/tabs.dart';
import '../core/logic.dart';
import '../core/models.dart';
import '../core/repo.dart';
import '../core/session.dart';
import '../core/widgets.dart';
import 'beranda.dart';
import 'kos_saya.dart';
import 'riwayat.dart';
import 'tagihan.dart';

/// Data penyewa yang dipakai hampir semua layar: profil, kamar, dan kos.
class PenyewaData {
  final UserProfile u;
  final Kamar kamar;
  final Kos kos;
  const PenyewaData(this.u, this.kamar, this.kos);

  String get bulanIni => kunciBulan(DateTime.now());
  String get tagihanIni => idTagihan(kamar.id, bulanIni);
}

/// Menu utama penyewa: Beranda, Tagihan, Riwayat, Chat, Kos Saya.
class PenyewaShell extends StatefulWidget {
  const PenyewaShell({super.key});
  @override
  State<PenyewaShell> createState() => _PenyewaShellState();
}

class _PenyewaShellState extends State<PenyewaShell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final u = context.watch<Session>().profile!;
    return Watch<Kamar?>(
      Repo.kamar(u.kamarId!),
      id: 'kamar/${u.kamarId}',
      builder: (context, kamar) {
        if (kamar == null || kamar.tenantId != u.uid) {
          return Scaffold(
            body: EmptyState(
              icon: Icons.key_outlined,
              title: 'Kamar tidak ditemukan',
              sub: 'Kamarmu mungkin sudah diubah oleh Ibu Kos. Hubungi Ibu Kos untuk kode gabung baru.',
              action: KButton.secondary('Keluar', onPressed: Repo.keluar),
            ),
          );
        }
        return Watch<Kos?>(
          Repo.kos(kamar.kosId),
          id: 'kos/${kamar.kosId}',
          builder: (context, kos) {
            if (kos == null) return const Scaffold(body: Memuat());
            final d = PenyewaData(u, kamar, kos);
            final pages = [BerandaPenyewa(d), TagihanPenyewa(d), RiwayatPenyewa(d), ChatPenyewa(d), KosSaya(d)];
            return ShellTabs(
              go: (i) => setState(() => tab = i),
              child: Scaffold(
                body: TabBody(index: tab, child: pages[tab]),
                bottomNavigationBar: KTabBar(
                  index: tab,
                  onTap: (i) => setState(() => tab = i),
                  items: const [
                    (Icons.home_outlined, 'Beranda'),
                    (Icons.receipt_long_outlined, 'Tagihan'),
                    (Icons.schedule, 'Riwayat'),
                    (Icons.chat_bubble_outline, 'Chat'),
                    (Icons.key_outlined, 'Kos Saya'),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
