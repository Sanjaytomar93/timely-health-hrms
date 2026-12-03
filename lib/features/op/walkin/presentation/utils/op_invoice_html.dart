import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Builds bill HTML the same way React `openBillingModal` + `buildBillHtml` do.
class OpInvoiceHtml {
  const OpInvoiceHtml._();

  static const _clinicAddress =
      'Flat No: 301, H.No: 1-68/22, Plot No. 54 & 55, Sri Sai Balaji Avenue, Arunodaya Colony, Madhapur, Hyderabad, Telangana-500081';
  static const _clinicContact = '90 1048 1048';
  static const _defaultPatientAddress =
      'Sri Sai Nagar, Madhapur, Hyderabad, Telangana 500081';
  static const _stampAsset = 'assets/images/op/company_stamp.png';
  static const _logoAsset = 'assets/images/op/timely_health_logo.png';

  static Future<String> build(Map<String, dynamic> booking) async {
    final stampBase64 = await _assetDataUri(_stampAsset);
    final logoBase64 = await _assetDataUri(_logoAsset);
    final items = _collectItems(booking);
    final gross = items.fold<double>(0, (s, i) => s + i.amount);
    final commissionPct =
        double.tryParse('${booking['referralCommission'] ?? 0}') ?? 0;
    final commission = (gross * commissionPct) / 100;
    final discount = _num(booking['discount']);
    final net =
        (gross - commission - discount).clamp(0, double.infinity).toDouble();
    final paid = _paidAmount(booking, net);
    final due = (net - paid).clamp(0, double.infinity).toDouble();
    final paymentType = _paymentType(booking);
    final invoiceNo = await _invoiceNumber(booking);
    final apptDate = _formatDate(
      booking['appointmentDate']?.toString() ?? booking['date']?.toString(),
    );
    final billedBy = await _billedBy();
    final title = (booking['patientTitle']?.toString() ?? '').trim();
    final name = (booking['patientName']?.toString() ?? 'N/A').trim();
    final patientName = '$title $name'.trim();
    final age = booking['patientAge']?.toString() ?? 'N/A';
    final gender = booking['patientGender']?.toString() ?? 'N/A';
    final phone = booking['patientPhone']?.toString() ?? 'N/A';
    final doctor = booking['doctorName']?.toString() ??
        (booking['slotDetails'] is Map
            ? (booking['slotDetails'] as Map)['doctorName']?.toString()
            : null) ??
        'N/A';
    final address = (booking['patientAddress']?.toString() ?? '').trim();
    final addressText =
        address.isNotEmpty ? address : _defaultPatientAddress;

    const rowCell =
        'padding:2px 6px;border-bottom:1px solid #ccc;font-size:10.5px;font-weight:normal;line-height:1.25;';
    final rows = StringBuffer();
    for (var i = 0; i < items.length; i++) {
      final it = items[i];
      rows.writeln('''
        <tr>
          <td style="$rowCell text-align:center;">${i + 1}</td>
          <td style="$rowCell text-align:left;">${_esc(it.name)}</td>
          <td style="$rowCell text-align:center;">₹ ${it.amount.toStringAsFixed(2)}</td>
          <td style="$rowCell text-align:center;">₹ 0.00</td>
          <td style="$rowCell text-align:left;padding-left:40px;">₹ ${it.amount.toStringAsFixed(2)}</td>
        </tr>''');
    }

    final logoImg = logoBase64.isNotEmpty
        ? '<img src="$logoBase64" alt="Logo"/>'
        : '';
    final watermarkImg = logoBase64.isNotEmpty
        ? '<img src="$logoBase64" alt="Watermark" class="watermark-img"/>'
        : '';
    final stampImg = stampBase64.isNotEmpty
        ? '<img src="$stampBase64" alt="Stamp"/>'
        : '';

    return '''
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8"/>
<title>Invoice_${_esc(name)}_$invoiceNo</title>
<style>
  @page { size: A4; margin: 0; }
  * { margin:0; padding:0; box-sizing:border-box; font-family: Arial, sans-serif; }
  html, body { background:#fff; margin:0; padding:0; width:210mm; display:block; }
  .a4-paper {
    width:210mm; height:147.6mm; background:#fff; color:#000;
    position:relative; overflow:hidden;
    display:flex; flex-direction:column; margin:0;
  }
  .content-wrapper {
    position:relative; z-index:1; display:flex; flex-direction:column;
    height:147.6mm; padding:5mm 5mm 2mm 5mm;
  }
  .watermark-img {
    position:absolute; top:50%; left:50%;
    transform:translate(-50%,-50%);
    width:80mm; opacity:0.08; z-index:0; pointer-events:none;
  }
  .header {
    display:flex; justify-content:space-between; align-items:flex-start;
    border-bottom:1px solid #ccc; padding-bottom:2px; margin-bottom:4px; position:relative;
  }
  .logo-section { width:160px; margin-top:5px; }
  .logo-section img { max-width:100%; max-height:55px; object-fit:contain; }
  .title-section { position:absolute; left:50%; transform:translateX(-50%); top:0; }
  .title-section h1 {
    font-size:16px; font-weight:bold; text-transform:uppercase;
    background-color:#1e3a8a; color:#fff; display:inline-block;
    padding:6px 25px; border-radius:25px; letter-spacing:1px;
  }
  .invoice-info {
    text-align:left; font-size:10px; line-height:1.4;
    font-weight:bold; margin-top:0; margin-right:40px;
  }
  .invoice-info div { margin-bottom:2px; }
  .invoice-info .inv-no, .invoice-info .gst-no { font-size:11.5px; }
  .bill-to-section { margin:2px 0 4px 0; }
  .bill-to-title {
    font-size:10px; font-weight:bold; color:#1e3a8a; text-transform:uppercase;
    border-bottom:1px solid #eee; padding-bottom:1px; margin-bottom:3px; letter-spacing:0.5px;
  }
  .bill-to-grid { display:flex; justify-content:space-between; }
  .bill-col-left {
    width:60%; padding-left:19px; display:flex; flex-direction:column;
    gap:2px; font-size:10px; font-weight:bold;
  }
  .bill-col-right {
    width:35%; padding-left:55px; display:flex; flex-direction:column;
    gap:2px; font-size:10px; font-weight:bold; align-items:flex-start;
  }
  .bill-field { display:flex; gap:4px; align-items:baseline; }
  .bill-field span { font-weight:normal; font-size:12px; }
  .bill-field .val-bold { font-weight:bold; font-size:12px; }
  .address-val {
    display:inline-block; max-width:220px; word-break:break-word;
    white-space:normal; line-height:1.2;
  }
  table { width:100%; border-collapse:collapse; }
  th {
    border-bottom:1px solid #333; border-top:1px solid #333;
    padding:4px; font-size:10px; font-weight:bold; text-align:center;
  }
  td { font-size:10px; padding:4px; text-align:center; }
  .calc-row td {
    padding:5px 4px; font-size:12px; font-weight:900;
    border-bottom:1px solid #ccc; border-top:1px solid #ccc;
    background:rgba(249,249,249,0.9); text-align:center;
  }
  .net-payable-text {
    text-align:center; font-weight:900; font-size:13px; color:#fff;
    background-color:#15803d; padding:4px 15px; border-radius:20px;
    margin-top:2px; display:inline-block; min-width:180px;
  }
  .due-box {
    font-size:11px; font-weight:900; text-align:right;
    margin-top:3px; color:#d32f2f; padding-right:12%;
  }
  .amount-words-box {
    font-size:10px; font-weight:bold; color:#333; margin-bottom:2px;
    max-width:250px; white-space:normal; word-wrap:break-word; line-height:1.3;
  }
  .bottom-section {
    display:flex; justify-content:space-between; align-items:flex-end; margin-top:4px;
  }
  .bottom-left-prep {
    display:flex; flex-direction:column; gap:2px;
    font-size:12px; font-weight:bold; padding-bottom:2px;
  }
  .stamp-section {
    text-align:center; display:flex; flex-direction:column;
    align-items:center; margin-bottom:0; position:relative; margin-right:40px;
  }
  .stamp-section img { width:120px; opacity:1; margin-bottom:-22px; }
  .stamp-section .sign-line {
    font-size:9px; font-weight:bold; width:150px; margin:0 auto; margin-top:-2px;
  }
  .stamp-section .company-name {
    font-size:8px; font-weight:bold; margin-top:0; color:#1e3a8a;
  }
  .footer { border-top:1px solid #ccc; margin-top:6px; padding-top:4px; font-size:10px; }
  .footer .address-line {
    font-size:11px; line-height:1.2; margin-bottom:4px; white-space:normal; width:100%; display:block;
  }
  .need-help-row {
    display:flex; justify-content:space-between; align-items:center;
    font-size:14.5px; color:#1e3a8a; padding-top:8px; padding-left:5px; padding-right:80px;
  }
  .need-help-row span { white-space:nowrap; }
  .need-help-row .label-title { font-weight:bold; font-size:14.5px; }
  .need-help-row .data-val { font-weight:bold; font-size:15px; }
</style>
</head>
<body>
  <div class="a4-paper">
    $watermarkImg
    <div class="content-wrapper">
      <div class="header">
        <div class="logo-section">$logoImg</div>
        <div class="title-section"><h1>BILL / INVOICE</h1></div>
        <div class="invoice-info">
          <div class="inv-no">Invoice No: $invoiceNo</div>
          <div>Date: $apptDate</div>
          <div class="gst-no">GST: 36AAJCT3528Q1ZN</div>
        </div>
      </div>

      <div class="bill-to-section">
        <div class="bill-to-title">Bill To</div>
        <div class="bill-to-grid">
          <div class="bill-col-left">
            <div class="bill-field">Name: <span class="val-bold">${_esc(patientName)}</span></div>
            <div class="bill-field">Address: <span class="address-val">${_esc(addressText)}</span></div>
          </div>
          <div class="bill-col-right">
            <div class="bill-field">Age/Gen: <span class="val-bold">$age years/$gender</span></div>
            <div class="bill-field">Phone: <span>${_esc(phone)}</span></div>
            <div class="bill-field">Doctor: <span>${_esc(doctor)}</span></div>
          </div>
        </div>
      </div>

      <table>
        <thead>
          <tr>
            <th style="width:8%;">S.No</th>
            <th style="width:40%; text-align:left;">Test/Services</th>
            <th style="width:18%;">Amount</th>
            <th style="width:15%;">Disc</th>
            <th style="width:19%; text-align:left; padding-left:45px;">Total</th>
          </tr>
        </thead>
        <tbody>
          $rows
          <tr class="calc-row">
            <td colspan="2" style="text-align:right;color:#555;">Total:</td>
            <td style="font-weight:normal;">₹ ${gross.toStringAsFixed(2)}</td>
            <td style="font-weight:bold;">₹ ${discount.toStringAsFixed(2)}</td>
            <td style="text-align:left;padding-left:40px;font-weight:bold;">₹ ${net.toStringAsFixed(2)}</td>
          </tr>
          <tr>
            <td colspan="5" style="padding-top:4px;border-bottom:none;">
              <div style="display:flex;justify-content:space-between;align-items:flex-start;width:100%;">
                <div style="width:50%;text-align:left;">
                  <div class="amount-words-box">
                    Amount in Words: <span style="font-weight:normal;">${_numberToWords(net)}</span>
                  </div>
                  <div style="font-size:10px;font-weight:bold;color:#333;">
                    Payment Type: <span style="font-weight:normal;">${_esc(paymentType)}</span>
                  </div>
                </div>
                <div style="width:50%;display:flex;flex-direction:column;align-items:flex-end;padding-right:3%;">
                  <div class="net-payable-text">Net Payable: ₹ ${net.toStringAsFixed(2)}</div>
                  <div class="due-box">Balance / Due: ₹ ${due.toStringAsFixed(2)}</div>
                </div>
              </div>
            </td>
          </tr>
        </tbody>
      </table>

      <div class="bottom-section">
        <div class="bottom-left-prep">
          <div style="display:flex;gap:20px;">
            <div>Prepared by: <span style="font-weight:normal;">${_esc(billedBy)}</span></div>
            <div>Amount Rcvd by: <span style="font-weight:normal;">${_esc(billedBy)}</span></div>
          </div>
        </div>
        <div class="stamp-section">
          $stampImg
          <div class="sign-line">Authorised Signatory</div>
          <div class="company-name">Timely HealthTech Pvt. LTD</div>
        </div>
      </div>

      <div class="footer">
        <div class="address-line">
          <b>Address:</b> <span style="font-weight:normal;">$_clinicAddress</span>
        </div>
        <div class="need-help-row">
          <span class="label-title">Need help?</span>
          <span>Call: <span class="data-val">$_clinicContact</span></span>
          <span>Email: <span class="data-val">support@timelyhealth.in</span></span>
          <span>Web: <span class="data-val">www.timelyhealth.in</span></span>
        </div>
      </div>
    </div>
  </div>
</body>
</html>
''';
  }

