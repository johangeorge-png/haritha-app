// =============================================================================
// citizen_home.dart  — SINGLE FILE (UI only, no database yet)
// Sections: 1) colors  2) mock data  3) home page  4) feature screens  5) widgets
// Later, replace the methods inside CitizenService with real API / DB calls.
// =============================================================================
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'login_page.dart' show LoginPage;

// ======================= MOCK DATA (replace with DB later) =======================

// =============================================================================
// MODELS  (one per data store in the DFD)
// =============================================================================

String fmtDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

// REQUEST DB
class CollectionRequest {
  final String id;
  final String type;
  final String note;
  final DateTime date;
  String status; // Pending, Approved, Completed, Rejected

  CollectionRequest({
    required this.id,
    required this.type,
    required this.note,
    required this.date,
    this.status = 'Pending',
  });
}

// COLLECTION DB
class CollectionRecord {
  final DateTime date;
  final String wasteType;
  final String status; // Completed, Missed, Scheduled

  CollectionRecord(this.date, this.wasteType, this.status);
}

// SCHEDULE DB
class ScheduleItem {
  final String day;
  final String wasteType;
  final String time;

  const ScheduleItem(this.day, this.wasteType, this.time);
}

// PAYMENT DB
class Payment {
  final String id;
  final String month;
  final int amount;
  final String method;
  final DateTime date;

  Payment(this.id, this.month, this.amount, this.method, this.date);
}

// RECEIPT DB
class Receipt {
  final String number;
  final Payment payment;

  Receipt(this.number, this.payment);
}

// COMPLAINT DB
class Complaint {
  final String id;
  final String subject;
  final String description;
  final DateTime date;
  String status; // Open, In Progress, Resolved
  String? reply;

  Complaint({
    required this.id,
    required this.subject,
    required this.description,
    required this.date,
    this.status = 'Open',
    this.reply,
  });
}

// =============================================================================
// SERVICE
// Every method is async so you can replace the body with an HTTP call to your
// MySQL backend later, without changing any screen code.
// =============================================================================

class CitizenService extends ChangeNotifier {
  CitizenService._() {
    _seed();
  }
  static final CitizenService instance = CitizenService._();

  // Logged-in household (fill these from your login response)
  String householdName = 'Sample Household';
  String userId = 'HB001';
  String ward = '05';

  static const int monthlyFee = 100;

  final List<CollectionRequest> requests = [];
  final List<CollectionRecord> collections = [];
  final List<ScheduleItem> schedule = [];
  final List<Payment> payments = [];
  final List<Receipt> receipts = [];
  final List<Complaint> complaints = [];
  final List<String> dueMonths = [];

  int get dueAmount => dueMonths.length * monthlyFee;

  void _seed() {
    final now = DateTime.now();
    schedule.addAll(const [
      ScheduleItem('Monday', 'Wet waste (Kitchen)', '07:00 – 09:00 AM'),
      ScheduleItem(
        'Wednesday',
        'Dry waste (Plastic, Paper)',
        '07:00 – 09:00 AM',
      ),
      ScheduleItem('Friday', 'Wet waste (Kitchen)', '07:00 – 09:00 AM'),
      ScheduleItem('Saturday', 'E-waste / Hazardous', '10:00 AM – 12:00 PM'),
    ]);
    collections.addAll([
      CollectionRecord(
        now.add(const Duration(days: 1)),
        'Wet waste',
        'Scheduled',
      ),
      CollectionRecord(
        now.subtract(const Duration(days: 2)),
        'Dry waste',
        'Completed',
      ),
      CollectionRecord(
        now.subtract(const Duration(days: 4)),
        'Wet waste',
        'Completed',
      ),
      CollectionRecord(
        now.subtract(const Duration(days: 7)),
        'Wet waste',
        'Missed',
      ),
      CollectionRecord(
        now.subtract(const Duration(days: 9)),
        'E-waste',
        'Completed',
      ),
    ]);
    requests.add(
      CollectionRequest(
        id: 'RQ1001',
        type: 'Bulk waste',
        note: 'Old furniture',
        date: now.subtract(const Duration(days: 3)),
        status: 'Approved',
      ),
    );
    complaints.add(
      Complaint(
        id: 'CP1001',
        subject: 'Collection missed',
        description: 'Waste was not collected last week.',
        date: now.subtract(const Duration(days: 6)),
        status: 'Resolved',
        reply: 'Sorry for the inconvenience. A special pickup was arranged.',
      ),
    );
    dueMonths.add('${_monthName(now.month)} ${now.year}');
  }

