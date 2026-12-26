import 'dart:typed_data';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'login_page.dart' show LoginPage;
import '../services/violation_service.dart';

class ReporterHomePage extends StatefulWidget {
  const ReporterHomePage({super.key});

  @override
  State<ReporterHomePage> createState() => _ReporterHomePageState();
}

class _ReporterHomePageState extends State<ReporterHomePage> {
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
    'Report Violation',
    'My Reports',
    'Profile',
  ];

  // ---------------------------------------------------------------------------
  // FORM STATE
  // ---------------------------------------------------------------------------

  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController locationController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();

  String selectedViolation = 'Illegal Waste Dumping';
  bool submitAttempted = false; // inline errors only show after first submit
  bool isSubmitting = false;

  final List<String> violations = [
    'Illegal Waste Dumping',
    'Burning of Waste',
    'Waste Accumulation',
    'Public Place Littering',
    'Water Body Pollution',
    'Other',
  ];

  // Reports sent from this phone, loaded from the server
  List<Map<String, String>> reports = [];
  Uint8List? photo;

  @override
  void initState() {
    super.initState();
    loadReports();
  }

  Future<void> loadReports() async {
    try {
      final rows = await ViolationService().myReports();
      if (!mounted) return;
      setState(() {
        reports = [
          for (final r in rows)
            {
              'title': r['type'].toString(),
              'id': reportId(r['id'] as int),
              'status': r['status'].toString(),
            },
        ];
      });
    } catch (_) {
      if (mounted) showSnack('Could not load your reports', error: true);
    }
  }

  String reportId(int n) => 'HKB-R${n.toString().padLeft(3, '0')}';

  Future<void> pickPhoto() async {
    FocusScope.of(context).unfocus();
    final source = await showCupertinoModalPopup<ImageSource>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Add a photo'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(context, ImageSource.camera),
            child: const Text('Take photo'),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(context, ImageSource.gallery),
            child: const Text('Choose from gallery'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ),
    );
    if (source == null) return;
    try {
      // Shrunk so that it uploads quickly
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 70,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (mounted) setState(() => photo = bytes);
    } catch (_) {
      if (mounted) showSnack('Could not get the photo', error: true);
    }
  }

  int countStatus(String status) =>
      reports.where((r) => r['status'] == status).length;

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    locationController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  void changeTab(int index) {
    if (index == selectedIndex) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    setState(() => selectedIndex = index);
  }

  // ---------------------------------------------------------------------------
  // VALIDATION
  // ---------------------------------------------------------------------------

  String? get nameError =>
      nameController.text.trim().isEmpty ? 'Please enter your name' : null;

  String? get phoneError {
    final phone = phoneController.text.trim();
    if (phone.isEmpty) return 'Please enter your phone number';
    if (phone.length != 10) return 'Enter a valid 10-digit phone number';
    return null;
  }

  String? get locationError => locationController.text.trim().isEmpty
      ? 'Please enter the incident location'
      : null;

  String? get descriptionError => descriptionController.text.trim().isEmpty
      ? 'Please describe the incident'
      : null;

  bool get formValid =>
      nameError == null &&
      phoneError == null &&
      locationError == null &&
      descriptionError == null;

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final pages = [dashboard(), reportPage(), historyPage(), profilePage()];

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
      _NavData(Icons.home_outlined, Icons.home, 'Home'),
      _NavData(Icons.add_a_photo_outlined, Icons.add_a_photo, 'Report'),
      _NavData(Icons.history, Icons.history, 'My Reports'),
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

  void showSnack(String message, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: error ? Colors.red.shade400 : green,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  Color statusColor(String status) {
    switch (status) {
      case 'Resolved':
        return Colors.green;
      case 'Rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  // One reusable tile (tappable tiles get the iOS press effect)
  Widget tile({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    bool circleIcon = true,
    bool chevron = false,
    EdgeInsets margin = const EdgeInsets.only(bottom: 10),
  }) {
    final content = Container(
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
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing,
          if (chevron)
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.grey.shade400,
              size: 24,
            ),
        ],
      ),
    );

    return Padding(
      padding: margin,
      child: onTap == null ? content : _Pressable(onTap: onTap, child: content),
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
            'Welcome!',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF26352B),
            ),
          ),

          const SizedBox(height: 5),

          const Text(
            'Help keep your surroundings clean and healthy.',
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
                const Icon(
                  Icons.report_problem_outlined,
                  size: 40,
                  color: green,
                ),
                const SizedBox(height: 12),
                const Text(
                  'See a waste-related violation?',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Report illegal dumping, waste burning '
                  'and other environmental issues.',
                ),
                const SizedBox(height: 18),
                _PrimaryButton(
                  icon: Icons.add,
                  label: 'Report a Violation',
                  onTap: () => changeTab(1),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          const Text(
            'My Report Overview',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: statCard(
                  'Total Reports',
                  reports.length,
                  Icons.description_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: statCard(
                  'Resolved',
                  countStatus('Resolved'),
                  Icons.check_circle_outline,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: statCard(
                  'Under Review',
                  countStatus('Under Review'),
                  Icons.pending_actions,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: statCard(
                  'Rejected',
                  countStatus('Rejected'),
                  Icons.cancel_outlined,
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          const Text(
            'How It Works',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),

          stepTile(
            Icons.camera_alt_outlined,
            '1. Capture Evidence',
            'Take a photograph of the violation.',
          ),

          stepTile(
            Icons.location_on_outlined,
            '2. Share Location',
            'Provide the location of the incident.',
          ),

          stepTile(
            Icons.send_outlined,
            '3. Submit Report',
            'Send the report to the concerned authority.',
          ),

          stepTile(
            Icons.track_changes,
            '4. Track Progress',
            'Monitor the status of your complaint.',
          ),

          const SizedBox(height: 20),
        ]),
      ),
    );
  }

  // STATISTICS (number counts up from 0, keeps two digits like "05")

  Widget statCard(String title, int value, IconData icon) {
    return Container(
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
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => Text(
              v.toString().padLeft(2, '0'),
              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
            ),
          ),
          Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      ),
    );
  }

  // HOW IT WORKS

  Widget stepTile(IconData icon, String title, String subtitle) {
    return tile(icon: icon, title: title, subtitle: subtitle);
  }

  // ---------------------------------------------------------------------------
  // REPORT FORM
  // ---------------------------------------------------------------------------

  Widget reportPage() {
    return SingleChildScrollView(
      physics: iosPhysics,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: stagger([
          const Text(
            'Report a Violation',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 6),

          const Text(
            'Provide details about the waste-related issue.',
            style: TextStyle(color: Colors.grey),
          ),

          const SizedBox(height: 22),

          const Text('Your Name'),
          const SizedBox(height: 7),
          textField(
            nameController,
            'Enter your name',
            error: nameError,
            action: TextInputAction.next,
            capitalization: TextCapitalization.words,
          ),

          const SizedBox(height: 16),

          const Text('Phone Number'),
          const SizedBox(height: 7),
          textField(
            phoneController,
            'Enter your phone number',
            keyboard: TextInputType.phone,
            error: phoneError,
            action: TextInputAction.next,
            formatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
          ),

          const SizedBox(height: 16),

          const Text('Violation Type'),
          const SizedBox(height: 7),

          // iOS-style wheel picker instead of a dropdown
          _Pressable(
            onTap: pickViolation,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade400),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.3),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: Align(
                        key: ValueKey(selectedViolation),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          selectedViolation,
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                  ),
                  const Icon(Icons.unfold_more_rounded, color: green),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          const Text('Incident Location'),
          const SizedBox(height: 7),
          textField(
            locationController,
            'Enter location or address',
            error: locationError,
            action: TextInputAction.next,
            capitalization: TextCapitalization.sentences,
          ),

          const SizedBox(height: 16),

          const Text('Upload Evidence'),
          const SizedBox(height: 7),

          _Pressable(
            onTap: isSubmitting ? null : pickPhoto,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: lightGreen,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: green),
              ),
              child: Column(
                children: [
                  if (photo != null)
                    Image.memory(photo!, height: 160, fit: BoxFit.cover)
                  else
                    const Icon(
                      Icons.cloud_upload_outlined,
                      color: green,
                      size: 40,
                    ),
                  const SizedBox(height: 10),
                  Text(
                    photo == null ? 'Upload Photograph' : 'Change Photograph',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: green,
                    ),
                  ),
                  const Text(
                    'Attach evidence of the violation',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          const Text('Description'),
          const SizedBox(height: 7),

          textField(
            descriptionController,
            'Describe the incident...',
            error: descriptionError,
            maxLines: 4,
            action: TextInputAction.newline,
            keyboard: TextInputType.multiline,
            capitalization: TextCapitalization.sentences,
          ),

          const SizedBox(height: 25),

          _SubmitButton(isLoading: isSubmitting, onTap: submitReport),

          const SizedBox(height: 20),
        ]),
      ),
    );
  }

  Widget textField(
    TextEditingController controller,
    String hint, {
    TextInputType keyboard = TextInputType.text,
    String? error,
    int maxLines = 1,
    TextInputAction action = TextInputAction.done,
    TextCapitalization capitalization = TextCapitalization.none,
    List<TextInputFormatter>? formatters,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: maxLines,
      enabled: !isSubmitting,
      textInputAction: action,
      textCapitalization: capitalization,
      inputFormatters: formatters,
      // once the user has tried to submit, errors clear live as they type
      onChanged: (_) {
        if (submitAttempted) setState(() {});
      },
      decoration: InputDecoration(
        hintText: hint,
        errorText: submitAttempted ? error : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: green, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.red.shade300),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.red.shade400, width: 1.5),
        ),
      ),
    );
  }

  // iOS wheel picker in a bottom sheet
  Future<void> pickViolation() async {
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();

    int tempIndex = violations.indexOf(selectedViolation);

    final picked = await showCupertinoModalPopup<String>(
      context: context,
      builder: (context) => Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        child: SizedBox(
          height: 290,
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CupertinoButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                      CupertinoButton(
                        onPressed: () =>
                            Navigator.pop(context, violations[tempIndex]),
                        child: const Text(
                          'Done',
                          style: TextStyle(
                            color: green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: CupertinoPicker(
                    itemExtent: 40,
                    scrollController: FixedExtentScrollController(
                      initialItem: tempIndex,
                    ),
                    onSelectedItemChanged: (i) {
                      tempIndex = i;
                      HapticFeedback.selectionClick();
                    },
                    children: [
                      for (final v in violations)
                        Center(
                          child: Text(
                            v,
                            style: const TextStyle(
                              fontSize: 18,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (picked != null && mounted) {
      setState(() => selectedViolation = picked);
    }
  }

  Future<void> submitReport() async {
    if (isSubmitting) return;
    FocusScope.of(context).unfocus();

    setState(() => submitAttempted = true);

    if (!formValid) {
      HapticFeedback.mediumImpact();
      showSnack('Please complete all required fields.', error: true);
      return;
    }

    HapticFeedback.lightImpact();
    setState(() => isSubmitting = true);

    final String id;
    try {
      final number = await ViolationService().submit(
        name: nameController.text.trim(),
        phone: phoneController.text.trim(),
        type: selectedViolation,
        location: locationController.text.trim(),
        description: descriptionController.text.trim(),
        photo: photo,
      );
      id = reportId(number);
    } catch (e) {
      if (!mounted) return;
      setState(() => isSubmitting = false);
      final text = e.toString();
      showSnack(
        text.startsWith('Exception: ')
            ? text.substring(11)
            : 'Cannot reach server',
        error: true,
      );
      return;
    }
    if (!mounted) return;

    setState(() {
      reports.insert(0, {
        'title': selectedViolation,
        'id': id,
        'status': 'Under Review',
      });
      photo = null;
      isSubmitting = false;
      submitAttempted = false;
      nameController.clear();
      phoneController.clear();
      locationController.clear();
      descriptionController.clear();
      selectedViolation = violations.first;
    });

    HapticFeedback.mediumImpact();

    await showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Report Submitted'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.3, end: 1.0),
                duration: const Duration(milliseconds: 800),
                curve: Curves.elasticOut,
                builder: (context, scale, child) => Opacity(
                  opacity: scale.clamp(0.0, 1.0),
                  child: Transform.scale(scale: scale, child: child),
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: green,
                  size: 54,
                ),
              ),
              const SizedBox(height: 10),
              Text('Report ID: $id'),
              const SizedBox(height: 6),
              const Text(
                'The Local Body can now review your report.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(context),
            child: const Text('View My Reports'),
          ),
        ],
      ),
    );

    if (mounted) changeTab(2);
  }

  // ---------------------------------------------------------------------------
  // REPORT HISTORY
  // ---------------------------------------------------------------------------

  Widget historyPage() {
    return ListView(
      physics: iosPhysics,
      padding: const EdgeInsets.all(16),
      children: stagger([
        const Text(
          'My Reports',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 15),

        for (final r in reports)
          reportTile(r['title']!, r['id']!, r['status']!),
      ]),
    );
  }

  Widget reportTile(String title, String id, String status) {
    final color = statusColor(status);

    return tile(
      icon: Icons.report_outlined,
      title: title,
      subtitle: 'Report ID: $id',
      margin: const EdgeInsets.only(bottom: 12),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          status,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // PROFILE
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
              radius: 42,
              backgroundColor: lightGreen,
              child: Icon(Icons.person, size: 45, color: green),
            ),
          ),
        ),

        const SizedBox(height: 15),

        const Center(
          child: Text(
            'Public Reporter',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),

        const SizedBox(height: 25),

        profileTile(Icons.person_outline, 'Personal Information'),
        profileTile(Icons.phone_outlined, 'Contact Details'),
        profileTile(Icons.lock_outline, 'Change Password'),
        profileTile(Icons.help_outline, 'Help & Support'),
        profileTile(Icons.logout, 'Back to Login', onTap: confirmExit),
      ]),
    );
  }

  Widget profileTile(IconData icon, String title, {VoidCallback? onTap}) {
    return tile(
      icon: icon,
      title: title,
      circleIcon: false,
      chevron: true,
      onTap: onTap ?? () {},
    );
  }

  // Confirmation, then return to the login page
  Future<void> confirmExit() async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Back to Login'),
        content: const Text('Do you want to return to the login page?'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    HapticFeedback.mediumImpact();

    if (Navigator.canPop(context)) {
      // opened from the login page: just slide back down
      Navigator.pop(context);
    } else {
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

// Full-width green button with the press animation
class _PrimaryButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PrimaryButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  static const Color green = Color(0xFF267A45);

  @override
  Widget build(BuildContext context) {
    return _Pressable(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: green,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: green.withOpacity(0.3),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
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

// Submit button: morphs into a spinner while submitting
class _SubmitButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onTap;

  const _SubmitButton({required this.isLoading, required this.onTap});

  static const Color green = Color(0xFF267A45);

  @override
  Widget build(BuildContext context) {
    return _Pressable(
      onTap: isLoading ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        width: double.infinity,
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: green,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: green.withOpacity(0.3),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: isLoading
              ? const SizedBox(
                  key: ValueKey('loading'),
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  'Submit Report',
                  key: ValueKey('text'),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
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
