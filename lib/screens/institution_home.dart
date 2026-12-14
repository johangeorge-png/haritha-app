// =============================================================================
// institution_home.dart — SINGLE FILE (UI only, no database yet)
// Follows DFD Level 1.4 (Commercial User):
//   Register / Login (existing pages) -> Submit Request, View Schedule & Status,
//   View Receipt, Submit/View Complaint & Feedback, Payment
// Later, replace the methods inside _Store with real API / DB calls.
// =============================================================================
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'login_page.dart' show LoginPage;

const Color _green = Color(0xFF267A45);
const Color _pale = Color(0xFFFFF8D9);
const Color _lightGreen = Color(0xFFEAF4E5);
const Color _ink = Color(0xFF26352B);
const ScrollPhysics _ios = BouncingScrollPhysics(
  parent: AlwaysScrollableScrollPhysics(),
);

String _d(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

// =============================================================================
// MOCK DATA (one list per data store in the DFD)
// =============================================================================

class _Req {
  // REQUEST DB
  final String id, type, note;
  final DateTime date;
  String status; // Pending, Approved, Completed
  _Req(this.id, this.type, this.note, this.date, this.status);
}

class _Sched {
  // SCHEDULE DB
  final String day, waste, time;
  const _Sched(this.day, this.waste, this.time);
}

class _Pay {
  // PAYMENT DB
  final String id, month, method;
  final int amount;
  final DateTime date;
  _Pay(this.id, this.month, this.amount, this.method, this.date);
}

class _Receipt {
  // RECEIPT DB
  final String no;
  final _Pay pay;
  _Receipt(this.no, this.pay);
}

class _Feedback {
  // COMPLAINT DB
  final String id, kind, subject, desc;
  final DateTime date;
  String status; // Open, Resolved
  String? reply;
  _Feedback(
    this.id,
    this.kind,
    this.subject,
    this.desc,
    this.date, {
    this.status = 'Open',
    this.reply,
  });
}

class _Store extends ChangeNotifier {
  _Store._() {
    _seed();
  }
  static final _Store i = _Store._();

  // Fill these from your login response later
  String name = 'Commercial Establishment';
  String id = 'HKB-0001';

  static const int monthlyFee = 500;
  int due = monthlyFee;
  String dueMonth = 'November 2026';

  final requests = <_Req>[];
  final schedule = <_Sched>[];
  final payments = <_Pay>[];
  final receipts = <_Receipt>[];
  final feedbacks = <_Feedback>[];

  void _seed() {
    schedule.addAll(const [
      _Sched('Monday', 'Wet waste', '06:00 – 08:00 AM'),
      _Sched('Wednesday', 'Dry waste (Plastic, Paper)', '06:00 – 08:00 AM'),
      _Sched('Friday', 'Wet waste', '06:00 – 08:00 AM'),
      _Sched('Saturday', 'Commercial / Bulk waste', '09:00 – 11:00 AM'),
    ]);
    requests.addAll([
      _Req(
        'RQ1001',
        'Waste Collection',
        'Regular extra pickup',
        DateTime(2026, 11, 5),
        'Completed',
      ),
      _Req(
        'RQ1002',
        'Waste Collection',
        'Event waste',
        DateTime(2026, 11, 3),
        'Pending',
      ),
    ]);
    final p = _Pay(
      'PY1001',
      'October 2026',
      monthlyFee,
      'UPI',
      DateTime(2026, 11, 1),
    );
    payments.add(p);
    receipts.add(_Receipt('RC1001', p));
    feedbacks.add(
      _Feedback(
        'FB1001',
        'Complaint',
        'Collection delayed',
        'Pickup came late on Friday.',
        DateTime(2026, 11, 2),
        status: 'Resolved',
        reply: 'Noted. Route timing has been corrected.',
      ),
    );
  }

  Future<void> _delay() => Future.delayed(const Duration(milliseconds: 500));

  // ---- Submit request -> REQUEST DB
  Future<void> submitRequest(String type, DateTime date, String note) async {
    await _delay();
    // TODO: POST /requests
    requests.insert(
      0,
      _Req('RQ${1001 + requests.length}', type, note, date, 'Pending'),
    );
    notifyListeners();
  }

  // ---- Payment -> PAYMENT DB (then RECEIPT DB)
  Future<_Receipt?> pay(String method) async {
    if (due <= 0) return null;
    await _delay();
    // TODO: POST /payments
    final p = _Pay(
      'PY${1001 + payments.length}',
      dueMonth,
      due,
      method,
      DateTime.now(),
    );
    payments.insert(0, p);
    final r = _Receipt('RC${1001 + receipts.length}', p);
    receipts.insert(0, r);
    due = 0;
    notifyListeners();
    return r;
  }

  // ---- Submit complaint / feedback -> COMPLAINT DB
  Future<void> submitFeedback(String kind, String subject, String desc) async {
    await _delay();
    // TODO: POST /complaints
    feedbacks.insert(
      0,
      _Feedback(
        'FB${1001 + feedbacks.length}',
        kind,
        subject,
        desc,
        DateTime.now(),
      ),
    );
    notifyListeners();
  }

  int get total => requests.length;
  int get completed => requests.where((r) => r.status == 'Completed').length;
  int get pending => total - completed;
}

final _store = _Store.i;

// =============================================================================
// SHARED HELPERS
// =============================================================================

List<Widget> _stagger(List<Widget> children) => [
  for (int i = 0; i < children.length; i++)
    _FadeSlideIn(
      delay: Duration(milliseconds: i * 45 > 450 ? 450 : i * 45),
      child: children[i],
    ),
];

Color _statusColor(String s) {
  switch (s) {
    case 'Completed':
    case 'Resolved':
    case 'Paid':
    case 'Today':
      return Colors.green;
    case 'Approved':
      return Colors.blue.shade700;
    default:
      return Colors.orange;
  }
}

Widget _pill(String status) {
  final color = _statusColor(status);
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withOpacity(0.12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      status,
      style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12),
    ),
  );
}

