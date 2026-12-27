// =============================================================================
// collector_home.dart — SINGLE FILE (your layout + DFD features) (UI only, no database yet)
// Follows DFD Level 1.3:
//   Login (existing LoginPage) -> View Household/Route, View Assigned Request,
//   Update Status, Record/View Waste Details, Report/View Issue, Payment
// Later, replace the methods inside _Store with real API / DB calls.
// =============================================================================
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'login_page.dart' show LoginPage;
import '../services/issue_service.dart';
import '../services/collector_service.dart';

const Color _green = Color(0xFF267A45);
const Color _pale = Color(0xFFFFF8D9);
const Color _bg = Color(0xFFFAFBF7);
const Color _ink = Color(0xFF26352B);

String _d(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

// =============================================================================
// MOCK DATA (one list per data store in the DFD)
// =============================================================================

class _Household {
  // ROUTE DB
  final String id, name, address, phone, time;
  String status; // Pending, Completed, Missed, Absent
  int due; // fee to collect
  _Household(
    this.id,
    this.name,
    this.address,
    this.phone,
    this.time,
    this.status,
    this.due,
  );

  // id is 'HB' followed by the household's login_id
  int get loginId => int.parse(id.substring(2));
}

class _Req {
  // REQUEST DB
  final String id, householdId, type, note;
  String status; // Assigned, Completed
  _Req(this.id, this.householdId, this.type, this.note, this.status);
}

class _Waste {
  // WASTE DB
  final String household;
  final double wet, dry, ewaste;
  final DateTime date;
  _Waste(this.household, this.wet, this.dry, this.ewaste, this.date);
  double get total => wet + dry + ewaste;
}

class _Issue {
  // ISSUE REPORT
  final String id, subject, household, desc;
  final DateTime date;
  String status;
  _Issue(
    this.id,
    this.subject,
    this.household,
    this.desc,
    this.date, [
    this.status = 'Open',
  ]);
}

class _Pay {
  // PAYMENT DB
  final String household, method;
  final int amount;
  final DateTime date;
  _Pay(this.household, this.amount, this.method, this.date);
}

class _Store extends ChangeNotifier {
  _Store._();
  static final _Store i = _Store._();

  // Loaded from the server
  int? loginId;
  String name = '';
  String id = '';
  String route = '';

  final households = <_Household>[];
  final requests = <_Req>[];
  final waste = <_Waste>[];
  final issues = <_Issue>[];
  final payments = <_Pay>[];

  Future<void> loadHouseholds() async {
    final data = await CollectorService().myHouseholds();
    final newId = data['collector_id'] as int;
    // Do not show another collector's records after a new login
    if (newId != loginId) {
      households.clear();
      waste.clear();
      issues.clear();
      payments.clear();
      loginId = newId;
    }
    name = (data['name'] ?? 'Collector').toString();
    id = 'HKS$newId';
    route = data['ward'] == null ? 'No ward assigned' : 'Ward ${data['ward']}';

    households
      ..clear()
      ..addAll(
        (data['households'] as List).map((r) {
          final key = 'HB${r['login_id']}';
          final house = (r['house_number'] ?? '').toString();
          return _Household(
            key,
            (r['full_name'] ?? 'Household').toString(),
            [
              if (house.isNotEmpty) 'House $house',
              (r['address'] ?? '').toString(),
            ].join(', '),
            (r['phone'] ?? '').toString(),
            '',
            (r['status'] ?? 'Pending').toString(),
            0, // fees come with the payment step
          );
        }),
      );
    notifyListeners();
  }

  Future<void> _delay() => Future.delayed(const Duration(milliseconds: 400));

  // ---- Update status -> COLLECTION DB (saved on the server)
  // Returns null on success, or an error message
  Future<String?> updateStatus(_Household h, String status) async {
    try {
      final error = await CollectorService().saveStatus(h.loginId, status);
      if (error != null) return error;
    } catch (_) {
      return 'Cannot reach server';
    }
    h.status = status;
    notifyListeners();
    return null;
  }

  // ---- Record waste -> WASTE DB (saved on the server)
  Future<void> loadWaste() async {
    final rows = await CollectorService().myWaste();
    double kg(Object? v) => double.parse(v.toString());
    waste
      ..clear()
      ..addAll(
        rows.map(
          (r) => _Waste(
            (r['full_name'] ?? 'Household').toString(),
            kg(r['wet_kg']),
            kg(r['dry_kg']),
            kg(r['ewaste_kg']),
            DateTime.parse(r['created_at'].toString()).toLocal(),
          ),
        ),
      );
    notifyListeners();
  }

  Future<String?> recordWaste(
    _Household h,
    double wet,
    double dry,
    double e,
  ) async {
    try {
      final error = await CollectorService().saveWaste(h.loginId, wet, dry, e);
      if (error != null) return error;
    } catch (_) {
      return 'Cannot reach server';
    }
    // It is saved; a failed refresh must not invite a second entry
    try {
      await loadWaste();
    } catch (_) {}
    return null;
  }

  // ---- Report issue -> ISSUE REPORT (saved on the server)
  Future<void> loadIssues() async {
    final rows = await IssueService().myIssues();
    issues
      ..clear()
      ..addAll(
        rows.map(
          (r) => _Issue(
            'IS${r['id']}',
            r['subject'].toString(),
            r['household'].toString(),
            r['description'].toString(),
            DateTime.parse(r['created_at'].toString()).toLocal(),
            r['status'].toString(),
          ),
        ),
      );
    notifyListeners();
  }

  // Returns null on success, or an error message
  Future<String?> addIssue(
    String subject,
    String household,
    String desc,
  ) async {
    try {
      final error = await IssueService().report(subject, household, desc);
      if (error != null) return error;
    } catch (_) {
      return 'Cannot reach server';
    }
    // The report is saved; a failed refresh must not invite a second submit
    try {
      await loadIssues();
    } catch (_) {}
    return null;
  }

  // ---- Payment -> PAYMENT DB
  Future<void> collectPayment(_Household h, String method) async {
    await _delay();
    // TODO: POST /payments
    payments.insert(0, _Pay(h.name, h.due, method, DateTime.now()));
    h.due = 0;
    notifyListeners();
  }

  // Summary numbers for the home page
  int get total => households.length;
  int get collected => households.where((h) => h.status == 'Completed').length;
  int get pending => households.where((h) => h.status == 'Pending').length;
  int get totalDue => households.fold(0, (s, h) => s + h.due);
  double get totalKg => waste.fold(0.0, (s, w) => s + w.total);
}

final _store = _Store.i;

// =============================================================================
// SHARED WIDGETS
// =============================================================================

class _Page extends StatelessWidget {
  final String title;
  final Widget body;
  final Widget? fab;
  const _Page({required this.title, required this.body, this.fab});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: _green),
        title: Text(
          title,
          style: const TextStyle(color: _green, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(child: body),
      floatingActionButton: fab,
    );
  }
}