  static Future<String> _assetDataUri(String assetPath) async {
    try {
      final data = await rootBundle.load(assetPath);
      final bytes = data.buffer.asUint8List();
      final b64 = base64Encode(bytes);
      final mime = assetPath.toLowerCase().endsWith('.png')
          ? 'image/png'
          : 'image/jpeg';
      return 'data:$mime;base64,$b64';
    } catch (_) {
      return '';
    }
  }

  static List<_BillItem> _collectItems(Map<String, dynamic> booking) {
    final items = <_BillItem>[];

    final labItems = booking['labItems'];
    if (labItems is List) {
      for (final raw in labItems) {
        if (raw is! Map) continue;
        final name = (raw['name']?.toString() ?? 'Lab Test')
            .replaceAll(RegExp(r'\s*\d+$'), '')
            .trim();
        items.add(_BillItem(
          name: name.isEmpty ? 'Lab Test' : name,
          amount: _num(raw['price']),
        ));
      }
    }

    final services = _services(booking);
    for (final s in services) {
      final cat = _classify(s);
      final isReview = s['isReviewService'] == true;
      if (cat != 'clinic' && !isReview) continue;
      items.add(_BillItem(
        name: (s['name']?.toString() ?? 'Service').trim(),
        amount: _num(s['price']),
      ));
    }

    if (items.isEmpty) {
      final fallback = _num(booking['finalPayable']) > 0
          ? _num(booking['finalPayable'])
          : (_num(booking['finalPayableAmount']) > 0
              ? _num(booking['finalPayableAmount'])
              : (_num(booking['grandTotal']) > 0
                  ? _num(booking['grandTotal'])
                  : _num(booking['totalAmount'])));
      if (fallback > 0) {
        items.add(_BillItem(name: 'Consultation Fee', amount: fallback));
      }
    }
    return items;
  }

