import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'format.dart';
import 'ilustrasi.dart';
import 'models.dart';
import 'theme.dart';

/// Komponen dasar yang meniru kelas CSS di prototype (.card, .btn, .badge, .seg, dll).

class KCard extends StatelessWidget {
  final Widget child;
  final bool tint;
  final bool plain;
  final EdgeInsetsGeometry padding;
  final CrossAxisAlignment? align;
  const KCard({super.key, required this.child, this.tint = false, this.plain = false, this.padding = const EdgeInsets.all(16), this.align});

  /// Kartu berisi beberapa baris dengan jarak 10 px seperti `.card { gap: 10px }`.
  static Widget col(
    List<Widget> children, {
    bool tint = false,
    bool plain = false,
    CrossAxisAlignment align = CrossAxisAlignment.stretch,
  }) => KCard(
    tint: tint,
    plain: plain,
    child: Column(crossAxisAlignment: align, children: gap(children, 10)),
  );

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: plain ? Colors.transparent : (tint ? K.accentSoft : K.surface),
      borderRadius: BorderRadius.circular(K.rCard),
      border: Border.all(color: tint ? K.tintLine : K.line),
    ),
    child: child,
  );
}

/// Sisipkan jarak di antara widget, seperti CSS `gap`.
List<Widget> gap(List<Widget> items, double g) {
  final out = <Widget>[];
  for (final w in items) {
    if (out.isNotEmpty) out.add(SizedBox(height: g));
    out.add(w);
  }
  return out;
}

/// Isi layar: padding 4/16/24 dan jarak antar blok 12 px seperti `.view`.
class KView extends StatelessWidget {
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  const KView({super.key, required this.children, this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: gap(children, 12),
    );
    return onRefresh == null ? list : RefreshIndicator(onRefresh: onRefresh!, color: K.accent, child: list);
  }
}

class Eyebrow extends StatelessWidget {
  final String text;
  const Eyebrow(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontSize: 12, color: K.muted, fontWeight: FontWeight.w500),
  );
}

class Muted extends StatelessWidget {
  final String text;
  final TextAlign? align;
  const Muted(this.text, {super.key, this.align});
  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    style: const TextStyle(fontSize: 13, color: K.muted, height: 1.45),
  );
}

class H2 extends StatelessWidget {
  final String text;
  const H2(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -.2));
}

class H3 extends StatelessWidget {
  final String text;
  const H3(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700));
}

