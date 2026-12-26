import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_config.dart';
import '../models/artisan_model.dart';
import '../models/payment_model.dart';
import '../themes/app_colors.dart';

/// Result handed back when the client completes checkout.
class PaymentResult {
  const PaymentResult({required this.method, this.channel});

  final String method;
  final String? channel;
}

/// Simulated payment gateway, laid out the way a hosted checkout does it:
/// the channels run down the left, the selected channel's form fills the
/// right. Nothing is charged — any well-formed input succeeds.
class PaymentGatewayDialog extends StatefulWidget {
  const PaymentGatewayDialog({
    super.key,
    required this.amount,
    required this.email,
    this.artisan,
  });

  final double amount;
  final String email;

  /// Supplies the bank details shown on the Transfer channel.
  final ArtisanModel? artisan;

  /// Returns the chosen method/channel, or null if the client backed out.
  static Future<PaymentResult?> show(
    BuildContext context, {
    required double amount,
    required String email,
    ArtisanModel? artisan,
  }) {
    return showDialog<PaymentResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          PaymentGatewayDialog(amount: amount, email: email, artisan: artisan),
    );
  }

  @override
  State<PaymentGatewayDialog> createState() => _PaymentGatewayDialogState();
}

class _PaymentGatewayDialogState extends State<PaymentGatewayDialog> {
  String _channel = PaymentChannels.card;
  bool _processing = false;

  final _cardNumber = TextEditingController();
  final _cardExpiry = TextEditingController();
  final _cardCvv = TextEditingController();
  final _otp = TextEditingController();

  late final String _reference;
  late final String _transferCode;

  @override
  void initState() {
    super.initState();
    final rand = Random();
    _reference = 'AH-${List.generate(8, (_) => rand.nextInt(10)).join()}';
    // Transfer instructions quote a one-off code so the artisan can match the
    // payment to this booking.
    _transferCode = 'PAY-${List.generate(6, (_) => rand.nextInt(10)).join()}';
  }

  @override
  void dispose() {
    _cardNumber.dispose();
    _cardExpiry.dispose();
    _cardCvv.dispose();
    _otp.dispose();
    super.dispose();
  }

  String get _amountLabel =>
      '${AppConfig.currencySymbol}${widget.amount.toStringAsFixed(0)}';

  /// Any input is accepted, but the client must actually fill the form in.
  bool get _canPay {
    switch (_channel) {
      case PaymentChannels.card:
        return _cardNumber.text.trim().isNotEmpty &&
            _cardExpiry.text.trim().isNotEmpty &&
            _cardCvv.text.trim().isNotEmpty;
      case PaymentChannels.otp:
        return _otp.text.trim().isNotEmpty;
      case PaymentChannels.transfer:
        return true; // Client confirms once they've sent the transfer.
      default:
        return false;
    }
  }