  static List<Map<String, dynamic>> _services(Map<String, dynamic> booking) {
    final a = booking['serviceItems'];
    final b = booking['services'];
    if (a is List && a.isNotEmpty) {
      return a.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (b is List && b.isNotEmpty) {
      return b.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return const [];
  }

  static String _classify(Map<String, dynamic> svc) {
    final cat =
        '${svc['category'] ?? svc['serviceCategory'] ?? svc['type'] ?? ''}'
            .toLowerCase();
    final name = '${svc['name'] ?? ''}'.toLowerCase();
    if (cat.contains('pharm') ||
        cat.contains('medic') ||
        name.contains('pharm') ||
        name.contains('medic')) {
      return 'pharmacy';
    }
    if (cat.contains('lab') ||
        cat.contains('test') ||
        cat.contains('diagnos') ||
        name.contains('lab') ||
        name.contains('test')) {
      return 'lab';
    }
    return 'clinic';
  }

  static double _paidAmount(Map<String, dynamic> booking, double net) {
    final status = (booking['paymentStatus']?.toString() ?? '').toLowerCase();
    if (status == 'paid') return net;
    final paid = _num(booking['amountPaid']);
    if (paid > 0) return paid > net ? net : paid;
    final cat = booking['categoryPayment'];
    if (cat is Map) {
      final sum = _num(cat['clinic'] is Map ? cat['clinic']['paidAmount'] : 0) +
          _num(cat['lab'] is Map ? cat['lab']['paidAmount'] : 0) +
          _num(cat['pharmacy'] is Map ? cat['pharmacy']['paidAmount'] : 0);
      return sum > net ? net : sum;
    }
    return 0;
  }

  static String _paymentType(Map<String, dynamic> booking) {
    final services = _services(booking);
    for (final s in services) {
      final m = (s['paymentMode']?.toString() ?? '').trim();
      if (m.isNotEmpty && m.toLowerCase() != 'n/a') return m;
    }
    final t = (booking['paymentType']?.toString() ?? '').trim();
    if (t.isEmpty) return 'N/A';
    return t[0].toUpperCase() + t.substring(1);
  }

  static Future<String> _invoiceNumber(Map<String, dynamic> booking) async {
    final prefs = await SharedPreferences.getInstance();
    var year = DateTime.now().year;
    final appt = booking['appointmentDate']?.toString();
    if (appt != null && appt.isNotEmpty) {
      final d = DateTime.tryParse(appt);
      if (d != null) year = d.year;
    }
    final bookingKey = booking['_id']?.toString() ??
        booking['id']?.toString() ??
        '${booking['patientName']}_${booking['appointmentDate']}_${booking['patientPhone']}';
    final bookingInvoiceKey = 'invoiceNo_$bookingKey';
    final existing = prefs.getString(bookingInvoiceKey);
    if (existing != null && existing.isNotEmpty) return existing;

    final invKey = 'invoiceCounter_$year';
    final current = (prefs.getInt(invKey) ?? 0) + 1;
    final no = 'TH$year${current.toString().padLeft(2, '0')}';
    await prefs.setString(bookingInvoiceKey, no);
    await prefs.setInt(invKey, current);
    return no;
  }

  static Future<String> _billedBy() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('employeeName')?.trim().isNotEmpty == true
        ? prefs.getString('employeeName')!.trim()
        : 'Admin';
  }

  static double _num(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse('$v') ?? 0;
  }

  static String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return 'N/A';
    final d = DateTime.tryParse(raw);
    if (d == null) return raw;
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yy = d.year.toString().substring(2);
    return '$dd/$mm/$yy';
  }

