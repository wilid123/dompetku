import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/format.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../widgets/receipt_image.dart';
import '../../widgets/ui_kit.dart';
import 'txn_form_screen.dart';

class TxnDetailScreen extends StatefulWidget {
  final int txnId;
  const TxnDetailScreen({super.key, required this.txnId});

  @override
  State<TxnDetailScreen> createState() => _TxnDetailScreenState();
}

class _TxnDetailScreenState extends State<TxnDetailScreen> {
  final _repo = Repository.instance;
  Txn? _txn;
  List<Attachment> _attachments = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final t = await _repo.transaction(widget.txnId);
    final atts = t == null ? <Attachment>[] : await _repo.attachments(t.id!);
    if (!mounted) return;
    setState(() {
      _txn = t;
      _attachments = atts;
      _loading = false;
    });
  }

  Future<void> _edit() async {
    if (_txn == null) return;
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => TxnFormScreen(existing: _txn)),
    );
    if (ok == true) _load();
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: const Text('Transaksi beserta foto buktinya akan dihapus permanen.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.expense,
              minimumSize: const Size(88, 42),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true || _txn == null) return;
    await _repo.deleteTransaction(_txn!.id!);
    AppState.instance.dataChanged();
    if (mounted) Navigator.pop(context, true);
  }

  void _openZoom(String path) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: const Text('Bukti Tagihan'),
            actions: [
              if (!kIsWeb)
                IconButton(
                  icon: const Icon(Icons.share_rounded),
                  onPressed: () => SharePlus.instance
                      .share(ShareParams(files: [XFile(path)])),
                ),
            ],
          ),
          body: Center(
            child: InteractiveViewer(child: ReceiptImage(source: path, fit: BoxFit.contain)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = _txn;
    return Scaffold(
      body: SoftBlueHeaderBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Row(
                  children: [
                    CircleIconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Text(
                        'Detail Transaksi',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (t != null)
                      CircleIconButton(
                        icon: Icons.edit_rounded,
                        onTap: _edit,
                      )
                    else
                      const SizedBox(width: 44),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : t == null
                        ? const Center(child: Text('Transaksi tidak ditemukan'))
                        : ListView(
                            padding: const EdgeInsets.all(20),
                            children: [
                              SoftCard(
                                child: Column(
                                  children: [
                                    Container(
                                      width: 58,
                                      height: 58,
                                      decoration: BoxDecoration(
                                        color: Color(t.categoryColor)
                                            .withValues(alpha: 0.15),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(iconFor(t.categoryIcon),
                                          color: Color(t.categoryColor),
                                          size: 28),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      t.categoryName,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      rupiahSigned(t.amount,
                                          income: t.isIncome),
                                      style: TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.w800,
                                        color: t.isIncome
                                            ? AppColors.income
                                            : AppColors.expense,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: t.isIncome
                                            ? AppColors.incomePastel
                                            : AppColors.expensePastel,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        t.type.labelLong,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12.5,
                                          color: t.isIncome
                                              ? AppColors.income
                                              : AppColors.expense,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              SoftCard(
                                child: Column(
                                  children: [
                                    _DetailRow('Tanggal', fmtDateTime(t.date)),
                                    const Divider(height: 22),
                                    _DetailRow(
                                      'Metode',
                                      t.paymentMethodName.isEmpty
                                          ? '-'
                                          : t.paymentMethodName,
                                    ),
                                    const Divider(height: 22),
                                    _DetailRow(
                                      'Catatan',
                                      t.note.isEmpty ? '-' : t.note,
                                    ),
                                  ],
                                ),
                              ),
                              if (_attachments.isNotEmpty) ...[
                                const SizedBox(height: 18),
                                const Text('Bukti Tagihan',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15)),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: _attachments.map((a) {
                                    return GestureDetector(
                                      onTap: () => _openZoom(a.filePath),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(18),
                                        child: ReceiptImage(
                                          source: a.filePath,
                                          width: 104,
                                          height: 104,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                              const SizedBox(height: 26),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.expense,
                                        side: const BorderSide(
                                            color: AppColors.expense),
                                        minimumSize: const Size.fromHeight(50),
                                      ),
                                      onPressed: _delete,
                                      icon: const Icon(Icons.delete_outline_rounded),
                                      label: const Text('Hapus'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: FilledButton.icon(
                                      onPressed: _edit,
                                      icon: const Icon(Icons.edit_rounded),
                                      label: const Text('Edit'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 90,
          child: Text(
            label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 13.5,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ),
      ],
    );
  }
}
