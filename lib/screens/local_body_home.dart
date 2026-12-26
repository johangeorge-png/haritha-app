import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'login_page.dart' show LoginPage;
import 'collectors_page.dart';
import 'issues_page.dart';
import 'violations_page.dart';

class LocalBodyHomePage extends StatefulWidget {
  const LocalBodyHomePage({super.key});

  @override
  State<LocalBodyHomePage> createState() => _LocalBodyHomePageState();
}

class _LocalBodyHomePageState extends State<LocalBodyHomePage> {
  static const Color green = Color(0xFF267A45);
  static const Color paleYellow = Color(0xFFFFF8D9);
  static const Color lightGreen = Color(0xFFEAF4E5);
  static const Color background = Color(0xFFF7F9F5);

  // iOS-style bouncy scrolling used by every list
  static const ScrollPhysics iosPhysics = BouncingScrollPhysics(
    parent: AlwaysScrollableScrollPhysics(),
  );

  int selectedIndex = 0;

  final List<String> titles = [
    'Dashboard',
    'Households',
    'Collectors',
    'Reports',
    'Profile',
  ];

  void changeTab(int index) {
    if (index == selectedIndex) return;
    HapticFeedback.selectionClick();
    setState(() => selectedIndex = index);
  }

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final pages = [
      dashboard(),
      householdsPage(),
      collectorsPage(),
      reportsPage(),
      profilePage(),
    ];