  static String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  static String _numberToWords(double num) {
    final n = num.round();
    if (n == 0) return 'Zero Rupees Only';
    const ones = [
      '',
      'One',
      'Two',
      'Three',
      'Four',
      'Five',
      'Six',
      'Seven',
      'Eight',
      'Nine',
      'Ten',
      'Eleven',
      'Twelve',
      'Thirteen',
      'Fourteen',
      'Fifteen',
      'Sixteen',
      'Seventeen',
      'Eighteen',
      'Nineteen',
    ];
    const tens = [
      '',
      '',
      'Twenty',
      'Thirty',
      'Forty',
      'Fifty',
      'Sixty',
      'Seventy',
      'Eighty',
      'Ninety',
    ];
    String convert(int x) {
      if (x < 20) return ones[x];
      if (x < 100) {
        return tens[x ~/ 10] + (x % 10 != 0 ? ' ${ones[x % 10]}' : '');
      }
      if (x < 1000) {
        return '${ones[x ~/ 100]} Hundred${x % 100 != 0 ? ' and ${convert(x % 100)}' : ''}';
      }
      if (x < 100000) {
        return '${convert(x ~/ 1000)} Thousand${x % 1000 != 0 ? ' ${convert(x % 1000)}' : ''}';
      }
      if (x < 10000000) {
        return '${convert(x ~/ 100000)} Lakh${x % 100000 != 0 ? ' ${convert(x % 100000)}' : ''}';
      }
      return '${convert(x ~/ 10000000)} Crore${x % 10000000 != 0 ? ' ${convert(x % 10000000)}' : ''}';
    }

    return '${convert(n)} Rupees Only';
  }
}

class _BillItem {
  const _BillItem({required this.name, required this.amount});
  final String name;
  final double amount;
}