  String _monthName(int m) => const [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ][m - 1];

  Future<void> _delay() => Future.delayed(const Duration(milliseconds: 600));

  // ---- Submit collection request -> REQUEST DB
  Future<void> submitRequest(String type, DateTime date, String note) async {
    await _delay();
    // TODO: POST /requests
    requests.insert(
      0,
      CollectionRequest(
        id: 'RQ${1001 + requests.length}',
        type: type,
        note: note,
        date: date,
      ),
    );
    notifyListeners();
  }

  Future<void> cancelRequest(CollectionRequest r) async {
    await _delay();
    // TODO: DELETE /requests/{id}
    requests.remove(r);
    notifyListeners();
  }

  // ---- Payment -> PAYMENT DB, then RECEIPT DB
  Future<Receipt?> pay(String method) async {
    if (dueMonths.isEmpty) return null;
    await _delay();
    // TODO: POST /payments
    Receipt? last;
    for (final m in List<String>.from(dueMonths)) {
      final p = Payment(
        'PY${1001 + payments.length}',
        m,
        monthlyFee,
        method,
        DateTime.now(),
      );
      payments.insert(0, p);
      last = Receipt('RC${1001 + receipts.length}', p);
      receipts.insert(0, last);
    }
    dueMonths.clear();
    notifyListeners();
    return last;
  }

  // ---- Submit complaint -> COMPLAINT DB
  Future<void> submitComplaint(String subject, String description) async {
    await _delay();
    // TODO: POST /complaints
    complaints.insert(
      0,
      Complaint(
        id: 'CP${1001 + complaints.length}',
        subject: subject,
        description: description,
        date: DateTime.now(),
      ),
    );
    notifyListeners();
  }
}

// ============================ FEATURE SCREENS ============================

final svc = CitizenService.instance;
const Color _ink = Color(0xFF26352B);

// =============================================================================
// SHARED WIDGETS
// =============================================================================

class AppPage extends StatelessWidget {
  final String title;
  final Widget body;
  final Widget? fab;

