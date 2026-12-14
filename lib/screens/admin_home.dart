import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/admin_service.dart';
import '../services/token_storage.dart';
import 'login_page.dart' show LoginPage;
import 'users_list_page.dart';
import 'change_password_page.dart';
import 'add_local_body_page.dart';

class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  static const Color green = Color(0xFF267A45);
  static const Color paleYellow = Color(0xFFFFF8D9);
  static const Color lightGreen = Color(0xFFEAF4E5);

  // iOS-style bouncy scrolling used by every list
  static const ScrollPhysics iosPhysics = BouncingScrollPhysics(
    parent: AlwaysScrollableScrollPhysics(),
  );

  int selectedIndex = 0;

  final List<String> titles = [
    'Dashboard',
    'Users',
    'Approvals',
    'Reports',
    'Profile',
  ];

  // ---------------------------------------------------------------------------
  // PENDING APPROVALS (loaded from the backend)
  // ---------------------------------------------------------------------------

  final AdminService _adminService = AdminService();
  List<Map<String, String>> approvals = [];
  bool loadingApprovals = true;
  String? approvalsError;

  @override
  void initState() {
    super.initState();
    loadStats();
    loadAdminInfo();
    loadApprovals();
  }

  // ----- The logged-in admin's own name and ID -----
  Map<String, dynamic> adminInfo = {};

  String get adminName {
    final n = (adminInfo['name'] ?? adminInfo['username'])?.toString();
    return (n == null || n.isEmpty) ? 'Administrator' : n;
  }

  String get adminId {
    final id = adminInfo['login_id'];
    return id == null ? '-' : 'ADMIN-${id.toString().padLeft(3, '0')}';
  }

  Future<void> loadAdminInfo() async {
    try {
      final data = await _adminService.getProfile();
      if (!mounted) return;
      setState(() => adminInfo = data);
    } catch (_) {
      // keep the placeholder if the server is unreachable
    }
  }

  // ----- Dashboard numbers from the backend -----
  Map<String, int> stats = {};
  int stat(String key) => stats[key] ?? 0;

  Future<void> loadStats() async {
    try {
      final data = await _adminService.getStats();
      if (!mounted) return;
      setState(() {
        stats = data.map((k, v) => MapEntry(k, (v as num).toInt()));
      });
    } catch (_) {
      // keep the old numbers if the server is unreachable
    }
  }

  void openUsers(String title, {String? role, String? status}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UsersListPage(title: title, role: role, status: status),
      ),
    ).then((_) {
      loadStats(); // block/unblock may have changed the numbers
      loadApprovals();
    });
  }

  void comingSoon(String feature) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$feature will be available once its data is added.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: green,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  Future<void> loadApprovals() async {
    setState(() {
      loadingApprovals = true;
      approvalsError = null;
    });
    try {
      final rows = await _adminService.getPending();
      if (!mounted) return;
      setState(() {
        approvals = rows
            .map<Map<String, String>>(
              (r) => {
                'name': (r['full_name'] ?? r['username']).toString(),
                'role': roleLabel(r['role'].toString()),
                'id': r['login_id'].toString(),
                'phone': (r['phone'] ?? '').toString(),
                'ward': (r['ward_no'] ?? '').toString(),
              },
            )
            .toList();
        loadingApprovals = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        approvalsError =
            'Could not load. Log in again as Admin, or check the server.';
        loadingApprovals = false;
      });
    }
  }

  // Calls the backend. Returns true when the server accepted the decision.
  Future<bool> decide(String id, String status) async {
    final backendStatus = status == 'Approved' ? 'Active' : 'Rejected';
    String? error;
    try {
      error = await _adminService.setStatus(int.parse(id), backendStatus);
    } catch (e) {
      error = 'Cannot reach server';
    }
    if (!mounted) return false;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(error ?? 'Account ${status.toLowerCase()}'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: (error != null || status == 'Rejected')
              ? Colors.red.shade400
              : green,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    if (error == null) loadStats();
    return error == null;
  }

  void changeTab(int index) {
    if (index == selectedIndex) return;
    HapticFeedback.selectionClick();
    setState(() => selectedIndex = index);
    if (index == 2) loadApprovals(); // always show fresh data
    if (index == 0 || index == 1) loadStats();
  }

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final pages = [
      dashboard(),
      usersPage(),
      approvalsPage(),
      reportsPage(),
      profilePage(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F5),
      appBar: AppBar(
        backgroundColor: green,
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
            onPressed: () => HapticFeedback.lightImpact(),
            icon: const Icon(Icons.notifications_outlined),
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
          child: pages[selectedIndex],
        ),
      ),

      bottomNavigationBar: buildNavBar(),
    );
  }

  // ---------------------------------------------------------------------------
  // ANIMATED BOTTOM NAVIGATION
  // ---------------------------------------------------------------------------

  Widget buildNavBar() {
    const items = [
      _NavData(Icons.dashboard_outlined, Icons.dashboard, 'Home'),
      _NavData(Icons.people_outline, Icons.people, 'Users'),
      _NavData(Icons.verified_user_outlined, Icons.verified_user, 'Approvals'),
      _NavData(Icons.analytics_outlined, Icons.analytics, 'Reports'),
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
  // HELPERS
  // ---------------------------------------------------------------------------

  // Wraps each child in a fade + slide-up with a small delay (staggered list)
  List<Widget> stagger(List<Widget> children) {
    return [
      for (int i = 0; i < children.length; i++)
        _FadeSlideIn(
          delay: Duration(milliseconds: i * 45 > 450 ? 450 : i * 45),
          child: children[i],
        ),
    ];
  }

  // One reusable tile used by every list on every page
  Widget tile({
    required IconData icon,
    required String title,
    String? subtitle,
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
                      backgroundColor: lightGreen,
                      child: Icon(icon, color: green),
                    )
                  : Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(icon, color: green),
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
              Icon(
                Icons.chevron_right_rounded,
                color: Colors.grey.shade400,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ADMIN DASHBOARD
  // ---------------------------------------------------------------------------

  Widget dashboard() {
    return SingleChildScrollView(
      physics: iosPhysics,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: stagger([
          const Text(
            'Admin Dashboard',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF26352B),
            ),
          ),

          const SizedBox(height: 5),

          const Text(
            'Monitor and manage the entire Haritha Bin system.',
            style: TextStyle(color: Colors.grey),
          ),

          const SizedBox(height: 20),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: paleYellow,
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
                const Icon(Icons.admin_panel_settings, size: 40, color: green),
                const SizedBox(height: 12),
                Text(
                  adminName,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text('Administrator ID: $adminId'),
                const SizedBox(height: 5),
                const Text(
                  'Full System Access',
                  style: TextStyle(color: green),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          const Text(
            'System Overview',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: statCard(
                  'Total Users',
                  stat('totalUsers'),
                  Icons.people_outline,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: statCard(
                  'Local Bodies',
                  stat('localBodies'),
                  Icons.account_balance,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: statCard(
                  'Collectors',
                  stat('collectors'),
                  Icons.groups_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: statCard(
                  'Pending Approvals',
                  stat('pending'),
                  Icons.pending_actions,
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          const Text(
            'Account Management',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),

          serviceTile(
            Icons.people_outline,
            'User Management',
            'Manage all registered accounts',
            () => changeTab(1),
          ),

          serviceTile(
            Icons.verified_user_outlined,
            'Account Approvals',
            'Review new registration requests',
            () => changeTab(2),
          ),

          serviceTile(
            Icons.account_balance_outlined,
            'Local Body Management',
            'Manage Panchayat and Municipality accounts',
            () => openUsers('Local Bodies', role: 'Local Body'),
          ),

          serviceTile(
            Icons.add_business_outlined,
            'Add Local Body',
            'Create a Panchayat, Municipality or Corporation account',
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddLocalBodyPage()),
            ).then((_) => loadStats()),
          ),

          serviceTile(
            Icons.groups_outlined,
            'Collector Management',
            'Manage Haritha Karma Sena accounts',
            () => openUsers('HKS Collectors', role: 'Collector'),
          ),

          const SizedBox(height: 22),

          const Text(
            'System Monitoring',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),

          serviceTile(
            Icons.recycling,
            'Collection Monitoring',
            'Monitor collection activities',
            () => comingSoon('Collection monitoring'),
          ),

          serviceTile(
            Icons.report_problem_outlined,
            'Violation Reports',
            'Monitor public environmental reports',
            () => comingSoon('Violation reports'),
          ),

          serviceTile(
            Icons.payment_outlined,
            'Payment Monitoring',
            'Monitor payments and transactions',
            () => comingSoon('Payment monitoring'),
          ),

          serviceTile(
            Icons.bar_chart_outlined,
            'System Reports',
            'View overall system statistics',
            () => changeTab(3),
          ),

          const SizedBox(height: 20),
        ]),
      ),
    );
  }

  // STATISTICS CARD (number counts up from 0, with thousands separator)

  Widget statCard(String title, int value, IconData icon) {
    return _Pressable(
      onTap: () {},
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
            Icon(icon, color: green, size: 27),
            const SizedBox(height: 12),
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: value),
              duration: const Duration(milliseconds: 1200),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => Text(
                formatNumber(v),
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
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

  // 1850 -> 1,850
  String formatNumber(int v) {
    return v.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );
  }

  // SERVICE TILE

  Widget serviceTile(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return tile(icon: icon, title: title, subtitle: subtitle, onTap: onTap);
  }

  // ---------------------------------------------------------------------------
  // USERS PAGE
  // ---------------------------------------------------------------------------

  Widget usersPage() {
    return ListView(
      physics: iosPhysics,
      padding: const EdgeInsets.all(16),
      children: stagger([
        const Text(
          'User Management',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 15),

        userTile(
          'Household Users',
          '${formatNumber(stat('households'))} active',
          Icons.home_outlined,
          () => openUsers('Household Users', role: 'Citizen'),
        ),

        userTile(
          'Commercial Users',
          '${formatNumber(stat('commercial'))} active',
          Icons.store_outlined,
          () => openUsers('Commercial Users', role: 'Institution'),
        ),

        userTile(
          'HKS Collectors',
          '${formatNumber(stat('collectors'))} active',
          Icons.groups_outlined,
          () => openUsers('HKS Collectors', role: 'Collector'),
        ),

        userTile(
          'Local Body Officials',
          '${formatNumber(stat('localBodies'))} active',
          Icons.account_balance_outlined,
          () => openUsers('Local Bodies', role: 'Local Body'),
        ),

        const SizedBox(height: 20),

        const Text(
          'Account Actions',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 10),

        serviceTile(
          Icons.block,
          'Blocked Accounts',
          '${stat('blocked')} blocked',
          () => openUsers('Blocked Accounts', status: 'Blocked'),
        ),

        serviceTile(
          Icons.person_search,
          'Search Users',
          'Find accounts by name, username or phone',
          () => openUsers('All Users'),
        ),
      ]),
    );
  }

  Widget userTile(
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap,
  ) {
    return tile(icon: icon, title: title, subtitle: subtitle, onTap: onTap);
  }

  // ---------------------------------------------------------------------------
  // APPROVALS PAGE (real data from the backend)
  // ---------------------------------------------------------------------------

  Widget approvalItem(Map<String, String> a, int i) {
    final id = a['id']!;
    return _FadeSlideIn(
      key: ValueKey('in-$id'),
      delay: Duration(milliseconds: 150 + i * 80),
      child: _ApprovalCard(
        key: ValueKey(id),
        name: a['name']!,
        role: a['role']!,
        id: id,
        phone: a['phone'] ?? '',
        ward: a['ward'] ?? '',
        onDecision: (status) => decide(id, status),
        onRemoved: () {
          setState(() => approvals.removeWhere((x) => x['id'] == id));
        },
      ),
    );
  }

  Widget approvalsPage() {
    return RefreshIndicator(
      color: green,
      onRefresh: loadApprovals,
      child: ListView(
        physics: iosPhysics,
        padding: const EdgeInsets.all(16),
        children: [
          ...stagger([
            const Text(
              'Registration Approvals',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Review and manage pending account registrations.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 20),
          ]),

          if (loadingApprovals)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator(color: green)),
            ),

          if (approvalsError != null)
            Padding(
              padding: const EdgeInsets.only(top: 30),
              child: Column(
                children: [
                  Text(approvalsError!, textAlign: TextAlign.center),
                  TextButton(
                    onPressed: loadApprovals,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),

          if (!loadingApprovals && approvalsError == null)
            for (int i = 0; i < approvals.length; i++)
              approvalItem(approvals[i], i),

          if (!loadingApprovals && approvalsError == null && approvals.isEmpty)
            const _AllCaughtUp(),
        ],
      ),
    );
  }

  // SEARCH USERS (iOS-style dialog with a search field)

  Future<void> showSearchDialog() async {
    final controller = TextEditingController();

    await showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Search Users'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoSearchTextField(
            controller: controller,
            placeholder: 'Enter name or user ID',
            autofocus: true,
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(context),
            child: const Text('Search'),
          ),
        ],
      ),
    );

    // Dispose after the dialog's closing animation has finished
    Future.delayed(const Duration(milliseconds: 500), controller.dispose);
  }

  // ---------------------------------------------------------------------------
  // REPORTS PAGE
  // ---------------------------------------------------------------------------

  Widget reportsPage() {
    return ListView(
      physics: iosPhysics,
      padding: const EdgeInsets.all(16),
      children: stagger([
        const Text(
          'System Reports',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 20),

        reportTile(Icons.recycling, 'Waste Collection Report'),
        reportTile(Icons.people, 'User Registration Report'),
        reportTile(Icons.account_balance, 'Local Body Report'),
        reportTile(Icons.payments, 'Payment Report'),
        reportTile(Icons.report_problem, 'Violation Report'),
        reportTile(Icons.groups, 'Collector Performance Report'),
      ]),
    );
  }

  Widget reportTile(IconData icon, String title) {
    return tile(
      icon: icon,
      title: title,
      margin: const EdgeInsets.only(bottom: 12),
      onTap: () {},
    );
  }

  // ---------------------------------------------------------------------------
  // PROFILE PAGE
  // ---------------------------------------------------------------------------

  Widget profilePage() {
    return ListView(
      physics: iosPhysics,
      padding: const EdgeInsets.all(20),
      children: stagger([
        const SizedBox(height: 20),

        // Avatar pops in with a bounce
        Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.5, end: 1.0),
            duration: const Duration(milliseconds: 900),
            curve: Curves.elasticOut,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: const CircleAvatar(
              radius: 45,
              backgroundColor: lightGreen,
              child: Icon(Icons.admin_panel_settings, size: 50, color: green),
            ),
          ),
        ),

        const SizedBox(height: 15),

        Center(
          child: Text(
            adminName,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),

        const SizedBox(height: 25),

        profileTile(Icons.person_outline, 'Admin Information'),
        profileTile(
          Icons.lock_outline,
          'Change Password',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ChangePasswordPage()),
          ),
        ),
        profileTile(Icons.settings_outlined, 'System Settings'),
        profileTile(Icons.security_outlined, 'Security Settings'),
        profileTile(Icons.help_outline, 'Help & Support'),
        profileTile(Icons.logout, 'Logout', onTap: confirmLogout),
      ]),
    );
  }

  Widget profileTile(IconData icon, String title, {VoidCallback? onTap}) {
    return tile(
      icon: icon,
      title: title,
      circleIcon: false,
      onTap: onTap ?? () {},
    );
  }

  // LOGOUT: confirmation, clear the saved token, then fade back to login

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
    await TokenStorage.clear();
    if (!mounted) return;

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