// One reusable tile used by lists
Widget _tile({
  required IconData icon,
  required String title,
  String? subtitle,
  Widget? trailing,
  VoidCallback? onTap,
  bool circleIcon = true,
  EdgeInsets margin = const EdgeInsets.only(bottom: 10),
}) {
  return Padding(
    padding: margin,
    child: _Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            circleIcon
                ? CircleAvatar(
                    backgroundColor: _lightGreen,
                    child: Icon(icon, color: _green),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(icon, color: _green),
                  ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      ),
    ),
  );
}

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _green,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
}

void _openSheet(BuildContext context, Widget child) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  backgroundColor: const Color(0xFFF7F9F5),
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
  ),
  builder: (context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      20,
      20,
      MediaQuery.of(context).viewInsets.bottom + 20,
    ),
    child: SingleChildScrollView(child: child),
  ),
);

Widget _sheetTitle(String t) => Padding(
  padding: const EdgeInsets.only(bottom: 16),
  child: Text(
    t,
    style: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.bold,
      color: _ink,
    ),
  ),
);

InputDecoration _field(String label) => InputDecoration(
  labelText: label,
  filled: true,
  fillColor: Colors.white,
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
);

Widget _submitButton(String label, bool loading, VoidCallback onTap) =>
    ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: loading ? null : onTap,
      child: loading
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(label),
    );

Widget _choiceChips(
  List<String> options,
  String selected,
  ValueChanged<String> onChanged,
) {
  return Wrap(
    spacing: 8,
    children: [
      for (final o in options)
        ChoiceChip(
          label: Text(o),
          selected: selected == o,
          selectedColor: _pale,
          labelStyle: TextStyle(
            color: selected == o ? _green : Colors.grey.shade700,
            fontWeight: FontWeight.w600,
          ),
          onSelected: (_) => onChanged(o),
        ),
    ],
  );
}

