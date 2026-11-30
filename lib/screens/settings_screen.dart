import 'package:flutter/material.dart';

import '../main.dart'; // ഗ്ലോബൽ currentAdminIndex ലഭിക്കുന്നതിനായുള്ള ഇംപോർട്ട്
import '../services/app_updater.dart';
import '../widgets/premium_ui.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
// ============================================================
// COLORS
// ============================================================

  static const Color bgColor = Color(0xFFF5FAFC);
  static const Color cardColor = Color(0xFFFFFFFF);
  static const Color fieldColor = Color(0xFFF5FAFC);
  static const Color borderColor = Color(0xFFD8EAF0);

  static const Color cyan = Color(0xFF08AEBB);
  static const Color white = Color(0xFF10233F);
  static const Color muted = Color(0xFF607589);

  final TextEditingController instituteController =
      TextEditingController(text: 'MARKAZ SANABILUL ULOOM');

  final TextEditingController subtitleController =
      TextEditingController(text: 'Book Billing Software');

  final TextEditingController adminController =
      TextEditingController(text: 'Admin');

  final TextEditingController phoneController = TextEditingController();
  final TextEditingController addressController = TextEditingController();

  bool lowStockNotification = true;
  bool invoiceNotification = true;
  bool firebaseStatus = true;

  AppUpdateInfo? _updateInfo;
  bool _checkingUpdate = false;
  bool _installingUpdate = false;
  double _downloadProgress = 0;
  String? _updateError;

  @override
  void initState() {
    super.initState();
    _checkForUpdates();
  }

  Future<void> _checkForUpdates() async {
    if (_checkingUpdate) return;
    setState(() {
      _checkingUpdate = true;
      _updateError = null;
    });
    try {
      final info = await AppUpdater.checkForUpdate();
      if (!mounted) return;
      setState(() => _updateInfo = info);
    } catch (error) {
      if (!mounted) return;
      setState(() => _updateError = error.toString());
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  Future<void> _installUpdate() async {
    final info = _updateInfo;
    if (info == null || !info.updateAvailable || _installingUpdate) return;
    setState(() {
      _installingUpdate = true;
      _downloadProgress = 0;
      _updateError = null;
    });
    try {
      await AppUpdater.downloadAndInstall(
        info,
        onProgress: (value) {
          if (mounted) setState(() => _downloadProgress = value);
        },
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _installingUpdate = false;
          _updateError = error.toString();
        });
      }
    }
  }

  @override
  void dispose() {
    instituteController.dispose();
    subtitleController.dispose();
    adminController.dispose();
    phoneController.dispose();
    addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
// മാസ്റ്റർ ലേഔട്ടിന്റെ വലതുവശത്തേക്ക് ഫിറ്റ് ആകാൻ ബോഡി ഭാഗം മാത്രം ലോഡ് ചെയ്യുന്നു
        child: PremiumPageEntry(
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(
                      MediaQuery.sizeOf(context).width < 600 ? 14 : 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 14,
                        runSpacing: 8,
                        children: [
                          const Text(
                            'Settings',
                            style: TextStyle(
                              color: white,
                              fontSize: 36,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: cyan.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: cyan.withValues(alpha: 0.16),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.tune_rounded,
                                  color: cyan,
                                  size: 16,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Configuration',
                                  style: TextStyle(
                                    color: cyan,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Manage your application and institute settings',
                        style: TextStyle(
                          color: muted,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 28),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          if (constraints.maxWidth < 900) {
                            return Column(
                              children: [
                                _buildInstituteSettings(),
                                const SizedBox(height: 20),
                                _buildNotificationSettings(),
                              ],
                            );
                          }

                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 6,
                                child: _buildInstituteSettings(),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                flex: 4,
                                child: _buildNotificationSettings(),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      _buildApplicationInformation(),
                      const SizedBox(height: 20),
                      _buildOnlineUpdateCard(),
                      const SizedBox(height: 25),
                      Align(
                        alignment: Alignment.centerRight,
                        child: SizedBox(
                          width: 180,
                          height: 50,
                          child: ElevatedButton.icon(
                            onPressed: _saveSettings,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: cyan,
                              foregroundColor: const Color(0xFF00131F),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(Icons.save_rounded),
                            label: const Text(
                              'Save Settings',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        compact ? 12 : 24,
        compact ? 12 : 20,
        compact ? 12 : 24,
        0,
      ),
      child: PremiumGlassCard(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 22,
          vertical: 12,
        ),
        child: PremiumPageHeader(
          title: 'Settings',
          subtitle: 'Manage application preferences and configuration',
          icon: Icons.settings_rounded,
        ),
      ),
    );
  }
  Widget _buildInstituteSettings() {
    return _settingsCard(
      icon: Icons.business_rounded,
      title: 'Institute Information',
      subtitle: 'Manage your organisation details',
      child: Column(
        children: [
          _buildTextField(
            controller: instituteController,
            label: 'Institute Name',
            icon: Icons.business_rounded,
          ),
          const SizedBox(height: 15),
          _buildTextField(
            controller: subtitleController,
            label: 'Software Title',
            icon: Icons.menu_book_rounded,
          ),
          const SizedBox(height: 15),
          _buildTextField(
            controller: adminController,
            label: 'Administrator Name',
            icon: Icons.person_rounded,
          ),
          const SizedBox(height: 15),
          _buildTextField(
            controller: phoneController,
            label: 'Phone Number',
            icon: Icons.phone_rounded,
          ),
          const SizedBox(height: 15),
          _buildTextField(
            controller: addressController,
            label: 'Address',
            icon: Icons.location_on_rounded,
            maxLines: 3,
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationSettings() {
    return _settingsCard(
      icon: Icons.notifications_active_rounded,
      title: 'Notifications',
      subtitle: 'Control system notifications',
      child: Column(
        children: [
          _buildSwitchTile(
            icon: Icons.inventory_2_rounded,
            title: 'Low Stock Alerts',
            subtitle: 'Notify when book stock is low',
            value: lowStockNotification,
            onChanged: (value) {
              setState(() {
                lowStockNotification = value;
              });
            },
          ),
          const Divider(color: borderColor),
          _buildSwitchTile(
            icon: Icons.receipt_long_rounded,
            title: 'Invoice Notifications',
            subtitle: 'Show notification after billing',
            value: invoiceNotification,
            onChanged: (value) {
              setState(() {
                invoiceNotification = value;
              });
            },
          ),
          const Divider(color: borderColor),
          _buildSwitchTile(
            icon: Icons.cloud_done_outlined,
            title: 'Firebase Status',
            subtitle: 'Display Firebase connection status',
            value: firebaseStatus,
            onChanged: (value) {
              setState(() {
                firebaseStatus = value;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildOnlineUpdateCard() {
    final info = _updateInfo;
    final available = info?.updateAvailable ?? false;
    String status;
    if (_installingUpdate) {
      status = 'Downloading update... ${(100 * _downloadProgress).toStringAsFixed(0)}%';
    } else if (_checkingUpdate) {
      status = 'Checking GitHub for updates...';
    } else if (_updateError != null) {
      status = 'Could not check updates';
    } else if (available) {
      status = 'New version ${info!.latestVersion} is available';
    } else {
      status = 'You are using the latest version';
    }

    return _settingsCard(
      icon: Icons.system_update_alt_rounded,
      title: 'Online App Update',
      subtitle: 'Check and install free updates from GitHub',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                available ? Icons.new_releases_rounded : Icons.cloud_done_rounded,
                color: available ? const Color(0xFF00A76F) : cyan,
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  status,
                  style: const TextStyle(
                    color: white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (_installingUpdate) ...[
            const SizedBox(height: 14),
            LinearProgressIndicator(value: _downloadProgress, color: cyan),
            const SizedBox(height: 8),
            const Text(
              'The app will close and reopen after the update is downloaded.',
              style: TextStyle(color: muted, fontSize: 12),
            ),
          ],
          if (available && (info?.releaseNotes.trim().isNotEmpty ?? false)) ...[
            const SizedBox(height: 12),
            Text(
              info!.releaseNotes,
              maxLines: 5,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: muted, fontSize: 12),
            ),
          ],
          if (_updateError != null) ...[
            const SizedBox(height: 10),
            Text(
              _updateError!,
              style: const TextStyle(color: Colors.redAccent, fontSize: 12),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: _checkingUpdate || _installingUpdate
                    ? null
                    : _checkForUpdates,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Check for Updates'),
              ),
              if (available)
                ElevatedButton.icon(
                  onPressed: _checkingUpdate || _installingUpdate
                      ? null
                      : _installUpdate,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: cyan,
                    foregroundColor: const Color(0xFF00131F),
                  ),
                  icon: const Icon(Icons.download_rounded),
                  label: const Text('Download & Install'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildApplicationInformation() {
    return _settingsCard(
      icon: Icons.info_outline_rounded,
      title: 'Application Information',
      subtitle: 'Software and system details',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final items = [
            _informationItem(
              icon: Icons.apps_rounded,
              title: 'Application',
              value: 'Markaz Sanabilul Uloom',
            ),
            _informationItem(
              icon: Icons.menu_book_rounded,
              title: 'Software',
              value: 'Book Billing Software',
            ),
            _informationItem(
              icon: Icons.desktop_windows_rounded,
              title: 'Platform',
              value: 'Windows',
            ),
            _informationItem(
              icon: Icons.verified_rounded,
              title: 'Version',
              value: AppUpdater.currentVersion,
            ),
          ];

          if (constraints.maxWidth < 800) {
            return Column(
              children: items
                  .map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: item,
                    ),
                  )
                  .toList(),
            );
          }

          return Row(
            children: [
              Expanded(child: items[0]),
              _verticalDivider(),
              Expanded(child: items[1]),
              _verticalDivider(),
              Expanded(child: items[2]),
              _verticalDivider(),
              Expanded(child: items[3]),
            ],
          );
        },
      ),
    );
  }

  Widget _settingsCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return PremiumGlassCard(
      padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 14 : 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: cyan.withAlpha(33),
                ),
                child: Icon(
                  icon,
                  color: cyan,
                  size: 25,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(color: borderColor),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(color: white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: muted),
        prefixIcon: Icon(
          icon,
          color: muted,
        ),
        filled: true,
        fillColor: fieldColor,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: borderColor,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: cyan,
          ),
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: cyan.withAlpha(25),
            ),
            child: Icon(
              icon,
              color: cyan,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: cyan,
          ),
        ],
      ),
    );
  }

  Widget _informationItem({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: cyan.withAlpha(30),
          ),
          child: Icon(
            icon,
            color: cyan,
            size: 23,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: muted,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: white,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 1,
      height: 60,
      margin: const EdgeInsets.symmetric(horizontal: 15),
      color: borderColor,
    );
  }

  void _saveSettings() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: Color(0xFF00A76F),
        content: Row(
          children: [
            Icon(
              Icons.check_circle_rounded,
              color: Colors.white,
            ),
            SizedBox(width: 10),
            Text(
              'Settings saved successfully',
              style: TextStyle(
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