/// Nominal besar (.amount), angka tabular.
class Amount extends StatelessWidget {
  final int value;
  final bool small;
  const Amount(this.value, {super.key, this.small = false});
  @override
  Widget build(BuildContext context) => Text(
    rp(value),
    style: TextStyle(
      fontSize: small ? 20 : 30,
      fontWeight: FontWeight.w700,
      letterSpacing: -.5,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}

enum BadgeKind { ok, warn, bad, neutral }

class KBadge extends StatelessWidget {
  final String text;
  final BadgeKind kind;
  const KBadge(this.text, this.kind, {super.key});

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (kind) {
      BadgeKind.ok => (K.ok, K.okBg),
      BadgeKind.warn => (K.warn, K.warnBg),
      BadgeKind.bad => (K.bad, K.badBg),
      BadgeKind.neutral => (K.muted, K.neutralBg),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(
        text,
        maxLines: 1,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Label status tagihan: kuning belum/menunggu, hijau lunas, merah ditolak/denda.
KBadge badgeTagihan(Tagihan t) => switch (t.status) {
  StatusTagihan.lunas => const KBadge('Lunas', BadgeKind.ok),
  StatusTagihan.menunggu => const KBadge('Menunggu konfirmasi', BadgeKind.warn),
  StatusTagihan.ditolak => const KBadge('Ditolak', BadgeKind.bad),
  StatusTagihan.terbit => t.menunggak() ? const KBadge('Terlambat', BadgeKind.bad) : const KBadge('Belum dibayar', BadgeKind.warn),
};

KBadge badgeBayar(Pembayaran p) => switch (p.status) {
  StatusBayar.lunas => const KBadge('Lunas', BadgeKind.ok),
  StatusBayar.menunggu => const KBadge('Perlu dicek', BadgeKind.warn),
  StatusBayar.ditolak => const KBadge('Ditolak', BadgeKind.bad),
};

enum _BtnKind { primary, secondary, danger, quiet }

class KButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final _BtnKind _kind;
  final bool busy;

  const KButton.primary(this.label, {super.key, this.onPressed, this.icon, this.busy = false}) : _kind = _BtnKind.primary;
  const KButton.secondary(this.label, {super.key, this.onPressed, this.icon, this.busy = false}) : _kind = _BtnKind.secondary;
  const KButton.danger(this.label, {super.key, this.onPressed, this.icon, this.busy = false}) : _kind = _BtnKind.danger;
  const KButton.quiet(this.label, {super.key, this.onPressed, this.icon, this.busy = false}) : _kind = _BtnKind.quiet;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, side) = switch (_kind) {
      _BtnKind.primary => (K.accent, Colors.white, BorderSide.none),
      _BtnKind.secondary => (K.surface, K.ink, const BorderSide(color: K.line)),
      _BtnKind.danger => (K.dangerBg, K.bad, const BorderSide(color: K.dangerLine)),
      _BtnKind.quiet => (Colors.transparent, K.secondary, BorderSide.none),
    };
    final child = busy
        ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: fg))
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
              Flexible(child: Text(label, textAlign: TextAlign.center)),
            ],
          );
    final quiet = _kind == _BtnKind.quiet;
    return SizedBox(
      width: quiet ? null : double.infinity,
      child: TextButton(
        onPressed: busy ? null : onPressed,
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size(0, quiet ? 44 : 48)),
          padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: quiet ? 8 : 16)),
          backgroundColor: WidgetStateProperty.resolveWith((s) {
            if (s.contains(WidgetState.disabled)) return _kind == _BtnKind.primary ? K.neutralBg : bg;
            if (s.contains(WidgetState.pressed) && _kind == _BtnKind.primary) return K.accentDark;
            return bg;
          }),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? K.muted : fg,
          ),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.rControl), side: side)),
          textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: K.font, fontWeight: FontWeight.w600, fontSize: 15)),
          animationDuration: const Duration(milliseconds: 140),
        ),
        child: child,
      ),
    );
  }
}

class BtnRow extends StatelessWidget {
  final List<Widget> children;
  const BtnRow(this.children, {super.key});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: gap(children, 8));
}

/// Baris label-nilai (.row) dengan nilai tebal tabular.
class KvRow extends StatelessWidget {
  final String label;
  final String value;
  final bool total;
  final bool eyebrow;
  final Color? valueColor;
  const KvRow(this.label, this.value, {super.key, this.total = false, this.eyebrow = false, this.valueColor});

  @override
  Widget build(BuildContext context) {
    // Seperti .row { justify-content: space-between }: label di kiri, nilai rata kanan.
    final row = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Flexible(
          child: Text(
            label,
            style: eyebrow
                ? const TextStyle(fontSize: 12, color: K.muted, fontWeight: FontWeight.w500)
                : TextStyle(fontWeight: total ? FontWeight.w700 : FontWeight.w400),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontWeight: total ? FontWeight.w700 : FontWeight.w600,
              color: valueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
    if (!total) return row;
    return Container(
      padding: const EdgeInsets.only(top: 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: K.line)),
      ),
      child: row,
    );
  }
}

class KvRows extends StatelessWidget {
  final List<Widget> rows;
  const KvRows(this.rows, {super.key});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: gap(rows, 8));
}

/// Rincian tagihan: sewa, air, wifi, (denda), total.
class RincianTagihan extends StatelessWidget {
  final Tagihan t;
  const RincianTagihan(this.t, {super.key});
  @override
  Widget build(BuildContext context) {
    final denda = t.denda();
    return KvRows([
      KvRow('Sewa kamar ${t.kamarNomor}', rp(t.sewa)),
      KvRow('Air', rp(t.air)),
      KvRow('Wifi ${t.wifiMbps} Mbps', rp(t.wifi)),
      if (denda > 0) KvRow('Denda keterlambatan', rp(denda), valueColor: K.bad),
      KvRow('Total', rp(t.total + denda), total: true),
    ]);
  }
}

