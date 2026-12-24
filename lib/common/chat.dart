import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/models.dart';
import '../core/photo.dart';
import '../core/repo.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../penyewa/bayar.dart' show lihatFoto;
import '../penyewa/kos_saya.dart';
import '../penyewa/pengajuan.dart';
import '../penyewa/shell.dart';

/// Ruang chat antara satu penyewa dan pemilik kos. Pesan bisa ditandai keluhan dan diberi lampiran foto.
class ChatRoom extends StatefulWidget {
  final String kosId;
  final String ownerId;
  final String tenantId;
  final String tenantNama;
  final String kamarNomor;
  final bool bisaKeluhan;
  final bool modeKeluhanAwal;
  const ChatRoom({
    super.key,
    required this.kosId,
    required this.ownerId,
    required this.tenantId,
    required this.tenantNama,
    required this.kamarNomor,
    this.bisaKeluhan = false,
    this.modeKeluhanAwal = false,
  });

  @override
  State<ChatRoom> createState() => ChatRoomState();
}

class ChatRoomState extends State<ChatRoom> {
  final teks = TextEditingController();
  late bool keluhan = widget.modeKeluhanAwal;
  Uint8List? lampiran;
  bool kirim = false;

  String get threadId => Repo.idChat(widget.kosId, widget.tenantId);

  void aktifkanKeluhan() => setState(() => keluhan = true);

  @override
  void dispose() {
    teks.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    final isi = teks.text.trim();
    if (isi.isEmpty && lampiran == null) return;
    setState(() => kirim = true);
    try {
      await Repo.kirimPesan(
        kosId: widget.kosId,
        ownerId: widget.ownerId,
        tenantId: widget.tenantId,
        tenantNama: widget.tenantNama,
        kamarNomor: widget.kamarNomor,
        teks: isi,
        keluhan: keluhan,
        lampiran: lampiran,
      );
      teks.clear();
      setState(() {
        lampiran = null;
        keluhan = false;
      });
    } catch (e) {
      if (mounted) toast(context, 'Pesan gagal terkirim: $e');
    } finally {
      if (mounted) setState(() => kirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final saya = Repo.uid;
    return Column(
      children: [
        Expanded(
          child: Watch<List<Pesan>>(
            Repo.pesan(threadId),
            id: threadId,
            builder: (context, list) {
              if (list.isEmpty) {
                return const EmptyState(
                  icon: Icons.chat_bubble_outline,
                  title: 'Belum ada pesan',
                  sub: 'Tulis pesan, keluhan, atau permintaan. Percakapan tersimpan rapi di sini.',
                );
              }
              final balik = list.reversed.toList();
              return ListView.builder(
                reverse: true,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                itemCount: balik.length,
                itemBuilder: (context, i) => _Bubble(balik[i], saya: balik[i].dari == saya),
              );
            },
          ),
        ),
        if (lampiran != null)
          Container(
            color: K.surface,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(lampiran!, width: 48, height: 48, fit: BoxFit.cover),
                ),
                const SizedBox(width: 10),
                const Expanded(child: Muted('Foto terlampir')),
                IconButton(tooltip: 'Hapus lampiran', icon: const Icon(Icons.close), onPressed: () => setState(() => lampiran = null)),
              ],
            ),
          ),
        Container(
          decoration: const BoxDecoration(
            color: K.surface,
            border: Border(top: BorderSide(color: K.line)),
          ),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.bisaKeluhan)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilterChip(
                      label: const Text('Tandai sebagai keluhan'),
                      selected: keluhan,
                      onSelected: (v) => setState(() => keluhan = v),
                      selectedColor: K.warnBg,
                      checkmarkColor: K.warn,
                      side: const BorderSide(color: K.line),
                      backgroundColor: K.surface,
                    ),
                  ),
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Lampirkan foto',
                      icon: const Icon(Icons.attach_file, color: K.muted),
                      onPressed: () async {
                        final f = await PhotoPicker.pilih(context, judul: 'Lampirkan foto');
                        if (f != null) setState(() => lampiran = f);
                      },
                    ),
                    Expanded(
                      child: TextField(
                        controller: teks,
                        minLines: 1,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: keluhan ? 'Tulis keluhan' : 'Tulis pesan',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: const BorderSide(color: K.inputLine),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: const BorderSide(color: K.inputLine),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: const BorderSide(color: K.secondary, width: 2),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: IconButton.filled(
                        tooltip: 'Kirim pesan',
                        style: IconButton.styleFrom(backgroundColor: K.accent, foregroundColor: Colors.white),
                        onPressed: kirim ? null : _kirim,
                        icon: kirim
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.send_rounded, size: 20),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  final Pesan p;
  final bool saya;
  const _Bubble(this.p, {required this.saya});

  @override
  Widget build(BuildContext context) {
    final fg = saya ? Colors.white : K.ink;
    return Align(
      alignment: saya ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .78),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: saya ? K.accent : K.surface,
            border: saya ? null : Border.all(color: K.line),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(14),
              topRight: const Radius.circular(14),
              bottomLeft: Radius.circular(saya ? 14 : 4),
              bottomRight: Radius.circular(saya ? 4 : 14),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (p.keluhan)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    'Keluhan',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: saya ? K.warnBg : K.warn),
                  ),
                ),
              if (p.lampiran != null)
                GestureDetector(
                  onTap: () => lihatFoto(context, p.lampiran!),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(p.lampiran!, height: 160, fit: BoxFit.cover),
                    ),
                  ),
                ),
              if (p.teks.isNotEmpty) Text(p.teks, style: TextStyle(color: fg, fontSize: 14)),
              const SizedBox(height: 4),
              Text(p.waktu != null ? jam(p.waktu!) : 'Mengirim…', style: TextStyle(color: fg.withValues(alpha: .7), fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tab Chat penyewa: langsung ke percakapan dengan pemilik kos.
class ChatPenyewa extends StatefulWidget {
  final PenyewaData d;
  final bool sebagaiHalaman;
  const ChatPenyewa(this.d, {super.key, this.sebagaiHalaman = false});
  @override
  State<ChatPenyewa> createState() => _ChatPenyewaState();
}

class _ChatPenyewaState extends State<ChatPenyewa> {
  final room = GlobalKey<ChatRoomState>();

  Future<void> _ajukan() async {
    final d = widget.d;
    final pilih = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: K.surface,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const H2('Ajukan permintaan'),
              const SizedBox(height: 8),
              KList([
                KListItem(
                  title: 'Keringanan pembayaran',
                  subtitle: 'Perpanjangan waktu atau bayar sebagian',
                  chevron: true,
                  onTap: () => Navigator.pop(ctx, 'keringanan'),
                ),
                KListItem(
                  title: 'Pindah kamar',
                  subtitle: 'Pilih kamar tujuan dan tanggal pindah',
                  chevron: true,
                  onTap: () => Navigator.pop(ctx, 'pindah'),
                ),
                KListItem(title: 'Paket wifi', subtitle: 'Ganti kecepatan wifi', chevron: true, onTap: () => Navigator.pop(ctx, 'wifi')),
              ]),
            ],
          ),
        ),
      ),
    );
    if (!mounted || pilih == null) return;
    switch (pilih) {
      case 'keringanan':
        final t = await Repo.tagihanBulanIni(d.u.uid);
        if (!mounted) return;
        if (t == null) {
          toast(context, 'Tagihan bulan ini belum terbit.');
          return;
        }
        buka(context, AjukanKeringanan(d, t));
      case 'pindah':
        buka(context, PindahKamar(d));
      case 'wifi':
        buka(context, PaketWifiPenyewa(d));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            KAvatar(inisial(d.kos.namaPemilik), size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.kos.namaPemilik, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  Text(
                    'Pemilik ${d.kos.nama}',
                    style: const TextStyle(fontSize: 12, color: K.muted, fontWeight: FontWeight.w400),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Row(
              children: [
                Expanded(child: KButton.secondary('Kirim keluhan', onPressed: () => room.currentState?.aktifkanKeluhan())),
                const SizedBox(width: 8),
                Expanded(child: KButton.secondary('Ajukan permintaan', onPressed: _ajukan)),
              ],
            ),
          ),
          Expanded(
            child: ChatRoom(
              key: room,
              kosId: d.kos.id,
              ownerId: d.kos.ownerId,
              tenantId: d.u.uid,
              tenantNama: d.u.nama,
              kamarNomor: d.kamar.nomor,
              bisaKeluhan: true,
            ),
          ),
        ],
      ),
    );
  }
}