Widget _emptyNote(String text) => Padding(
  padding: const EdgeInsets.all(20),
  child: Center(
    child: Text(text, style: TextStyle(color: Colors.grey.shade600)),
  ),
);

Widget _heading(String t, {double size = 18}) => Text(
  t,
  style: TextStyle(fontSize: size, fontWeight: FontWeight.bold, color: _ink),
);

// =============================================================================
// SUBMIT REQUEST  (REQUEST DB)
// =============================================================================

class _RequestForm extends StatefulWidget {
  const _RequestForm();

  @override
  State<_RequestForm> createState() => _RequestFormState();
}

class _RequestFormState extends State<_RequestForm> {
  final types = [
    'Extra collection',
    'Bulk waste',
    'Hazardous / E-waste',
    'Event waste',
  ];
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
    if (date == null) return _toast(context, 'Please choose a preferred date');
    setState(() => loading = true);
    await _store.submitRequest(type, date!, note.text.trim());
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    Navigator.pop(context);
    _toast(context, 'Collection request submitted');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sheetTitle('New Collection Request'),
        DropdownButtonFormField<String>(
          value: type,
          decoration: _field('Waste type'),
          items: [
            for (final t in types) DropdownMenuItem(value: t, child: Text(t)),
          ],
          onChanged: (v) => setState(() => type = v!),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: pickDate,
          child: InputDecorator(
            decoration: _field('Preferred date'),
            child: Text(date == null ? 'Select date' : _d(date!)),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: note,
          maxLines: 3,
          decoration: _field('Note (optional)'),
        ),
        const SizedBox(height: 16),
        _submitButton('Submit', loading, submit),
      ],
    );
  }
}

// =============================================================================
// PAYMENT  (PAYMENT DB)
// =============================================================================

class _PaySheet extends StatefulWidget {
  const _PaySheet();

  @override
  State<_PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends State<_PaySheet> {
  String method = 'UPI';
  bool loading = false;

  Future<void> pay() async {
    final navigator = Navigator.of(context);
    final ctx = navigator.context;
    setState(() => loading = true);
    final receipt = await _store.pay(method);
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    navigator.pop();
    if (receipt != null) _showReceipt(ctx, receipt);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sheetTitle('Pay ₹${_store.due}'),
        _choiceChips(
          ['UPI', 'Card', 'Net Banking', 'Cash'],
          method,
          (m) => setState(() => method = m),
        ),
        const SizedBox(height: 16),
        _submitButton('Confirm payment', loading, pay),
      ],
    );
  }
}

// =============================================================================
// VIEW RECEIPT  (RECEIPT DB)
// =============================================================================

void _showReceipt(BuildContext context, _Receipt r) {
  Widget row(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(k, style: const TextStyle(fontSize: 13)),
        Text(
          v,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
      ],
    ),
  );

  showCupertinoDialog(
    context: context,
    builder: (context) => CupertinoAlertDialog(
      title: const Text('Receipt'),
      content: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          children: [
            row('Receipt No', r.no),
            row('Business', _store.id),
            row('Month', r.pay.month),
            row('Method', r.pay.method),
            row('Date', _d(r.pay.date)),
            row('Amount', '₹${r.pay.amount}'),
          ],
        ),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () {
            Clipboard.setData(
              ClipboardData(
                text:
                    'Receipt ${r.no} | ${_store.id} | ${r.pay.month} | ₹${r.pay.amount} | ${_d(r.pay.date)}',
              ),
            );
            Navigator.pop(context);
          },
          child: const Text('Copy'),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

class _ReceiptsPage extends StatelessWidget {
  const _ReceiptsPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F5),
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Receipts'),
      ),
      body: ListenableBuilder(
        listenable: _store,
        builder: (context, _) => _store.receipts.isEmpty
            ? _emptyNote('No receipts yet')
            : ListView(
                physics: _ios,
                padding: const EdgeInsets.all(16),
                children: [
                  for (final r in _store.receipts)
                    _tile(
                      icon: Icons.receipt_long_outlined,
                      title: r.no,
                      subtitle: '${r.pay.month} • ${_d(r.pay.date)}',
                      trailing: Text(
                        '₹${r.pay.amount}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onTap: () => _showReceipt(context, r),
                    ),
                ],
              ),
      ),
    );
  }
}