  const AppPage({super.key, required this.title, required this.body, this.fab});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: green),
        title: Text(
          title,
          style: const TextStyle(color: green, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(child: body),
      floatingActionButton: fab,
    );
  }
}

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});

  Color get color {
    switch (status) {
      case 'Completed':
      case 'Resolved':
        return green;
      case 'Approved':
      case 'Scheduled':
      case 'In Progress':
        return Colors.blue.shade700;
      case 'Missed':
      case 'Rejected':
        return Colors.red.shade700;
      default:
        return Colors.orange.shade800;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class InfoCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  const InfoCard({super.key, required this.child, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyState(this.icon, this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: Colors.grey.shade400),
          const SizedBox(height: 10),
          Text(text, style: TextStyle(color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}

Widget sheetWrapper(BuildContext context, String title, Widget child) {
  return Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      20,
      20,
      MediaQuery.of(context).viewInsets.bottom + 20,
    ),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _ink,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    ),
  );
}

InputDecoration fieldDecoration(String label) => InputDecoration(
  labelText: label,
  filled: true,
  fillColor: Colors.white,
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
);

ButtonStyle get greenButton => ElevatedButton.styleFrom(
  backgroundColor: green,
  foregroundColor: Colors.white,
  minimumSize: const Size.fromHeight(48),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
);

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: green,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
}

// =============================================================================
// 1. SUBMIT / VIEW COLLECTION REQUEST   (REQUEST DB)
// =============================================================================

class CollectionRequestPage extends StatelessWidget {
  const CollectionRequestPage({super.key});

  void openForm(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _RequestForm(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Collection Requests',
      fab: FloatingActionButton.extended(
        backgroundColor: green,
        foregroundColor: Colors.white,
        onPressed: () => openForm(context),
        icon: const Icon(Icons.add),
        label: const Text('New Request'),
      ),
      body: ListenableBuilder(
        listenable: svc,
        builder: (context, _) {
          if (svc.requests.isEmpty) {
            return const EmptyState(
              Icons.assignment_outlined,
              'No requests yet',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 90),
            children: [
              for (final r in svc.requests)
                InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              r.type,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: _ink,
                              ),
                            ),
                          ),
                          StatusChip(r.status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${r.id} • Preferred date: ${fmtDate(r.date)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      if (r.note.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(r.note, style: const TextStyle(fontSize: 13)),
                      ],
                      if (r.status == 'Pending')
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () async {
                              await svc.cancelRequest(r);
                              if (context.mounted)
                                toast(context, 'Request cancelled');
                            },
                            child: const Text(
                              'Cancel request',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _RequestForm extends StatefulWidget {
  const _RequestForm();

  @override
  State<_RequestForm> createState() => _RequestFormState();
}

class _RequestFormState extends State<_RequestForm> {
  final types = ['Extra collection', 'Bulk waste', 'E-waste', 'Garden waste'];
  late String type = types.first;
  DateTime? date;
  final note = TextEditingController();
  bool loading = false;

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
    );
    if (d != null) setState(() => date = d);
  }

  Future<void> submit() async {
    if (date == null) {
      toast(context, 'Please choose a preferred date');
      return;
    }
    setState(() => loading = true);
    await svc.submitRequest(type, date!, note.text.trim());
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    Navigator.pop(context);
    toast(context, 'Request submitted');
  }

  @override
  Widget build(BuildContext context) {
    return sheetWrapper(
      context,
      'New Collection Request',
      Column(
        children: [
          DropdownButtonFormField<String>(
            value: type,
            decoration: fieldDecoration('Waste type'),
            items: [
              for (final t in types) DropdownMenuItem(value: t, child: Text(t)),
            ],
            onChanged: (v) => setState(() => type = v!),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: pickDate,
            child: InputDecorator(
              decoration: fieldDecoration('Preferred date'),
              child: Text(date == null ? 'Select date' : fmtDate(date!)),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: note,
            maxLines: 3,
            decoration: fieldDecoration('Note (optional)'),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            style: greenButton,
            onPressed: loading ? null : submit,
            child: loading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Submit'),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 2. VIEW COLLECTION STATUS   (COLLECTION DB)
// =============================================================================

class CollectionStatusPage extends StatelessWidget {
  const CollectionStatusPage({super.key});

  @override
  Widget build(BuildContext context) {
    final list = [...svc.collections]..sort((a, b) => b.date.compareTo(a.date));
    return AppPage(
      title: 'Collection Status',
      body: list.isEmpty
          ? const EmptyState(
              Icons.local_shipping_outlined,
              'No collections yet',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              children: [
                for (final c in list)
                  InfoCard(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: paleYellow,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.local_shipping_outlined,
                            color: green,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.wasteType,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: _ink,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                fmtDate(c.date),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusChip(c.status),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

// =============================================================================
// 3. VIEW SCHEDULE   (SCHEDULE DB)
// =============================================================================

class SchedulePage extends StatelessWidget {
  const SchedulePage({super.key});

  @override
  Widget build(BuildContext context) {
    final today = const [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ][DateTime.now().weekday - 1];

    return AppPage(
      title: 'Collection Schedule',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          for (final s in svc.schedule)
            InfoCard(
              child: Row(
                children: [
                  Container(
                    width: 54,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: s.day == today ? green : paleYellow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      s.day.substring(0, 3).toUpperCase(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: s.day == today ? Colors.white : green,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.wasteType,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          s.time,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (s.day == today) const StatusChip('Today'),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// =============================================================================
// 4. PAYMENT   (PAYMENT DB)  ->  5. VIEW RECEIPT   (RECEIPT DB)
// =============================================================================

class PaymentPage extends StatefulWidget {
  const PaymentPage({super.key});

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  String method = 'UPI';
  bool loading = false;

  Future<void> pay() async {
    setState(() => loading = true);
    final receipt = await svc.pay(method);
    if (!mounted) return;
    setState(() => loading = false);
    HapticFeedback.mediumImpact();
    if (receipt != null) showReceiptDialog(context, receipt);
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Payments',
      body: ListenableBuilder(
        listenable: svc,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: green,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AMOUNT DUE',
                    style: TextStyle(
                      color: paleYellow,
                      fontSize: 11,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '₹${svc.dueAmount}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    svc.dueMonths.isEmpty
                        ? 'All payments are up to date'
                        : svc.dueMonths.join(', '),
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            if (svc.dueMonths.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text(
                'Payment method',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  for (final m in ['UPI', 'Card', 'Cash'])
                    ChoiceChip(
                      label: Text(m),
                      selected: method == m,
                      selectedColor: paleYellow,
                      labelStyle: TextStyle(
                        color: method == m ? green : Colors.grey.shade700,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => method = m),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                style: greenButton,
                onPressed: loading ? null : pay,
                child: loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text('Pay ₹${svc.dueAmount}'),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Payment history',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: _ink,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ReceiptsPage()),
                  ),
                  child: const Text('View receipts'),
                ),
              ],
            ),
            if (svc.payments.isEmpty)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: Text(
                    'No payments yet',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ),
              ),
            for (final p in svc.payments)
              InfoCard(
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: green),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.month,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '${fmtDate(p.date)} • ${p.method}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '₹${p.amount}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

void showReceiptDialog(BuildContext context, Receipt r) {
  Widget row(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(k, style: TextStyle(color: Colors.grey.shade600)),
        Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );

  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Row(
        children: [
          Icon(Icons.receipt_long, color: green),
          SizedBox(width: 8),
          Text('Receipt', style: TextStyle(color: green)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row('Receipt No', r.number),
          row('Household', '${svc.householdName} (${svc.userId})'),
          row('Month', r.payment.month),
          row('Method', r.payment.method),
          row('Date', fmtDate(r.payment.date)),
          const Divider(),
          row('Amount paid', '₹${r.payment.amount}'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Clipboard.setData(
              ClipboardData(
                text:
                    'Receipt ${r.number} | ${svc.householdName} | ${r.payment.month} | ₹${r.payment.amount} | ${fmtDate(r.payment.date)}',
              ),
            );
            toast(context, 'Receipt copied');
          },
          child: const Text('Copy'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

class ReceiptsPage extends StatelessWidget {
  const ReceiptsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Receipts',
      body: ListenableBuilder(
        listenable: svc,
        builder: (context, _) => svc.receipts.isEmpty
            ? const EmptyState(Icons.receipt_long_outlined, 'No receipts yet')
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  for (final r in svc.receipts)
                    InfoCard(
                      onTap: () => showReceiptDialog(context, r),
                      child: Row(
                        children: [
                          const Icon(Icons.receipt_long_outlined, color: green),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.number,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '${r.payment.month} • ${fmtDate(r.payment.date)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '₹${r.payment.amount}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

// =============================================================================
// 6. SUBMIT COMPLAINT / VIEW REPORT   (COMPLAINT DB)
// =============================================================================

class ComplaintsPage extends StatelessWidget {
  const ComplaintsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Complaints',
      fab: FloatingActionButton.extended(
        backgroundColor: green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New Complaint'),
        onPressed: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: background,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (_) => const _ComplaintForm(),
        ),
      ),
      body: ListenableBuilder(
        listenable: svc,
        builder: (context, _) => svc.complaints.isEmpty
            ? const EmptyState(Icons.report_outlined, 'No complaints submitted')
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 90),
                children: [
                  for (final c in svc.complaints)
                    InfoCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  c.subject,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: _ink,
                                  ),
                                ),
                              ),
                              StatusChip(c.status),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${c.id} • ${fmtDate(c.date)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            c.description,
                            style: const TextStyle(fontSize: 13),
                          ),
                          if (c.reply != null) ...[
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: paleYellow,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Reply: ${c.reply}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _ComplaintForm extends StatefulWidget {
  const _ComplaintForm();

  @override
  State<_ComplaintForm> createState() => _ComplaintFormState();
}

class _ComplaintFormState extends State<_ComplaintForm> {
  final subjects = [
    'Collection missed',
    'Collector behaviour',
    'Wrong schedule',
    'Payment issue',
    'Other',
  ];
  late String subject = subjects.first;
  final desc = TextEditingController();
  bool loading = false;

  @override
  void dispose() {
    desc.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (desc.text.trim().isEmpty) {
      toast(context, 'Please describe the problem');
      return;
    }
    setState(() => loading = true);
    await svc.submitComplaint(subject, desc.text.trim());
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    Navigator.pop(context);
    toast(context, 'Complaint submitted');
  }

  @override
  Widget build(BuildContext context) {
    return sheetWrapper(
      context,
      'Submit Complaint',
      Column(
        children: [
          DropdownButtonFormField<String>(
            value: subject,
            decoration: fieldDecoration('Subject'),
            items: [
              for (final s in subjects)
                DropdownMenuItem(value: s, child: Text(s)),
            ],
            onChanged: (v) => setState(() => subject = v!),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: desc,
            maxLines: 4,
            decoration: fieldDecoration('Description'),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            style: greenButton,
            onPressed: loading ? null : submit,
            child: loading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Submit'),
          ),
        ],
      ),
    );
  }
}

// ============================ HOME PAGE + WIDGETS ============================

const Color green = Color(0xFF267A45);
const Color paleYellow = Color(0xFFFFF8D9);
const Color background = Color(0xFFFAFBF7);

class CitizenHomePage extends StatefulWidget {
  const CitizenHomePage({super.key});

  @override
  State<CitizenHomePage> createState() => _CitizenHomePageState();
}

class _CitizenHomePageState extends State<CitizenHomePage> {
  final service = CitizenService.instance;

  void open(Widget page) {
    Navigator.push(context, CupertinoPageRoute(builder: (_) => page));
  }

  // Bottom nav: Home stays, the others open their DFD screens
  void changeTab(int index) {
    HapticFeedback.selectionClick();
    switch (index) {
      case 1:
        open(const SchedulePage());
        break;
      case 2:
        open(const ReceiptsPage());
        break;
      case 3:
        showProfileSheet();
        break;
    }
  }

  List<Widget> stagger(List<Widget> children) {
    return [
      for (int i = 0; i < children.length; i++)
        _FadeSlideIn(
          delay: Duration(milliseconds: i * 45 > 500 ? 500 : i * 45),
          child: children[i],
        ),
    ];
  }

  // Notifications built from real data
  void showNotifications() {
    final items = <String>[];
    if (service.dueAmount > 0) {
      items.add('Payment of ₹${service.dueAmount} is due.');
    }
    final next = service.collections.where((c) => c.status == 'Scheduled');
    if (next.isNotEmpty) {
      items.add(
        'Next collection: ${next.first.wasteType} on ${fmtDate(next.first.date)}.',
      );
    }
    for (final r in service.requests.where((r) => r.status == 'Approved')) {
      items.add('Request ${r.id} has been approved.');
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => sheetWrapper(
        context,
        'Notifications',
        items.isEmpty
            ? const Text('You are all caught up.')
            : Column(
                children: [
                  for (final t in items)
                    ListTile(
                      leading: const Icon(
                        Icons.notifications_active,
                        color: green,
                      ),
                      title: Text(t, style: const TextStyle(fontSize: 14)),
                    ),
                ],
              ),
      ),
    );
  }

  Future<void> showProfileSheet() async {
    HapticFeedback.selectionClick();

    final logout = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text('${service.householdName} (${service.userId})'),
        message: const Text('HARITHA BIN • Digital Waste Management'),
        actions: [
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
      ),
    );

    if (logout != true || !mounted) return;

    HapticFeedback.mediumImpact();
    Navigator.pushAndRemoveUntil(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const LoginPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              ),
              child: child,
            ),
      ),
      (route) => false,
    );
  }

  Widget serviceCard(
    IconData icon,
    String title,
    String subtitle,
    Widget page,
  ) {
    return _Pressable(
      onTap: () => open(page),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: green, size: 30),
            const Spacer(),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFF26352B),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Same order as the DFD (Level 1.2)
    final services = [
      serviceCard(
        Icons.add_circle_outline,
        'Collection Request',
        'Submit / view requests',
        const CollectionRequestPage(),
      ),
      serviceCard(
        Icons.local_shipping_outlined,
        'Collection Status',
        'Track your collections',
        const CollectionStatusPage(),
      ),
      serviceCard(
        Icons.calendar_month_outlined,
        'Schedule',
        'View collection days',
        const SchedulePage(),
      ),
      serviceCard(
        Icons.payments_outlined,
        'Payment',
        'Pay waste fee',
        const PaymentPage(),
      ),
      serviceCard(
        Icons.receipt_long_outlined,
        'Receipts',
        'View payment receipts',
        const ReceiptsPage(),
      ),
      serviceCard(
        Icons.report_outlined,
        'Complaints',
        'Submit and view reports',
        const ComplaintsPage(),
      ),
    ];

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.all(20),
          child: ListenableBuilder(
            listenable: service,
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: stagger([
                // Header
                Row(
                  children: [
                    const Icon(Icons.eco, color: green, size: 32),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'HARITHA BIN',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: green,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        showNotifications();
                      },
                      icon: const Icon(Icons.notifications_none, color: green),
                    ),
                    IconButton(
                      onPressed: showProfileSheet,
                      icon: const Icon(
                        Icons.account_circle_outlined,
                        color: green,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 25),

                // Household details
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: green,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: green.withOpacity(0.3),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'HOUSEHOLD DETAILS',
                        style: TextStyle(
                          color: paleYellow,
                          fontSize: 11,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Household Name',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        service.householdName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 15),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'User ID: ${service.userId}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            'Ward: ${service.ward}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                const Text(
                  'Collection Status',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF26352B),
                  ),
                ),

                const SizedBox(height: 12),

                _Pressable(
                  onTap: () => open(const CollectionStatusPage()),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: paleYellow,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const _DrivingIcon(
                          child: Icon(
                            Icons.local_shipping_outlined,
                            color: green,
                            size: 32,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Collection Information',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: green,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _nextCollectionText(),
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: green,
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                const Text(
                  'Services',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF26352B),
                  ),
                ),

                const SizedBox(height: 14),

                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.25,
                  children: [
                    for (int i = 0; i < services.length; i++)
                      _FadeSlideIn(
                        delay: Duration(milliseconds: 350 + i * 70),
                        child: services[i],
                      ),
                  ],
                ),

                const SizedBox(height: 25),

                const Center(
                  child: Text(
                    'HARITHA BIN • Digital Waste Management',
                    style: TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ),

                const SizedBox(height: 15),
              ]),
            ),
          ),
        ),
      ),
      bottomNavigationBar: buildNavBar(),
    );
  }

  String _nextCollectionText() {
    final next = service.collections.where((c) => c.status == 'Scheduled');
    if (next.isEmpty) return 'Check your collection updates here.';
    return 'Next: ${next.first.wasteType} on ${fmtDate(next.first.date)}';
  }

  Widget buildNavBar() {
    const items = [
      _NavData(Icons.home_outlined, Icons.home, 'Home'),
      _NavData(Icons.calendar_month_outlined, Icons.calendar_month, 'Schedule'),
      _NavData(Icons.receipt_long_outlined, Icons.receipt_long, 'Receipts'),
      _NavData(Icons.person_outline, Icons.person, 'Profile'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (int i = 0; i < items.length; i++)
                _NavItem(
                  data: items[i],
                  selected: i == 0, // Home is always the active tab here
                  onTap: () => changeTab(i),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// REUSABLE ANIMATION WIDGETS
// =============================================================================

class _FadeSlideIn extends StatefulWidget {
  final Widget child;
  final Duration delay;

  const _FadeSlideIn({required this.child, this.delay = Duration.zero});

  @override
  State<_FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<_FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    Future.delayed(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(_animation),
        child: widget.child,
      ),
    );
  }
}

class _Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  const _Pressable({required this.child, this.onTap});

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap?.call();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: AnimatedOpacity(
          opacity: _pressed ? 0.85 : 1.0,
          duration: const Duration(milliseconds: 120),
          child: widget.child,
        ),
      ),
    );
  }
}

class _DrivingIcon extends StatefulWidget {
  final Widget child;

  const _DrivingIcon({required this.child});

  @override
  State<_DrivingIcon> createState() => _DrivingIconState();
}

class _DrivingIconState extends State<_DrivingIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _offset;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _offset = Tween<double>(
      begin: -3,
      end: 3,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _offset,
      builder: (context, child) =>
          Transform.translate(offset: Offset(_offset.value, 0), child: child),
      child: widget.child,
    );
  }
}

class _NavData {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavData(this.icon, this.activeIcon, this.label);
}

class _NavItem extends StatelessWidget {
  final _NavData data;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.data,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: selected ? 14 : 10,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: selected ? paleYellow : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: Icon(
                selected ? data.activeIcon : data.icon,
                key: ValueKey(selected),
                color: selected ? green : Colors.grey,
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              child: selected
                  ? Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Text(
                        data.label,
                        style: const TextStyle(
                          color: green,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