/// Daftar percakapan pemilik dengan semua penyewa.
class ChatListPemilik extends StatefulWidget {
  final Kos kos;
  const ChatListPemilik(this.kos, {super.key});
  @override
  State<ChatListPemilik> createState() => _ChatListPemilikState();
}

class _ChatListPemilikState extends State<ChatListPemilik> {
  String cari = '';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Chat Penyewa')),
    body: Watch<List<ChatThread>>(
      Repo.chatPemilik(widget.kos.ownerId),
      id: 'chat-pemilik/${widget.kos.ownerId}',
      builder: (context, list) {
        final q = cari.toLowerCase();
        final hasil = list.where((c) => '${c.tenantNama} kamar ${c.kamarNomor}'.toLowerCase().contains(q)).toList();
        return KView(
          children: [
            TextField(
              onChanged: (v) => setState(() => cari = v),
              decoration: const InputDecoration(
                hintText: 'Cari nama atau kamar',
                prefixIcon: Icon(Icons.search, color: K.muted),
              ),
            ),
            if (hasil.isEmpty)
              const EmptyState(
                icon: Icons.chat_bubble_outline,
                title: 'Belum ada percakapan',
                sub: 'Pesan dan keluhan dari penyewa akan tampil di sini.',
              )
            else
              KCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: KList([
                  for (final c in hasil)
                    KListItem(
                      leading: KAvatar(inisial(c.tenantNama)),
                      title: c.tenantNama,
                      subtitle: 'Kamar ${c.kamarNomor} · ${c.terakhir}',
                      trailing: Muted(c.terakhirPada == null ? '' : _kapan(c.terakhirPada!)),
                      onTap: () => buka(context, ChatPemilikRoom(thread: c, kos: widget.kos)),
                    ),
                ]),
              ),
          ],
        );
      },
    ),
  );

  String _kapan(DateTime t) {
    final now = DateTime.now();
    if (t.year == now.year && t.month == now.month && t.day == now.day) return jam(t);
    return tglPendek(t);
  }
}

class ChatPemilikRoom extends StatelessWidget {
  final ChatThread thread;
  final Kos kos;
  const ChatPemilikRoom({super.key, required this.thread, required this.kos});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(thread.tenantNama, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          Text(
            'Kamar ${thread.kamarNomor}',
            style: const TextStyle(fontSize: 12, color: K.muted, fontWeight: FontWeight.w400),
          ),
        ],
      ),
    ),
    body: ChatRoom(
      kosId: thread.kosId,
      ownerId: thread.ownerId,
      tenantId: thread.tenantId,
      tenantNama: thread.tenantNama,
      kamarNomor: thread.kamarNomor,
    ),
  );
}