enum BannerKind { warn, bad, ok }

class KBanner extends StatelessWidget {
  final String text;
  final BannerKind kind;
  final IconData icon;
  const KBanner(this.text, {super.key, this.kind = BannerKind.warn, this.icon = Icons.schedule});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (kind) {
      BannerKind.warn => (K.warnBg, K.warnInk),
      BannerKind.bad => (K.badBg, K.badInk),
      BannerKind.ok => (K.okBg, const Color(0xFF1E5229)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(K.rControl)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 18, color: fg),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: TextStyle(color: fg, fontSize: 13, height: 1.45)),
          ),
        ],
      ),
    );
  }
}

/// Tab segmen (.seg) untuk filter.
class KSeg<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;
  const KSeg({super.key, required this.options, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(color: K.segBg, borderRadius: BorderRadius.circular(K.rControl)),
    child: Row(
      children: [
        for (final (v, label) in options)
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(v),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: v == value ? K.surface : Colors.transparent, borderRadius: BorderRadius.circular(9)),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: v == value ? K.ink : K.muted),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Indikator langkah (.steps) pada alur gabung dan penyiapan kos.
class StepsBar extends StatelessWidget {
  final int total;
  final int done;
  const StepsBar(this.done, this.total, {super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          for (var i = 0; i < total; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(color: i < done ? K.accent : K.stepOff, borderRadius: BorderRadius.circular(999)),
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: 8),
      Muted('Langkah $done dari $total'),
    ],
  );
}

/// Indikator empat tahap status pembayaran: Terbit, Dibayar, Konfirmasi, Lunas.
class StatusStepper extends StatelessWidget {
  final Tagihan t;
  const StatusStepper(this.t, {super.key});

  @override
  Widget build(BuildContext context) {
    final label = ['Terbit', 'Dibayar', 'Konfirmasi', 'Lunas'];
    // Jumlah tahap yang sudah selesai.
    final done = switch (t.status) {
      StatusTagihan.terbit => 1,
      StatusTagihan.menunggu => 2,
      StatusTagihan.ditolak => 1,
      StatusTagihan.lunas => 4,
    };
    final ditolak = t.status == StatusTagihan.ditolak;
    return Row(
      children: [
        for (var i = 0; i < 4; i++)
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Container(height: 2, color: i == 0 ? Colors.transparent : (i < done ? K.accent : K.stepOff))),
                    _dot(i, done, ditolak),
                    Expanded(child: Container(height: 2, color: i == 3 ? Colors.transparent : (i < done - 1 ? K.accent : K.stepOff))),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  ditolak && i == 1 ? 'Ditolak' : label[i],
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: ditolak && i == 1 ? K.bad : (i < done ? K.accent : (i == done ? K.ink : K.muted)),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _dot(int i, int done, bool ditolak) {
    final selesai = i < done;
    final sekarang = i == done && done < 4;
    if (ditolak && i == 1) {
      return Container(
        width: 20,
        height: 20,
        decoration: const BoxDecoration(color: K.bad, shape: BoxShape.circle),
        child: const Icon(Icons.close, size: 13, color: Colors.white),
      );
    }
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: selesai ? K.accent : K.surface,
        shape: BoxShape.circle,
        border: Border.all(color: selesai || sekarang ? K.accent : K.stepOff, width: 2),
      ),
      child: selesai ? const Icon(Icons.check, size: 13, color: Colors.white) : null,
    );
  }
}

class KAvatar extends StatelessWidget {
  final String text;
  final double size;
  final Uint8List? foto;
  const KAvatar(this.text, {super.key, this.size = 40, this.foto});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    clipBehavior: Clip.antiAlias,
    decoration: const BoxDecoration(color: K.accentSoft, shape: BoxShape.circle),
    child: foto != null
        ? Image.memory(foto!, width: size, height: size, fit: BoxFit.cover)
        : Text(
            text,
            style: TextStyle(color: K.accent, fontWeight: FontWeight.w700, fontSize: size * .35),
          ),
  );
}

/// Baris daftar (.list .item) dengan garis bawah.
class KListItem extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool chevron;
  final bool divider;
  const KListItem({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.chevron = false,
    this.divider = false,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      decoration: divider
          ? const BoxDecoration(
              border: Border(bottom: BorderSide(color: K.line)),
            )
          : null,
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: const TextStyle(fontSize: 13, color: K.muted)),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          if (chevron) const Icon(Icons.chevron_right, size: 20, color: K.muted),
        ],
      ),
    ),
  );
}