class _Chip extends StatelessWidget {
  final String status;
  const _Chip(this.status);

  Color get color {
    switch (status) {
      case 'Completed':
      case 'Completed':
      case 'Resolved':
        return _green;
      case 'Assigned':
      case 'In Progress':
        return Colors.blue.shade700;
      case 'Missed':
        return Colors.red.shade700;
      case 'Absent':
        return Colors.purple.shade700;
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

class _Card extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  const _Card({required this.child, this.onTap});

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

class _Empty extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Empty(this.icon, this.text);

  @override
  Widget build(BuildContext context) => Center(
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

Widget _sheet(BuildContext context, String title, Widget child) => Padding(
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

void _openSheet(BuildContext context, Widget child) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  backgroundColor: _bg,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
  ),
  builder: (_) => child,
);

InputDecoration _field(String label) => InputDecoration(
  labelText: label,
  filled: true,
  fillColor: Colors.white,
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
);

ButtonStyle get _btn => ElevatedButton.styleFrom(
  backgroundColor: _green,
  foregroundColor: Colors.white,
  minimumSize: const Size.fromHeight(48),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
);

Widget _spinner() => const SizedBox(
  height: 20,
  width: 20,
  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
);

void _toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _green,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
}

Widget _title(String t) => Text(
  t,
  style: const TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.bold,
    color: _ink,
  ),
);

// =============================================================================
// 1. VIEW HOUSEHOLD / ROUTE   (ROUTE DB)
// =============================================================================

class _RoutePage extends StatelessWidget {
  const _RoutePage();

