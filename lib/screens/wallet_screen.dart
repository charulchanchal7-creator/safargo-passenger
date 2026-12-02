import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../state/passenger_controller.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final _customAmountCtrl = TextEditingController();
  final _utrAmountCtrl = TextEditingController();
  final _utrCtrl = TextEditingController();
  String? _amountError;
  bool _submittingUtr = false;

  @override
  void dispose() {
    _customAmountCtrl.dispose();
    _utrAmountCtrl.dispose();
    _utrCtrl.dispose();
    super.dispose();
  }

  Future<void> _addAmount(int amount) async {
    if (amount < 10 || amount > 10000) {
      setState(() {
        _amountError = 'Enter amount between ₹10 and ₹10,000.';
      });
      return;
    }
    setState(() {
      _amountError = null;
      _utrAmountCtrl.text = amount.toString();
    });
    final err = await context.read<PassengerController>().payViaUpiApp(
          amount: amount,
          note: 'GoTurant Wallet Topup +₹$amount',
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            err ??
                'After completing UPI transfer, enter your 12-digit UTR below so Admin credits your wallet.',
          ),
        ),
      );
    }
  }

  Future<void> _submitUtr() async {
    final amt = int.tryParse(_utrAmountCtrl.text.trim()) ?? 0;
    final utr = _utrCtrl.text.trim();
    setState(() => _submittingUtr = true);
    final err = await context
        .read<PassengerController>()
        .submitWalletTopupUtr(amount: amt, utrNumber: utr);
    if (!mounted) return;
    setState(() => _submittingUtr = false);
    if (err == null) {
      _utrCtrl.clear();
      _utrAmountCtrl.clear();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          err ?? 'UTR submitted! Office Admin will verify & credit your wallet shortly.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PassengerController>();
    final balance = ctrl.profile?.walletBalance ?? 0;

    return RefreshIndicator(
      onRefresh: ctrl.refreshHistoryAndWallet,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: ctrl.isDark ? AppTheme.darkCard : AppTheme.charcoal,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppTheme.primaryYellow.withAlpha(ctrl.isDark ? 140 : 40),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'GoTurant Wallet Balance',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Text(
                  '₹$balance',
                  style: const TextStyle(
                    color: AppTheme.primaryYellow,
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Step 1: Pay Real Money to Company UPI',
                  style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final amt in [100, 200, 500])
                      ElevatedButton(
                        onPressed: () => _addAmount(amt),
                        child: Text('+ ₹$amt'),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Custom Amount (Min ₹10 – Max ₹10,000)',
                  style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _customAmountCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(
                            color: AppTheme.charcoal,
                            fontWeight: FontWeight.w800),
                        decoration: InputDecoration(
                          prefixText: '₹ ',
                          prefixStyle: const TextStyle(
                            color: AppTheme.charcoal,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                          hintText: 'e.g. 150',
                          hintStyle: const TextStyle(
                            color: Colors.black38,
                            fontWeight: FontWeight.w500,
                          ),
                          fillColor: Colors.white,
                          errorText: _amountError,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () {
                        final parsed =
                            int.tryParse(_customAmountCtrl.text.trim()) ?? 0;
                        _addAmount(parsed);
                      },
                      child: const Text('Pay UPI'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Step 2: Submit Real UPI UTR Number (No Fake Credits)',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Paid via GPay/PhonePe/Paytm? Enter the paid amount & 12-digit UTR/Ref number to credit wallet after verification.',
                    style: TextStyle(fontSize: 12, color: AppTheme.mutedText),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      SizedBox(
                        width: 110,
                        child: TextField(
                          controller: _utrAmountCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Paid ₹',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _utrCtrl,
                          decoration: const InputDecoration(
                            labelText: '12-digit UTR / Ref No.',
                            hintText: 'e.g. 412345678901',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _submittingUtr ? null : _submitUtr,
                      icon: const Icon(Icons.verified_outlined),
                      label: Text(_submittingUtr
                          ? 'Submitting...'
                          : 'Submit UTR for Wallet Credit'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (ctrl.topupRequests.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'Top-Up Verification Requests',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            for (final req in ctrl.topupRequests)
              Card(
                child: ListTile(
                  leading: Icon(
                    req['status'] == 'approved'
                        ? Icons.check_circle
                        : (req['status'] == 'rejected'
                            ? Icons.cancel
                            : Icons.hourglass_top),
                    color: req['status'] == 'approved'
                        ? AppTheme.ecoGreen
                        : (req['status'] == 'rejected'
                            ? AppTheme.dangerRed
                            : AppTheme.primaryYellowDark),
                  ),
                  title: Text('₹${req['amount']} • UTR ${req['utr_number']}'),
                  trailing: Text(
                    req['status'].toString().toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
          ],
          const SizedBox(height: 18),
          const Text(
            'Wallet Transactions',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (ctrl.walletTxns.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No wallet transactions yet.'),
              ),
            )
          else
            for (final tx in ctrl.walletTxns)
              Card(
                child: ListTile(
                  leading: Icon(
                    tx['tx_type'] == 'credit'
                        ? Icons.arrow_downward
                        : Icons.arrow_upward,
                    color: tx['tx_type'] == 'credit'
                        ? AppTheme.ecoGreen
                        : AppTheme.dangerRed,
                  ),
                  title: Text((tx['title'] ?? '').toString(),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  trailing: Text(
                    '${tx['tx_type'] == 'credit' ? '+' : '-'}₹${tx['amount']}',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: tx['tx_type'] == 'credit'
                          ? AppTheme.ecoGreen
                          : AppTheme.dangerRed,
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