/// Daftar dengan garis pemisah di antara baris.
class KList extends StatelessWidget {
  final List<KListItem> items;
  const KList(this.items, {super.key});
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < items.length; i++)
        KListItem(
          leading: items[i].leading,
          title: items[i].title,
          subtitle: items[i].subtitle,
          trailing: items[i].trailing,
          onTap: items[i].onTap,
          chevron: items[i].chevron,
          divider: i < items.length - 1,
        ),
    ],
  );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String sub;
  final Widget? action;
  const EmptyState({super.key, required this.icon, required this.title, required this.sub, this.action});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
    child: Column(
      children: gap([
        const Ilustrasi(Gambar.kosong, height: 110),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        Muted(sub, align: TextAlign.center),
        ?action,
      ], 10),
    ),
  );
}

/// Kolom isian berlabel (.field).
class KField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;
  final TextInputType? keyboard;
  final bool password;
  final int maxLines;
  final int? maxLength;
  final bool readOnly;
  final List<TextInputFormatter>? formatters;
  final String? Function(String?)? validator;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final Widget? suffix;
  const KField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.keyboard,
    this.password = false,
    this.maxLines = 1,
    this.maxLength,
    this.readOnly = false,
    this.formatters,
    this.validator,
    this.onTap,
    this.onChanged,
    this.suffix,
  });

  @override
  State<KField> createState() => _KFieldState();
}

class _KFieldState extends State<KField> {
  bool _hide = true;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(widget.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      TextFormField(
        controller: widget.controller,
        keyboardType: widget.keyboard,
        obscureText: widget.password && _hide,
        maxLines: widget.password ? 1 : widget.maxLines,
        minLines: widget.maxLines > 1 ? 3 : 1,
        maxLength: widget.maxLength,
        readOnly: widget.readOnly,
        inputFormatters: widget.formatters,
        validator: widget.validator,
        onTap: widget.onTap,
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          hintText: widget.hint,
          counterText: '',
          suffixIcon: widget.password
              ? IconButton(
                  tooltip: _hide ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
                  icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: K.muted),
                  onPressed: () => setState(() => _hide = !_hide),
                )
              : widget.suffix,
        ),
      ),
      if (widget.helper != null) ...[const SizedBox(height: 6), Text(widget.helper!, style: const TextStyle(fontSize: 12, color: K.muted))],
    ],
  );
}

/// Pilihan berbentuk kartu (.choice) dengan radio.
class KChoice<T> extends StatelessWidget {
  final T value;
  final T? group;
  final ValueChanged<T> onChanged;
  final String title;
  final String? subtitle;
  final String? trailing;
  final bool enabled;
  final Widget? gambar;
  const KChoice({
    super.key,
    required this.value,
    required this.group,
    required this.onChanged,
    required this.title,
    this.subtitle,
    this.trailing,
    this.enabled = true,
    this.gambar,
  });

  @override
  Widget build(BuildContext context) {
    final on = value == group;
    return Opacity(
      opacity: enabled ? 1 : .6,
      child: GestureDetector(
        onTap: enabled ? () => onChanged(value) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: on ? K.accentSoft : K.surface,
            borderRadius: BorderRadius.circular(K.rCard),
            border: Border.all(color: on ? K.accent : K.line),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(on ? Icons.radio_button_checked : Icons.radio_button_unchecked, size: 20, color: on ? K.accent : K.muted),
              ),
              const SizedBox(width: 12),
              if (gambar != null) ...[gambar!, const SizedBox(width: 12)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: const TextStyle(fontSize: 13, color: K.muted)),
                    ],
                  ],
                ),
              ),
              if (trailing != null)
                Text(
                  trailing!,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()]),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kotak centang dalam kartu.