  @override
  Widget build(BuildContext context) {
    return _Page(
      title: 'Household / Route',
      body: ListenableBuilder(
        listenable: _store,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          children: [
            Text(
              _store.route,
              style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
            ),
            const SizedBox(height: 12),
            for (int i = 0; i < _store.households.length; i++)
              _householdTile(context, i + 1, _store.households[i]),
          ],
        ),
      ),
    );
  }

  Widget _householdTile(BuildContext context, int n, _Household h) {
    return _Card(
      onTap: () => _showHouseholdDialog(context, h),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: _pale,
            child: Text(
              '$n',
              style: const TextStyle(
                color: _green,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  h.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${h.id} • ${h.address}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          _Chip(h.status),
        ],
      ),
    );
  }
}

void _showHouseholdDialog(BuildContext context, _Household h) {
  Widget row(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(k, style: TextStyle(color: Colors.grey.shade600)),
        Flexible(
          child: Text(
            v,
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );

  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(h.name, style: const TextStyle(color: _green)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row('ID', h.id),
          row('Address', h.address),
          row('Phone', h.phone),
          row('Fee due', '₹${h.due}'),
          row('Status', h.status),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: h.phone));
            _toast(context, 'Phone number copied');
          },
          child: const Text('Copy phone'),
        ),
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            _openSheet(context, _StatusSheet(h));
          },
          child: const Text('Update status'),
        ),
      ],
    ),
  );
}

// =============================================================================
// 2. VIEW ASSIGNED REQUEST   (REQUEST DB)
// =============================================================================

class _RequestsPage extends StatelessWidget {
  const _RequestsPage();