  Future<void> _pay() async {
    if (!_canPay || _processing) return;
    setState(() => _processing = true);
    // Brief pause so the flow reads like a real gateway round-trip.
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    Navigator.pop(
      context,
      PaymentResult(method: PaymentMethods.online, channel: _channel),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 640;

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _header(context),
            const Divider(height: 1),
            Expanded(
              child: isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(width: 190, child: _channelList()),
                        const VerticalDivider(width: 1),
                        Expanded(child: _channelForm()),
                      ],
                    )
                  // On a phone the two panes stack instead of sitting side by side.
                  : Column(
                      children: [
                        SizedBox(
                          height: 76,
                          child: _channelList(horizontal: true),
                        ),
                        const Divider(height: 1),
                        Expanded(child: _channelForm()),
                      ],
                    ),
            ),
            const Divider(height: 1),
            _footer(context),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.lock_rounded,
              size: 18,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.email,
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Pay $_amountLabel',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Cancel payment',
            icon: const Icon(Icons.close_rounded),
            onPressed: _processing ? null : () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _channelList({bool horizontal = false}) {
    const channels = [
      (PaymentChannels.card, 'Card', Icons.credit_card_rounded),
      (PaymentChannels.transfer, 'Transfer', Icons.account_balance_rounded),
      (PaymentChannels.otp, 'OTP / USSD', Icons.dialpad_rounded),
    ];

    final tiles = channels.map((c) {
      final selected = _channel == c.$1;
      return _ChannelTile(
        label: c.$2,
        icon: c.$3,
        selected: selected,
        horizontal: horizontal,
        onTap: _processing ? null : () => setState(() => _channel = c.$1),
      );
    }).toList();

    if (horizontal) {
      return ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        children: tiles,
      );
    }
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: tiles,
    );
  }

  Widget _channelForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: switch (_channel) {
        PaymentChannels.card => _cardForm(),
        PaymentChannels.transfer => _transferForm(),
        _ => _otpForm(),
      },
    );
  }

  Widget _cardForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Card details',
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _cardNumber,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(19),
          ],
          decoration: const InputDecoration(
            labelText: 'Card number',
            hintText: '0000 0000 0000 0000',
            prefixIcon: Icon(Icons.credit_card_rounded),
            border: OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _cardExpiry,
                keyboardType: TextInputType.datetime,
                inputFormatters: [LengthLimitingTextInputFormatter(5)],
                decoration: const InputDecoration(
                  labelText: 'Expiry',
                  hintText: 'MM/YY',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _cardCvv,
                keyboardType: TextInputType.number,
                obscureText: true,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                decoration: const InputDecoration(
                  labelText: 'CVV',
                  hintText: '123',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _noticeBox(
          'Your card details are encrypted and never stored on the device.',
        ),
      ],
    );
  }

  Widget _transferForm() {
    final artisan = widget.artisan;
    final hasBank = artisan?.hasBankDetails ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bank transfer',
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'Send exactly $_amountLabel to the account below.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 14),
        if (!hasBank)
          _noticeBox(
            'This artisan has not added bank details yet. Choose Card, OTP, '
            'or pay with cash instead.',
            isWarning: true,
          )
        else ...[
          _detailRow('Bank', artisan!.bankName),
          _detailRow(
            'Account number',
            artisan.bankAccountNumber,
            copyable: true,
          ),
          _detailRow(
            'Account name',
            artisan.bankAccountName.isNotEmpty
                ? artisan.bankAccountName
                : artisan.businessName,
          ),
          _detailRow('Amount', _amountLabel),
          _detailRow('Reference code', _transferCode, copyable: true),
          const SizedBox(height: 12),
          _noticeBox(
            'Quote the reference code so $_transferCode can be matched to this '
            'booking. Tap "Pay" once you have sent it.',
          ),
        ],
      ],
    );
  }

  Widget _otpForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'OTP / USSD',
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'Dial *000*$_transferCode# then enter the code you receive.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _otp,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          decoration: const InputDecoration(
            labelText: 'One-time password',
            hintText: '123456',
            prefixIcon: Icon(Icons.password_rounded),
            border: OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        _noticeBox('Enter the code from your banking app to authorise.'),
      ],
    );
  }

  Widget _detailRow(String label, String value, {bool copyable = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (copyable)
            IconButton(
              tooltip: 'Copy',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.copy_rounded, size: 16),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('$label copied')));
              },
            ),
        ],
      ),
    );
  }

  Widget _noticeBox(String text, {bool isWarning = false}) {
    final color = isWarning ? AppColors.warning : AppColors.info;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isWarning ? Icons.warning_amber_rounded : Icons.info_outline,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }

  Widget _footer(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Ref: $_reference',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          FilledButton.icon(
            onPressed: (_canPay && !_processing) ? _pay : null,
            icon: _processing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.lock_rounded, size: 16),
            label: Text(_processing ? 'Processing…' : 'Pay $_amountLabel'),
          ),
        ],
      ),
    );
  }
}

class _ChannelTile extends StatelessWidget {
  const _ChannelTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.horizontal = false,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: horizontal
          ? const EdgeInsets.symmetric(horizontal: 16, vertical: 10)
          : const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      margin: horizontal ? const EdgeInsets.only(right: 8) : EdgeInsets.zero,
      decoration: BoxDecoration(
        color: selected
            ? AppColors.primary.withValues(alpha: 0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(horizontal ? 10 : 0),
        border: horizontal
            ? Border.all(
                color: selected
                    ? AppColors.primary
                    : Theme.of(context).dividerColor,
              )
            : Border(
                left: BorderSide(
                  width: 3,
                  color: selected ? AppColors.primary : Colors.transparent,
                ),
              ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 18,
            color: selected ? AppColors.primary : Theme.of(context).hintColor,
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
              color: selected ? AppColors.primary : null,
            ),
          ),
        ],
      ),
    );

    return InkWell(onTap: onTap, child: content);
  }
}