class KCheck extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final String text;
  const KCheck({super.key, required this.value, required this.onChanged, required this.text});
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => onChanged(!value),
    borderRadius: BorderRadius.circular(K.rControl),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: Checkbox(value: value, onChanged: (v) => onChanged(v ?? false)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(padding: const EdgeInsets.only(top: 2), child: Text(text)),
          ),
        ],
      ),
    ),
  );
}

/// Baris dengan sakelar (.toggle-row).
class ToggleRow extends StatelessWidget {
  final String title;
  final String sub;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool divider;
  const ToggleRow({super.key, required this.title, required this.sub, required this.value, this.onChanged, this.divider = true});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: divider
        ? const BoxDecoration(
            border: Border(bottom: BorderSide(color: K.line)),
          )
        : null,
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(sub, style: const TextStyle(fontSize: 13, color: K.muted)),
            ],
          ),
        ),
        Switch(value: value, onChanged: onChanged),
      ],
    ),
  );
}

/// Area foto kamar saat belum ada foto: bidang netral dengan keterangan jujur, tanpa gradien hiasan.
class FotoPlaceholder extends StatelessWidget {
  final String text;
  const FotoPlaceholder(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    height: 120,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: K.neutralBg,
      borderRadius: BorderRadius.circular(K.rCard),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.photo_camera_outlined, color: K.muted),
        const SizedBox(height: 6),
        Text(text, style: const TextStyle(color: K.muted, fontWeight: FontWeight.w600, fontSize: 13)),
      ],
    ),
  );
}

/// Bagian layar tanpa bingkai: judul, keterangan, lalu isinya.
/// Dipakai untuk formulir supaya kolom isian tidak terbungkus kartu di dalam kartu.
class KSection extends StatelessWidget {
  final String? title;
  final String? sub;
  final List<Widget> children;
  final double spacing;
  const KSection({super.key, this.title, this.sub, required this.children, this.spacing = 14});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (title != null) H3(title!),
      if (sub != null) ...[const SizedBox(height: 4), Muted(sub!)],
      if (title != null || sub != null) const SizedBox(height: 12),
      ...gap(children, spacing),
    ],
  );
}

/// Motif KosKita: label gantungan kunci kamar dengan lubang ring di kiri.
/// Muncul di setiap tempat yang menyebut satu kamar, supaya nomor kamar terbaca sebagai benda, bukan teks biasa.
class KunciKamar extends StatelessWidget {
  final String nomor;
  final double tinggi;
  const KunciKamar(this.nomor, {super.key, this.tinggi = 32});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Kamar $nomor',
    excludeSemantics: true,
    child: CustomPaint(
      painter: _LabelKunci(),
      child: Container(
        height: tinggi,
        constraints: BoxConstraints(minWidth: tinggi * 1.9),
        padding: EdgeInsets.only(left: tinggi * .62, right: tinggi * .32),
        alignment: Alignment.center,
        child: Text(
          nomor,
          style: TextStyle(
            fontSize: tinggi * .47,
            height: 1,
            fontWeight: FontWeight.w800,
            color: K.ink,
            letterSpacing: .2,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    ),
  );
}

class _LabelKunci extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final badan = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(h * .3));
    final lubang = Rect.fromCircle(center: Offset(h * .32, h / 2), radius: h * .11);
    final bentuk = Path.combine(PathOperation.difference, Path()..addRRect(badan), Path()..addOval(lubang));
    canvas.drawPath(bentuk, Paint()..color = K.tag);
    final garis = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = K.tagLine;
    canvas.drawRRect(badan.deflate(.6), garis);
    canvas.drawOval(lubang, garis);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Pesan singkat di bawah layar (toast di prototype).
void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), duration: const Duration(milliseconds: 2600)));
}