    return Scaffold(
      backgroundColor: background,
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
                fontWeight: FontWeight.bold,
                fontSize: 18,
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
          IconButton(
            onPressed: () => changeTab(4),
            icon: const Icon(Icons.account_circle_outlined),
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
      _NavData(Icons.groups_outlined, Icons.groups, 'Collectors'),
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
    bool chevron = true,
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
              if (chevron)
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
  // DASHBOARD
  // ---------------------------------------------------------------------------

  Widget dashboard() {
    return SingleChildScrollView(
      physics: iosPhysics,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: stagger([
          const Text(
            'Local Body Dashboard',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: Color(0xFF26352B),
            ),
          ),

          const SizedBox(height: 5),

          const Text(
            'Monitor and manage waste management activities.',
            style: TextStyle(color: Colors.grey),
          ),

          const SizedBox(height: 20),

          // LOCAL BODY DETAILS
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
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
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.account_balance, color: green, size: 35),
                SizedBox(height: 12),
                Text(
                  'Local Body Administration',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                SizedBox(height: 5),
                Text('Local Body ID: LB-0001'),
                SizedBox(height: 5),
                Text('Management Dashboard', style: TextStyle(color: green)),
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
                child: statCard('Households', 1250, Icons.home_outlined),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: statCard('Commercial', 180, Icons.store_outlined),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: statCard('Collectors', 25, Icons.groups_outlined),
              ),
              const SizedBox(width: 12),
              Expanded(child: statCard('Requests', 48, Icons.recycling)),
            ],
          ),

          const SizedBox(height: 24),

          const Text(
            'Collection Monitoring',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(18),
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
              children: [
                progressRow('Completed', 35, 0.73, green),
                const SizedBox(height: 18),
                progressRow('Pending', 10, 0.21, Colors.orange),
                const SizedBox(height: 18),
                progressRow('Missed', 3, 0.06, Colors.red),
              ],
            ),
          ),

          const SizedBox(height: 24),

          const Text(
            'Administration Services',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),

          serviceTile(
            Icons.people_outline,
            'Manage Households',
            'View and manage registered households',
            () => changeTab(1),
          ),

          serviceTile(
            Icons.store_outlined,
            'Commercial Users',
            'Manage shops and establishments',
            () {},
          ),

          serviceTile(
            Icons.groups_outlined,
            'Manage Collectors',
            'View collector details and assignments',
            () => changeTab(2),
          ),

          serviceTile(
            Icons.route_outlined,
            'Collection Schedules',
            'Monitor collection schedules and routes',
            () {},
          ),

          serviceTile(
            Icons.report_problem_outlined,
            'Complaints & Issues',
            'Review reported problems',
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LocalBodyIssuesPage()),
            ),
          ),

          serviceTile(
            Icons.campaign_outlined,
            'Violation Reports',
            'Reports sent by the public',
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ViolationsPage()),
            ),
          ),

          serviceTile(
            Icons.bar_chart_outlined,
            'System Reports',
            'View waste collection statistics',
            () => changeTab(3),
          ),

          const SizedBox(height: 20),
        ]),
      ),
    );
  }

  // STATISTICS CARD (number counts up from 0)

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
                '$v',
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  // PROGRESS BAR (fills smoothly)

  Widget progressRow(String title, int value, double progress, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: value),
              duration: const Duration(milliseconds: 1200),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => Text('$v'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: progress),
          duration: const Duration(milliseconds: 1200),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => LinearProgressIndicator(
            value: v,
            backgroundColor: Colors.grey.shade200,
            color: color,
            minHeight: 8,
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ],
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
  // HOUSEHOLDS PAGE
  // ---------------------------------------------------------------------------

  Widget householdsPage() {
    return ListView(
      physics: iosPhysics,
      padding: const EdgeInsets.all(16),
      children: stagger([
        const Text(
          'Registered Users',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 15),

        userTile('Household Users', '1250 Registered', Icons.home),

        userTile('Commercial Users', '180 Registered', Icons.store),

        const SizedBox(height: 20),

        const Text(
          'User Management',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 10),

        tile(
          icon: Icons.person_add_alt_1,
          title: 'New Registrations',
          subtitle: 'Review registration requests',
          circleIcon: false,
          onTap: () {},
        ),

        tile(
          icon: Icons.manage_accounts,
          title: 'Manage Accounts',
          subtitle: 'View registered user accounts',
          circleIcon: false,
          onTap: () {},
        ),
      ]),
    );
  }

  Widget userTile(String title, String subtitle, IconData icon) {
    return tile(icon: icon, title: title, subtitle: subtitle, onTap: () {});
  }

  // ---------------------------------------------------------------------------
  // COLLECTORS PAGE
  // ---------------------------------------------------------------------------

  Widget collectorsPage() {
    return ListView(
      physics: iosPhysics,
      padding: const EdgeInsets.all(16),
      children: stagger([
        const Text(
          'Collector Management',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 15),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: paleYellow,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const Icon(Icons.groups, color: green, size: 34),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      TweenAnimationBuilder<int>(
                        tween: IntTween(begin: 0, end: 25),
                        duration: const Duration(milliseconds: 1000),
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => Text(
                          '$v',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      const Text(
                        ' Registered Collectors',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Haritha Karma Sena',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        const Text(
          'Collector Activities',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),

        const SizedBox(height: 10),

        serviceTile(
          Icons.person_search,
          'View Collectors',
          'View collector profiles and details',
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CollectorsPage()),
          ),
        ),

        serviceTile(
          Icons.assignment_ind_outlined,
          'Assign Collectors',
          'Assign collection areas and households',
          () {},
        ),

        serviceTile(
          Icons.calendar_month,
          'Manage Schedules',
          'Monitor daily collection schedules',
          () {},
        ),

        serviceTile(
          Icons.location_on_outlined,
          'Routes & Areas',
          'Manage collection routes',
          () {},
        ),

        serviceTile(
          Icons.warning_amber,
          'Collector Issues',
          'Review operational issue reports',
          () {},
        ),
      ]),
    );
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
          'Reports & Monitoring',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 20),

        reportCard(
          'Waste Collection Report',
          'Collection activities and completion status',
          Icons.recycling,
        ),

        reportCard(
          'Household Report',
          'Registered household statistics',
          Icons.home,
        ),

        reportCard(
          'Commercial Report',
          'Commercial waste management statistics',
          Icons.store,
        ),

        reportCard(
          'Payment Report',
          'Collection payments and pending amounts',
          Icons.payments,
        ),

        reportCard(
          'Complaint Report',
          'Complaints and resolution status',
          Icons.report_problem,
        ),

        reportCard(
          'Collector Performance',
          'Collector activity and work status',
          Icons.groups,
        ),
      ]),
    );
  }

  Widget reportCard(String title, String subtitle, IconData icon) {
    return tile(
      icon: icon,
      title: title,
      subtitle: subtitle,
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
      padding: const EdgeInsets.all(16),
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
              radius: 42,
              backgroundColor: lightGreen,
              child: Icon(Icons.account_balance, size: 45, color: green),
            ),
          ),
        ),

        const SizedBox(height: 15),

        const Center(
          child: Text(
            'Local Body Administrator',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
          ),
        ),

        const SizedBox(height: 25),

        profileTile(Icons.business, 'Local Body Information'),
        profileTile(Icons.person, 'Administrator Details'),
        profileTile(Icons.location_on, 'Area Information'),
        profileTile(Icons.lock, 'Change Password'),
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

  // iOS-style confirmation dialog, then fade back to the login page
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
