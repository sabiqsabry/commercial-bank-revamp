/// The system share sheet, for plain-text receipts.
library;

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'widgets.dart';

/// Same heading and "label: value" lines as the web receipt.
String receiptText(List<(String, String)> rows) => [
      'ComBank Digital — UNOFFICIAL concept receipt (demo data)',
      '',
      for (final (label, value) in rows) '$label: $value',
    ].join('\n');

/// [context] should be the button's own, which anchors the sheet on iPad.
Future<void> shareReceipt(BuildContext context, List<(String, String)> rows) async {
  final box = context.findRenderObject() as RenderBox?;
  try {
    await SharePlus.instance.share(ShareParams(
      text: receiptText(rows),
      subject: 'ComBank concept receipt (demo data)',
      sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    ));
  } catch (_) {
    if (context.mounted) toast(context, 'Sharing is not available on this device.');
  }
}