// =============================================================================
// APPROVAL CARD: waits for the server, then slides away after Approve / Reject
// =============================================================================

class _ApprovalCard extends StatefulWidget {
  final String name;
  final String role;
  final String id;
  final String phone;
  final String ward;

  // Returns true when the server accepted the decision
  final Future<bool> Function(String status) onDecision;
  final VoidCallback onRemoved;

  const _ApprovalCard({
    super.key,
    required this.name,
    required this.role,
    required this.id,
    this.phone = '',
    this.ward = '',
    required this.onDecision,
    required this.onRemoved,
  });

  @override
  State<_ApprovalCard> createState() => _ApprovalCardState();
}

class _ApprovalCardState extends State<_ApprovalCard>
    with SingleTickerProviderStateMixin {
  static const Color green = Color(0xFF267A45);

  late final AnimationController _controller;
  bool _busy = false;
  String? _status;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _decide(String status) async {
    if (_busy) return;

    if (status == 'Approved') {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }

    setState(() {
      _busy = true;
      _status = status;
    });

    final ok = await widget.onDecision(status);
    if (!mounted) return;

    // Server refused or unreachable: keep the card so the admin can retry
    if (!ok) {
      setState(() {
        _busy = false;
        _status = null;
      });
      return;
    }

    _controller.forward().whenComplete(() {
      if (mounted) widget.onRemoved();
    });
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInCubic,
    );

    return SizeTransition(
      sizeFactor: Tween<double>(begin: 1.0, end: 0.0).animate(curved),
      axisAlignment: -1,
      child: FadeTransition(
        opacity: Tween<double>(begin: 1.0, end: 0.0).animate(curved),
        child: SlideTransition(
          // approved cards leave to the right, rejected cards to the left
          position: Tween<Offset>(
            begin: Offset.zero,
            end: Offset(_status == 'Rejected' ? -1 : 1, 0),
          ).animate(curved),
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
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
                Text(
                  widget.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(widget.role),
                if (widget.phone.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text('Phone: ${widget.phone}'),
                ],
                if (widget.ward.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text('Ward: ${widget.ward}'),
                ],
                const SizedBox(height: 5),
                Text(
                  'Account ID: ${widget.id}',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: _Pressable(
                        onTap: () => _decide('Rejected'),
                        child: Container(
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.red.shade300),
                          ),
                          child: const Text(
                            'Reject',
                            style: TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Pressable(
                        onTap: () => _decide('Approved'),
                        child: Container(
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: green,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Approve',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Shown when every registration has been handled
class _AllCaughtUp extends StatelessWidget {
  const _AllCaughtUp();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 50),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.5, end: 1.0),
        duration: const Duration(milliseconds: 900),
        curve: Curves.elasticOut,
        builder: (context, scale, child) => Opacity(
          opacity: scale.clamp(0.0, 1.0),
          child: Transform.scale(scale: scale, child: child),
        ),
        child: const Column(
          children: [
            Icon(
              Icons.check_circle_outline,
              size: 70,
              color: Color(0xFF267A45),
            ),
            SizedBox(height: 14),
            Text(
              'All caught up!',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 6),
            Text(
              'No pending registrations.',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// REUSABLE ANIMATION WIDGETS
// =============================================================================

// Fade + slide up, starting after a delay (used for staggered lists)
class _FadeSlideIn extends StatefulWidget {
  final Widget child;
  final Duration delay;

  const _FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
  });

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

// Bottom navigation item: pill with label slides open when selected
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

  static const Color green = Color(0xFF267A45);
  static const Color lightGreen = Color(0xFFEAF4E5);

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
          color: selected ? lightGreen : Colors.transparent,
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