// =============================================================================
// SUBMIT / VIEW COMPLAINT & FEEDBACK  (COMPLAINT DB)
// =============================================================================

class _ComplaintsPage extends StatelessWidget {
  const _ComplaintsPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F5),
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Complaints & Feedback'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New'),
        onPressed: () => _openSheet(context, const _FeedbackForm()),
      ),
      body: ListenableBuilder(
        listenable: _store,
        builder: (context, _) => _store.feedbacks.isEmpty
            ? _emptyNote('Nothing submitted yet')
            : ListView(
                physics: _ios,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                children: [
                  for (final f in _store.feedbacks)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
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
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  f.subject,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              _pill(f.status),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${f.kind} • ${f.id} • ${_d(f.date)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(f.desc, style: const TextStyle(fontSize: 13)),
                          if (f.reply != null) ...[
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: _pale,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Reply: ${f.reply}',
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

class _FeedbackForm extends StatefulWidget {
  const _FeedbackForm();

  @override
  State<_FeedbackForm> createState() => _FeedbackFormState();
}

class _FeedbackFormState extends State<_FeedbackForm> {
  String kind = 'Complaint';
  final complaintSubjects = [
    'Collection missed',
    'Collection delayed',
    'Collector behaviour',
    'Billing issue',
    'Other',
  ];
  final feedbackSubjects = [
    'Service quality',
    'Suggestion',
    'Appreciation',
    'Other',
  ];
  late String subject = complaintSubjects.first;
  final desc = TextEditingController();
  bool loading = false;

  List<String> get subjects =>
      kind == 'Complaint' ? complaintSubjects : feedbackSubjects;

  @override
  void dispose() {
    desc.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (desc.text.trim().isEmpty) return _toast(context, 'Please add details');
    setState(() => loading = true);
    await _store.submitFeedback(kind, subject, desc.text.trim());
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    Navigator.pop(context);
    _toast(context, '$kind submitted');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sheetTitle('Complaint / Feedback'),
        _choiceChips(['Complaint', 'Feedback'], kind, (k) {
          setState(() {
            kind = k;
            subject = subjects.first;
          });
        }),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: subject,
          decoration: _field('Subject'),
          items: [
            for (final s in subjects)
              DropdownMenuItem(value: s, child: Text(s)),
          ],
          onChanged: (v) => setState(() => subject = v!),
        ),
        const SizedBox(height: 12),
        TextField(controller: desc, maxLines: 4, decoration: _field('Details')),
        const SizedBox(height: 16),
        _submitButton('Submit', loading, submit),
      ],
    );
  }
}

// =============================================================================
// HOME PAGE  (your layout: Dashboard / Collection / Payments / Profile tabs)
// =============================================================================

class InstitutionHomePage extends StatefulWidget {
  const InstitutionHomePage({super.key});

  @override
  State<InstitutionHomePage> createState() => _InstitutionHomePageState();
}

class _InstitutionHomePageState extends State<InstitutionHomePage> {
  int selectedIndex = 0;

  final List<String> titles = [
    'Dashboard',
    'Collection',
    'Payments',
    'Profile',
  ];

  void changeTab(int index) {
    if (index == selectedIndex) return;
    HapticFeedback.selectionClick();
    setState(() => selectedIndex = index);
  }

  void push(Widget page) =>
      Navigator.push(context, CupertinoPageRoute(builder: (_) => page));

  void showRequestForm() => _openSheet(context, const _RequestForm());
  void showPaySheet() {
    if (_store.due <= 0) return _toast(context, 'No outstanding payment');
    _openSheet(context, const _PaySheet());
  }

  // Notifications built from the data
  void showNotifications() {
    HapticFeedback.lightImpact();
    final items = <String>[];
    if (_store.due > 0) items.add('Payment of ₹${_store.due} is due.');
    if (_store.pending > 0) {
      items.add('${_store.pending} collection requests are pending.');
    }
    final replied = _store.feedbacks.where((f) => f.reply != null).length;
    if (replied > 0) items.add('$replied of your complaints have a reply.');
    _openSheet(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sheetTitle('Notifications'),
          if (items.isEmpty) const Text('You are all caught up.'),
          for (final t in items)
            ListTile(
              leading: const Icon(Icons.notifications_active, color: _green),
              title: Text(t, style: const TextStyle(fontSize: 14)),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final pages = [
      dashboard(),
      collectionPage(),
      paymentsPage(),
      profilePage(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F5),
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'HARITHA BIN',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
            // Subtitle fades/slides when the tab changes
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.4),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: Text(
                titles[selectedIndex],
                key: ValueKey(selectedIndex),
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: showNotifications,
          ),
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => changeTab(3),
          ),
        ],
      ),

      // Smooth cross-fade + slide between tabs
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (currentChild, previousChildren) => Stack(
          fit: StackFit.expand,
          children: [
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        ),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.03, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: KeyedSubtree(
          key: ValueKey(selectedIndex),
          child: ListenableBuilder(
            listenable: _store,
            builder: (context, _) => pages[selectedIndex],
          ),
        ),
      ),

      bottomNavigationBar: buildNavBar(),
    );
  }

  Widget buildNavBar() {
    const items = [
      _NavData(Icons.dashboard_outlined, Icons.dashboard, 'Home'),
      _NavData(Icons.recycling_outlined, Icons.recycling, 'Collection'),
      _NavData(Icons.payment_outlined, Icons.payment, 'Payments'),
      _NavData(Icons.business_outlined, Icons.business, 'Profile'),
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
                  selected: selectedIndex == i,
                  onTap: () => changeTab(i),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // DASHBOARD
  // ---------------------------------------------------------------------------

  Widget dashboard() {
    final recent = _store.requests.take(2).toList();

    return SingleChildScrollView(
      physics: _ios,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _stagger([
          const Text(
            'Welcome Back!',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: _ink,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Manage your commercial waste collection.',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 20),

          // ESTABLISHMENT CARD
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _pale,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.storefront, color: _green, size: 35),
                const SizedBox(height: 10),
                Text(
                  _store.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Business ID: ${_store.id}',
                  style: const TextStyle(color: _ink),
                ),
                const SizedBox(height: 5),
                const Row(
                  children: [
                    Icon(Icons.verified, color: _green, size: 16),
                    SizedBox(width: 5),
                    Text(
                      'Registered Establishment',
                      style: TextStyle(
                        color: _green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          _heading('Collection Overview'),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: overviewCard(
                  'Total Requests',
                  _store.total,
                  Icons.recycling,
                  onTap: () => changeTab(1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: overviewCard(
                  'Completed',
                  _store.completed,
                  Icons.check_circle_outline,
                  minDigits: 2,
                  onTap: () => changeTab(1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: overviewCard(
                  'Pending',
                  _store.pending,
                  Icons.pending_actions,
                  minDigits: 2,
                  onTap: () => changeTab(1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: overviewCard(
                  'Payments Due',
                  _store.due,
                  Icons.currency_rupee,
                  prefix: '₹',
                  onTap: () => changeTab(2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Same order as the DFD (Level 1.4)
          _heading('Quick Services'),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: serviceCard(
                  Icons.add_circle_outline,
                  'Submit Request',
                  showRequestForm,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: serviceCard(
                  Icons.calendar_month_outlined,
                  'Schedule & Status',
                  () => changeTab(1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: serviceCard(
                  Icons.receipt_long_outlined,
                  'View Receipt',
                  () => push(const _ReceiptsPage()),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: serviceCard(
                  Icons.report_problem_outlined,
                  'Complaint / Feedback',
                  () => push(const _ComplaintsPage()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: serviceCard(
                  Icons.payments_outlined,
                  'Payment',
                  () => changeTab(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: serviceCard(
                  Icons.pause_circle_outline,
                  'Temporary Closure',
                  showClosureDialog,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          _heading('Recent Collection Activity'),
          const SizedBox(height: 12),

          if (recent.isEmpty) _emptyNote('No activity yet'),
          for (final r in recent) requestTile(r),

          const SizedBox(height: 20),
        ]),
      ),
    );
  }

  // OVERVIEW CARD (number counts up from 0)
  Widget overviewCard(
    String title,
    int value,
    IconData icon, {
    String prefix = '',
    int minDigits = 1,
    VoidCallback? onTap,
  }) {
    return _Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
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
            Icon(icon, color: _green, size: 25),
            const SizedBox(height: 12),
            _CountUpText(
              value: value,
              prefix: prefix,
              minDigits: minDigits,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: _ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  // QUICK SERVICE CARD
  Widget serviceCard(IconData icon, String title, VoidCallback onTap) {
    return _Pressable(
      onTap: onTap,
      child: Container(
        height: 115,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _lightGreen,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: _green, size: 28),
            const Spacer(),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: _ink,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget requestTile(_Req r) => _tile(
    icon: Icons.recycling,
    title: r.type,
    subtitle: '${r.id} • ${_d(r.date)}',
    trailing: _pill(r.status),
  );

  // ---------------------------------------------------------------------------
  // COLLECTION PAGE  (Submit Request + View Schedule & Status)
  // ---------------------------------------------------------------------------

  Widget collectionPage() {
    final today = const [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ][DateTime.now().weekday - 1];

    return ListView(
      physics: _ios,
      padding: const EdgeInsets.all(16),
      children: _stagger([
        Row(
          children: [
            const Expanded(
              child: Text(
                'Waste Collection',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
            _PrimaryButton(
              icon: Icons.add,
              label: 'New Request',
              onTap: showRequestForm,
            ),
          ],
        ),
        const SizedBox(height: 20),
        _heading('Collection Schedule'),
        const SizedBox(height: 10),
        for (final s in _store.schedule)
          _tile(
            icon: Icons.calendar_month_outlined,
            title: s.day,
            subtitle: '${s.waste} • ${s.time}',
            trailing: s.day == today ? _pill('Today') : null,
          ),
        const SizedBox(height: 14),
        _heading('Request Status'),
        const SizedBox(height: 10),
        if (_store.requests.isEmpty) _emptyNote('No requests yet'),
        for (final r in _store.requests) requestTile(r),
        const SizedBox(height: 20),
      ]),
    );
  }

  // ---------------------------------------------------------------------------
  // PAYMENTS PAGE  (Payment + payment history)
  // ---------------------------------------------------------------------------

  Widget paymentsPage() {
    return ListView(
      physics: _ios,
      padding: const EdgeInsets.all(16),
      children: _stagger([
        const Text(
          'Payments & Receipts',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: _pale,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Outstanding Balance'),
              const SizedBox(height: 10),
              _CountUpText(
                value: _store.due,
                prefix: '₹',
                duration: const Duration(milliseconds: 1400),
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: _green,
                ),
              ),
              Text(
                _store.due > 0
                    ? 'Payment pending for ${_store.dueMonth}'
                    : 'All payments are up to date',
              ),
            ],
          ),
        ),
        if (_store.due > 0) ...[
          const SizedBox(height: 16),
          Center(
            child: _PrimaryButton(
              icon: Icons.payment,
              label: 'Pay Now',
              onTap: showPaySheet,
            ),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            const Expanded(child: _HeadingText('Payment History')),
            TextButton(
              onPressed: () => push(const _ReceiptsPage()),
              child: const Text('View receipts'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_store.payments.isEmpty) _emptyNote('No payments yet'),
        for (final p in _store.payments)
          _tile(
            icon: Icons.check_circle_outline,
            title: p.month,
            subtitle: '${_d(p.date)} • ${p.method} • ₹${p.amount}',
            trailing: _pill('Paid'),
          ),
      ]),
    );
  }

  // ---------------------------------------------------------------------------
  // PROFILE PAGE
  // ---------------------------------------------------------------------------

  Widget profilePage() {
    return ListView(
      physics: _ios,
      padding: const EdgeInsets.all(16),
      children: _stagger([
        // Avatar pops in with a bounce
        Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.5, end: 1.0),
            duration: const Duration(milliseconds: 900),
            curve: Curves.elasticOut,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: const CircleAvatar(
              radius: 40,
              backgroundColor: _lightGreen,
              child: Icon(Icons.business, size: 45, color: _green),
            ),
          ),
        ),
        const SizedBox(height: 15),
        Center(
          child: Text(
            _store.name,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 25),
        profileOption(Icons.business, 'Business Information'),
        profileOption(Icons.location_on_outlined, 'Address Details'),
        profileOption(Icons.phone_outlined, 'Contact Information'),
        profileOption(
          Icons.receipt_long_outlined,
          'Receipts',
          onTap: () => push(const _ReceiptsPage()),
        ),
        profileOption(
          Icons.report_problem_outlined,
          'Complaints & Feedback',
          onTap: () => push(const _ComplaintsPage()),
        ),
        profileOption(Icons.lock_outline, 'Change Password'),
        profileOption(Icons.help_outline, 'Help & Support'),
        profileOption(Icons.logout, 'Logout', onTap: confirmLogout),
      ]),
    );
  }

  Widget profileOption(IconData icon, String title, {VoidCallback? onTap}) {
    return _tile(
      icon: icon,
      title: title,
      circleIcon: false,
      onTap: onTap ?? () {},
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: Colors.grey.shade400,
        size: 24,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // iOS-STYLE DIALOGS
  // ---------------------------------------------------------------------------

  // TEMPORARY CLOSURE (notice to the Local Body)
  Future<void> showClosureDialog() async {
    final controller = TextEditingController();

    final submitted = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Temporary Closure'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: controller,
            maxLines: 3,
            placeholder: 'Closure dates and reason...',
            padding: const EdgeInsets.all(10),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Notify'),
          ),
        ],
      ),
    );

    // Dispose after the dialog's closing animation has finished
    Future.delayed(const Duration(milliseconds: 500), controller.dispose);

    if (submitted == true && mounted) {
      HapticFeedback.mediumImpact();
      _toast(context, 'Closure notice sent to the Local Body');
    }
  }

  // LOGOUT: confirmation, then fade back to the login page
  Future<void> confirmLogout() async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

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
}

class _HeadingText extends StatelessWidget {
  final String text;
  const _HeadingText(this.text);

  @override
  Widget build(BuildContext context) => _heading(text);
}

// =============================================================================
// REUSABLE ANIMATION WIDGETS
// =============================================================================

// Fade + slide up, starting after a delay (used for staggered lists)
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

// Shrinks slightly while pressed (like iOS) and gives a light haptic tap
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

// Number that counts up from 0 (supports a prefix like ₹ and zero padding)
class _CountUpText extends StatelessWidget {
  final int value;
  final String prefix;
  final int minDigits;
  final TextStyle style;
  final Duration duration;

  const _CountUpText({
    required this.value,
    required this.style,
    this.prefix = '',
    this.minDigits = 1,
    this.duration = const Duration(milliseconds: 1200),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: 0, end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) =>
          Text('$prefix${v.toString().padLeft(minDigits, '0')}', style: style),
    );
  }
}

// Filled green button with the same press animation
class _PrimaryButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PrimaryButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: _green,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: _green.withOpacity(0.3),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Bottom navigation item: green pill with label slides open when selected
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
          color: selected ? _lightGreen : Colors.transparent,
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
                color: selected ? _green : Colors.grey,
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
                          color: _green,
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