  @override
  Widget build(BuildContext context) {
    return _Page(
      title: 'Assigned Requests',
      body: ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          if (_store.requests.isEmpty) {
            return const _Empty(
              Icons.assignment_outlined,
              'No assigned requests',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            children: [
              for (final r in _store.requests)
                Builder(
                  builder: (context) {
                    final h = _store.households.firstWhere(
                      (h) => h.id == r.householdId,
                    );
                    return _Card(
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
                              _Chip(r.status),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${r.id} • ${h.name}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          Text(
                            h.address,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(r.note, style: const TextStyle(fontSize: 13)),
                          if (r.status == 'Assigned')
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: () =>
                                    _openSheet(context, _StatusSheet(h)),
                                icon: const Icon(Icons.edit_outlined, size: 16),
                                label: const Text('Update status'),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}

// =============================================================================
// 3. UPDATE STATUS   (COLLECTION DB)
// =============================================================================

class _StatusPage extends StatelessWidget {
  const _StatusPage();

  @override
  Widget build(BuildContext context) {
    return _Page(
      title: 'Update Status',
      body: ListenableBuilder(
        listenable: _store,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          children: [
            _Card(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _stat('Completed', '${_store.collected}'),
                  _stat('Pending', '${_store.pending}'),
                  _stat('Total', '${_store.total}'),
                ],
              ),
            ),
            for (final h in _store.households)
              _Card(
                onTap: () => _openSheet(context, _StatusSheet(h)),
                child: Row(
                  children: [
                    const Icon(Icons.home_outlined, color: _green),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        h.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _ink,
                        ),
                      ),
                    ),
                    _Chip(h.status),
                    const SizedBox(width: 6),
                    const Icon(Icons.chevron_right, color: Colors.grey),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value) => Column(
    children: [
      Text(
        value,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: _green,
        ),
      ),
      Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
    ],
  );
}

class _StatusSheet extends StatefulWidget {
  final _Household h;
  const _StatusSheet(this.h);

  @override
  State<_StatusSheet> createState() => _StatusSheetState();
}

class _StatusSheetState extends State<_StatusSheet> {
  late String status = widget.h.status == 'Pending'
      ? 'Completed'
      : widget.h.status;
  bool loading = false;

  Future<void> save() async {
    setState(() => loading = true);
    final error = await _store.updateStatus(widget.h, status);
    if (!mounted) return;
    if (error != null) {
      setState(() => loading = false);
      return _toast(context, error);
    }
    HapticFeedback.mediumImpact();
    Navigator.pop(context);
    _toast(context, '${widget.h.name}: $status');
  }

  @override
  Widget build(BuildContext context) {
    return _sheet(
      context,
      widget.h.name,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final s in ['Completed', 'Missed', 'Absent', 'Pending'])
                ChoiceChip(
                  label: Text(s),
                  selected: status == s,
                  selectedColor: _pale,
                  labelStyle: TextStyle(
                    color: status == s ? _green : Colors.grey.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() => status = s),
                ),
            ],
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            style: _btn,
            onPressed: loading ? null : save,
            child: loading ? _spinner() : const Text('Save'),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 4. RECORD / VIEW WASTE DETAILS   (WASTE DB)
// =============================================================================

class _WastePage extends StatelessWidget {
  const _WastePage();

  @override
  Widget build(BuildContext context) {
    return _Page(
      title: 'Waste Details',
      fab: FloatingActionButton.extended(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        onPressed: () => _openSheet(context, const _WasteForm()),
        icon: const Icon(Icons.add),
        label: const Text('Record Waste'),
      ),
      body: ListenableBuilder(
        listenable: _store,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 90),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _green,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TOTAL COLLECTED',
                    style: TextStyle(
                      color: _pale,
                      fontSize: 11,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_store.totalKg.toStringAsFixed(1)} kg',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_store.waste.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: _Empty(Icons.delete_outline, 'No waste recorded yet'),
              ),
            for (final w in _store.waste)
              _Card(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            w.household,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Wet ${w.wet} • Dry ${w.dry} • E-waste ${w.ewaste} (kg)',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          Text(
                            _d(w.date),
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${w.total.toStringAsFixed(1)} kg',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _green,
                      ),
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

class _WasteForm extends StatefulWidget {
  const _WasteForm();

  @override
  State<_WasteForm> createState() => _WasteFormState();
}

class _WasteFormState extends State<_WasteForm> {
  _Household? h;
  final wet = TextEditingController();
  final dry = TextEditingController();
  final ew = TextEditingController();
  bool loading = false;

  @override
  void dispose() {
    wet.dispose();
    dry.dispose();
    ew.dispose();
    super.dispose();
  }

  double _n(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;

  Future<void> save() async {
    final w = _n(wet), d = _n(dry), e = _n(ew);
    if (h == null) return _toast(context, 'Select a household');
    if (w + d + e <= 0) return _toast(context, 'Enter at least one weight');
    setState(() => loading = true);
    final error = await _store.recordWaste(h!, w, d, e);
    if (!mounted) return;
    if (error != null) {
      setState(() => loading = false);
      return _toast(context, error);
    }
    HapticFeedback.mediumImpact();
    Navigator.pop(context);
    _toast(context, 'Waste recorded');
  }

  Widget _kg(TextEditingController c, String label) => TextField(
    controller: c,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: _field(label),
  );

  @override
  Widget build(BuildContext context) {
    return _sheet(
      context,
      'Record Waste',
      Column(
        children: [
          DropdownButtonFormField<_Household>(
            value: h,
            decoration: _field('Household'),
            items: [
              for (final x in _store.households)
                DropdownMenuItem(value: x, child: Text(x.name)),
            ],
            onChanged: (v) => setState(() => h = v),
          ),
          const SizedBox(height: 12),
          _kg(wet, 'Wet waste (kg)'),
          const SizedBox(height: 12),
          _kg(dry, 'Dry waste (kg)'),
          const SizedBox(height: 12),
          _kg(ew, 'E-waste (kg)'),
          const SizedBox(height: 16),
          ElevatedButton(
            style: _btn,
            onPressed: loading ? null : save,
            child: loading ? _spinner() : const Text('Save'),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 5. REPORT / VIEW ISSUE   (ISSUE REPORT)
// =============================================================================

class _IssuesPage extends StatefulWidget {
  const _IssuesPage();

  @override
  State<_IssuesPage> createState() => _IssuesPageState();
}

class _IssuesPageState extends State<_IssuesPage> {
  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      await _store.loadIssues();
    } catch (_) {
      if (mounted) _toast(context, 'Could not load issues');
    }
  }

  @override
  Widget build(BuildContext context) {
    return _Page(
      title: 'Issues',
      fab: FloatingActionButton.extended(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        onPressed: () => _openSheet(context, const _IssueForm()),
        icon: const Icon(Icons.add),
        label: const Text('Report Issue'),
      ),
      body: ListenableBuilder(
        listenable: _store,
        builder: (context, _) => _store.issues.isEmpty
            ? const _Empty(Icons.report_outlined, 'No issues reported')
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 90),
                children: [
                  for (final i in _store.issues)
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  i.subject,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: _ink,
                                  ),
                                ),
                              ),
                              _Chip(i.status),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${i.id} • ${i.household} • ${_d(i.date)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(i.desc, style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _IssueForm extends StatefulWidget {
  const _IssueForm();

  @override
  State<_IssueForm> createState() => _IssueFormState();
}

class _IssueFormState extends State<_IssueForm> {
  final subjects = [
    'Vehicle problem',
    'Road blocked',
    'Waste not segregated',
    'Household refused collection',
    'Other',
  ];
  late String subject = subjects.first;
  String household = 'General';
  final desc = TextEditingController();
  bool loading = false;

  @override
  void dispose() {
    desc.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (desc.text.trim().isEmpty) {
      return _toast(context, 'Please describe the issue');
    }
    setState(() => loading = true);
    final error = await _store.addIssue(subject, household, desc.text.trim());
    if (!mounted) return;
    if (error != null) {
      setState(() => loading = false);
      return _toast(context, error);
    }
    HapticFeedback.mediumImpact();
    Navigator.pop(context);
    _toast(context, 'Issue reported');
  }

  @override
  Widget build(BuildContext context) {
    return _sheet(
      context,
      'Report Issue',
      Column(
        children: [
          DropdownButtonFormField<String>(
            value: subject,
            decoration: _field('Issue type'),
            items: [
              for (final s in subjects)
                DropdownMenuItem(value: s, child: Text(s)),
            ],
            onChanged: (v) => setState(() => subject = v!),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: household,
            decoration: _field('Household'),
            items: [
              for (final s in <String>{
                'General',
                ..._store.households.map((h) => h.name),
              }.toList())
                DropdownMenuItem(value: s, child: Text(s)),
            ],
            onChanged: (v) => setState(() => household = v!),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: desc,
            maxLines: 3,
            decoration: _field('Description'),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            style: _btn,
            onPressed: loading ? null : save,
            child: loading ? _spinner() : const Text('Submit'),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 6. PAYMENT   (PAYMENT DB)
// =============================================================================

class _PaymentPage extends StatelessWidget {
  const _PaymentPage();

  @override
  Widget build(BuildContext context) {
    return _Page(
      title: 'Payments',
      body: ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final dues = _store.households.where((h) => h.due > 0).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _green,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TO COLLECT',
                      style: TextStyle(
                        color: _pale,
                        fontSize: 11,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '₹${_store.totalDue}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _title('Pending households'),
              const SizedBox(height: 10),
              if (dues.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      'No pending payments',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ),
                ),
              for (final h in dues)
                _Card(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              h.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: _ink,
                              ),
                            ),
                            Text(
                              '${h.id} • ₹${h.due} due',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => _openSheet(context, _CollectSheet(h)),
                        child: const Text('Collect'),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              _title('Collected today'),
              const SizedBox(height: 10),
              if (_store.payments.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      'No payments collected yet',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ),
                ),
              for (final p in _store.payments)
                _Card(
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle, color: _green),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.household,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${_d(p.date)} • ${p.method}',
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
          );
        },
      ),
    );
  }
}

class _CollectSheet extends StatefulWidget {
  final _Household h;
  const _CollectSheet(this.h);

  @override
  State<_CollectSheet> createState() => _CollectSheetState();
}

class _CollectSheetState extends State<_CollectSheet> {
  String method = 'Cash';
  bool loading = false;

  Future<void> save() async {
    setState(() => loading = true);
    final amount = widget.h.due;
    await _store.collectPayment(widget.h, method);
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    Navigator.pop(context);
    _toast(context, '₹$amount collected from ${widget.h.name}');
  }

  @override
  Widget build(BuildContext context) {
    return _sheet(
      context,
      'Collect ₹${widget.h.due} from ${widget.h.name}',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final m in ['Cash', 'UPI'])
                ChoiceChip(
                  label: Text(m),
                  selected: method == m,
                  selectedColor: _pale,
                  labelStyle: TextStyle(
                    color: method == m ? _green : Colors.grey.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() => method = m),
                ),
            ],
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            style: _btn,
            onPressed: loading ? null : save,
            child: loading ? _spinner() : const Text('Confirm payment'),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// HOME PAGE  (your original layout: collector card, summary, task list)
// + DFD services grid
// =============================================================================

class CollectorHomePage extends StatefulWidget {
  const CollectorHomePage({super.key});

  @override
  State<CollectorHomePage> createState() => _CollectorHomePageState();
}

class _CollectorHomePageState extends State<CollectorHomePage> {
  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    try {
      await _store.loadHouseholds();
      await _store.loadWaste();
    } catch (_) {
      if (mounted) _toast(context, 'Could not load households');
    }
  }

  void open(Widget page) =>
      Navigator.push(context, CupertinoPageRoute(builder: (_) => page));

  // Wraps each child in a fade + slide-up with a small delay (staggered list)
  List<Widget> stagger(List<Widget> children) {
    return [
      for (int i = 0; i < children.length; i++)
        _FadeSlideIn(
          delay: Duration(milliseconds: i * 45 > 500 ? 500 : i * 45),
          child: children[i],
        ),
    ];
  }

  // Notifications built from the data
  void showNotifications() {
    HapticFeedback.lightImpact();
    final items = <String>[];
    if (_store.pending > 0) {
      items.add('${_store.pending} collections are still pending.');
    }
    final open = _store.requests.where((r) => r.status == 'Assigned').length;
    if (open > 0) items.add('$open assigned requests are waiting.');
    if (_store.totalDue > 0) {
      items.add('₹${_store.totalDue} fee is yet to be collected.');
    }
    _openSheet(
      context,
      _sheet(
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
                        color: _green,
                      ),
                      title: Text(t, style: const TextStyle(fontSize: 14)),
                    ),
                ],
              ),
      ),
    );
  }

  // iOS-style action sheet from the profile icon
  Future<void> showProfileSheet() async {
    HapticFeedback.selectionClick();

    final logout = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text('Collector ${_store.id}'),
        message: const Text('HARITHA BIN • Collector Portal'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: refresh,
          child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.all(20),
          child: ListenableBuilder(
            listenable: _store,
            builder: (context, _) {
              final int completed = _store.collected;
              final int total = _store.total;
              final double progress = total == 0 ? 0 : completed / total;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: stagger([
                  // Header
                  Row(
                    children: [
                      const Icon(Icons.eco, color: _green, size: 32),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'HARITHA BIN',
                          style: TextStyle(
                            color: _green,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: showNotifications,
                        icon: const Icon(
                          Icons.notifications_none,
                          color: _green,
                        ),
                      ),
                      IconButton(
                        onPressed: showProfileSheet,
                        icon: const Icon(
                          Icons.account_circle_outlined,
                          color: _green,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  // Collector details (with animated progress)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _green,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: _green.withOpacity(0.3),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'HKS COLLECTOR',
                          style: TextStyle(
                            color: _pale,
                            fontSize: 12,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _store.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Collector ID: ${_store.id} • ${_store.route}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0, end: progress),
                          duration: const Duration(milliseconds: 700),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, _) => ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: value,
                              minHeight: 7,
                              backgroundColor: Colors.white24,
                              color: _pale,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$completed of $total collections done',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    'Today\'s Collection',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _ink,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: summaryCard(
                          'Assigned',
                          total,
                          Icons.assignment_outlined,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: summaryCard(
                          'Completed',
                          completed,
                          Icons.check_circle_outline,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: summaryCard(
                          'Pending',
                          total - completed,
                          Icons.pending_actions,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  // DFD services
                  const Text(
                    'Services',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _ink,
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
                      for (int i = 0; i < _services.length; i++)
                        _FadeSlideIn(
                          delay: Duration(milliseconds: 350 + i * 70),
                          child: serviceCard(_services[i]),
                        ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    'Assigned Collection Tasks',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _ink,
                    ),
                  ),

                  const SizedBox(height: 15),

                  if (_store.households.isEmpty)
                    const Text('No households to show for your ward.'),
                  for (final h in _store.households) taskCard(h),

                  const SizedBox(height: 15),

                  const Center(
                    child: Text(
                      'HARITHA BIN • Collector Portal',
                      style: TextStyle(color: Colors.grey, fontSize: 11),
                    ),
                  ),
                ]),
              );
            },
          ),
          ),
        ),
      ),
    );
  }

  // Same order as the DFD (Level 1.3)
  List<_Svc> get _services => const [
    _Svc(
      Icons.route_outlined,
      'Household / Route',
      'View your route',
      _RoutePage(),
    ),
    _Svc(
      Icons.assignment_outlined,
      'Assigned Requests',
      'View special requests',
      _RequestsPage(),
    ),
    _Svc(
      Icons.task_alt_outlined,
      'Update Status',
      'Mark collections',
      _StatusPage(),
    ),
    _Svc(
      Icons.scale_outlined,
      'Waste Details',
      'Record / view waste',
      _WastePage(),
    ),
    _Svc(
      Icons.report_problem_outlined,
      'Issues',
      'Report / view issues',
      _IssuesPage(),
    ),
    _Svc(
      Icons.payments_outlined,
      'Payment',
      'Collect household fees',
      _PaymentPage(),
    ),
  ];

  Widget serviceCard(_Svc s) {
    return _Pressable(
      onTap: () => open(s.page),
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
            Icon(s.icon, color: _green, size: 30),
            const Spacer(),
            Text(
              s.title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: _ink,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              s.subtitle,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TASK CARD
  // ---------------------------------------------------------------------------

  Widget taskCard(_Household h) {
    final isCompleted = h.status == 'Completed';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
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
          Row(
            children: [
              const Icon(Icons.home_outlined, color: _green, size: 27),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  h.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              // Status pill: colour fades and text cross-fades on change
              AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isCompleted ? Colors.green.shade100 : _pale,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(scale: animation, child: child),
                  ),
                  child: Text(
                    h.status,
                    key: ValueKey(h.status),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isCompleted ? _green : Colors.brown,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          Text('Address: ${h.address}', style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 15),

          // Pending -> opens status sheet; Completed -> back to pending
          _Pressable(
            onTap: () {
              if (isCompleted) {
                _store.updateStatus(h, 'Pending').then((error) {
                  if (error != null && mounted) _toast(context, error);
                });
              } else {
                _openSheet(context, _StatusSheet(h));
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              width: double.infinity,
              height: 43,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isCompleted ? Colors.white : _green,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _green, width: 1.5),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, animation) =>
                    FadeTransition(opacity: animation, child: child),
                child: Text(
                  isCompleted ? 'MARK AS PENDING' : 'UPDATE STATUS',
                  key: ValueKey(isCompleted),
                  style: TextStyle(
                    color: isCompleted ? _green : Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Summary card (number animates whenever the count changes)
  Widget summaryCard(String title, int value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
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
        children: [
          Icon(icon, color: _green, size: 25),
          const SizedBox(height: 8),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: value),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => Text(
              '$v',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: _green,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _Svc {
  final IconData icon;
  final String title, subtitle;
  final Widget page;
  const _Svc(this.icon, this.title, this.subtitle, this.page);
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
  late final AnimationController _c;
  late final Animation<double> _a;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _a = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    Future.delayed(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _a,
    child: SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.08),
        end: Offset.zero,
      ).animate(_a),
      child: widget.child,
    ),
  );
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
  Widget build(BuildContext context) => GestureDetector(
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
