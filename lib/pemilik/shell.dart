import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../common/chat.dart';
import '../common/tabs.dart';
import '../core/models.dart';
import '../core/repo.dart';
import '../core/session.dart';
import '../core/widgets.dart';
import 'beranda.dart';
import 'kamar.dart';
import 'pengajuan.dart';
import 'tagihan.dart';

class PemilikData {
  final UserProfile u;
  final Kos kos;
  const PemilikData(this.u, this.kos);
}

/// Menu utama pemilik: Beranda, Kamar, Tagihan, Pengajuan, Chat.
class PemilikShell extends StatefulWidget {
  const PemilikShell({super.key});
  @override
  State<PemilikShell> createState() => _PemilikShellState();
}

class _PemilikShellState extends State<PemilikShell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final u = context.watch<Session>().profile!;
    return Watch<Kos?>(
      Repo.kos(u.kosId!),
      id: 'kos/${u.kosId}',
      builder: (context, kos) {
        if (kos == null) return const Scaffold(body: Memuat());
        final d = PemilikData(u, kos);
        return Watch<List<Pembayaran>>(
          Repo.pembayaranPemilik(u.uid),
          id: 'badge-bayar/${u.uid}',
          builder: (context, bayar) => Watch<List<Pengajuan>>(
            Repo.pengajuanPemilik(u.uid),
            id: 'badge-ajuan/${u.uid}',
            builder: (context, ajuan) {
              final pages = [BerandaPemilik(d), DaftarKamar(d), PembayaranMasuk(d), PengajuanPemilik(d), ChatListPemilik(kos)];
              return ShellTabs(
                go: (i) => setState(() => tab = i),
                child: Scaffold(
                  body: TabBody(index: tab, child: pages[tab]),
                  bottomNavigationBar: KTabBar(
                    index: tab,
                    onTap: (i) => setState(() => tab = i),
                    badges: {2: bayar.where((p) => p.status == StatusBayar.menunggu).length, 3: ajuan.where((a) => a.menunggu).length},
                    items: const [
                      (Icons.home_outlined, 'Beranda'),
                      (Icons.key_outlined, 'Kamar'),
                      (Icons.receipt_long_outlined, 'Tagihan'),
                      (Icons.schedule, 'Pengajuan'),
                      (Icons.chat_bubble_outline, 'Chat'),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