Future<void> salin(BuildContext context, String teks, {String? label}) async {
  await Clipboard.setData(ClipboardData(text: teks));
  if (context.mounted) toast(context, 'Disalin: ${label ?? teks}');
}

/// Dialog konfirmasi (dialog.confirm).
Future<bool> konfirmasi(
  BuildContext context, {
  required String judul,
  required String isi,
  required String ya,
  String tidak = 'Batal',
  bool bahaya = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0x731C1C1A),
    builder: (ctx) => Dialog(
      backgroundColor: K.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.rCard)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 310),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(judul, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Muted(isi),
              const SizedBox(height: 16),
              BtnRow([
                bahaya
                    ? KButton.danger(ya, onPressed: () => Navigator.pop(ctx, true))
                    : KButton.primary(ya, onPressed: () => Navigator.pop(ctx, true)),
                KButton.secondary(tidak, onPressed: () => Navigator.pop(ctx, false)),
              ]),
            ],
          ),
        ),
      ),
    ),
  );
  return r ?? false;
}

/// Tampilkan dialog loading selama [kerja] berjalan. Mengembalikan true kalau berhasil.
Future<bool> jalankan(BuildContext context, Future<void> Function() kerja, {String pesan = 'Menyimpan…'}) async {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: K.surface, borderRadius: BorderRadius.circular(K.rCard)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.6)),
              const SizedBox(width: 14),
              Text(
                pesan,
                style: const TextStyle(fontSize: 14, color: K.ink, decoration: TextDecoration.none),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  try {
    await kerja();
    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
    return true;
  } catch (e) {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      toast(context, 'Gagal: ${e is StateError ? e.message : e}');
    }
    return false;
  }
}

/// Tampilan saat data sedang dimuat atau gagal dimuat.
class Memuat extends StatelessWidget {
  const Memuat({super.key});
  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator());
}

class GagalMuat extends StatelessWidget {
  final Object? error;
  const GagalMuat(this.error, {super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Muted('Data belum bisa dimuat. Periksa koneksi internet.\n\n$error', align: TextAlign.center),
    ),
  );
}

/// StreamBuilder singkat: tampilkan loading/error otomatis.
/// Stream hanya dibuat ulang kalau [id] berubah, supaya tidak berlangganan ulang di tiap rebuild.
class Watch<T> extends StatefulWidget {
  final String id;
  final Stream<T> stream;
  final Widget Function(BuildContext context, T data) builder;
  const Watch(this.stream, {super.key, required this.id, required this.builder});

  @override
  State<Watch<T>> createState() => _WatchState<T>();
}

class _WatchState<T> extends State<Watch<T>> {
  late Stream<T> _stream = widget.stream;

  @override
  void didUpdateWidget(covariant Watch<T> old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) _stream = widget.stream;
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<T>(
    stream: _stream,
    builder: (context, snap) {
      if (snap.hasError) return GagalMuat(snap.error);
      // Data boleh null (misalnya tagihan belum terbit), jadi cek status koneksi, bukan hasData.
      if (snap.connectionState == ConnectionState.waiting && !snap.hasData) return const Memuat();
      return widget.builder(context, snap.data as T);
    },
  );
}

/// Pindah ke layar lain dengan transisi KosKita.
Future<T?> buka<T>(BuildContext context, Widget page) => Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

/// Kembali ke layar utama (tab) setelah alur selesai.
void keAwal(BuildContext context) => Navigator.of(context).popUntil((r) => r.isFirst);

/// Lembar bawah tanda berhasil (ilustrasi, judul, keterangan, satu tombol). Selesai ditutup lewat tombolnya.
Future<void> lembarBerhasil(BuildContext context, {required Gambar gambar, required String judul, required String isi, String tombol = 'Selesai'}) =>
    showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: K.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Ilustrasi(gambar, height: 150)),
              const SizedBox(height: 16),
              Text(judul, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -.3)),
              const SizedBox(height: 6),
              Muted(isi),
              const SizedBox(height: 18),
              KButton.primary(tombol, onPressed: () => Navigator.pop(ctx)),
            ],
          ),
        ),
      ),
    );
