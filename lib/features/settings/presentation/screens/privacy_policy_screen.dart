import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/legal_urls.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  Future<void> _openWebPolicy(BuildContext context) async {
    final uri = Uri.parse(LegalUrls.privacyPolicyUrl);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open the privacy policy web page.'),
          ),
        );
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open the privacy policy web page.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Privacy Policy'),
        actions: [
          TextButton.icon(
            onPressed: () => _openWebPolicy(context),
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: const Text('Open Web'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      elevation: 0,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Privacy Policy for Nizaaam',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Last updated: December 22, 2026',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Nizaaam is a business-to-business (B2B) retail, inventory, '
                              'POS, repair workshop, and multi-branch management platform. '
                              'When shop owners or authorized staff enter customer, repair, '
                              'trade-in, or supplier data, the business acts as the Data '
                              'Controller and Nizaaam acts solely as a Data Processor storing '
                              'and syncing that data to provide the service.',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const _PolicySection(
                      icon: Icons.badge_outlined,
                      title: '1. Information We Collect',
                      bullets: [
                        'Account & Profile: full name, email address, phone number, role, branch assignments, and Google OAuth basic profile if you sign in with Google.',
                        'Business & Branches: shop name, business type, plan status, branch addresses, receipt logo/terms, and staff invitation emails.',
                        'POS & Customer Ledger: customer names, phone numbers, optional email, credit limits, invoices, payments, settlements, and returns.',
                        'Repair Workshop: customer contact info, device brand/model/IMEI, fault description, warranty notes, costs, and optional pre-repair inspection photos.',
                        'Second-Hand Buy-In: seller name, National ID/CNIC number, phone, address, optional ID card and seller photos, IMEI details, and legal ownership declaration.',
                        'Suppliers, Inventory & Mobile Services: supplier contacts, product catalogs, barcodes/SKUs, purchase orders, mobile service transaction references, and optional expense receipt photos.',
                      ],
                    ),
                    const _PolicySection(
                      icon: Icons.block_rounded,
                      title: '2. Information We Do Not Collect',
                      bullets: [
                        'No GPS or background location tracking.',
                        'No access to your Contacts, SMS, Call Logs, or Microphone.',
                        'No Advertising IDs and no third-party advertisements.',
                        'No credit/debit card numbers or bank login credentials.',
                        'We never sell, rent, or trade your personal or business data.',
                      ],
                    ),
                    const _PolicySection(
                      icon: Icons.security_rounded,
                      title: '3. Device Permissions',
                      bullets: [
                        'Internet (INTERNET): required for sign-in, cloud sync, Google Sign-In, and optional local LAN thermal receipt printing.',
                        'Camera (CAMERA): used only on-demand when scanning barcodes/IMEIs or capturing repair/document photos.',
                        'System Photo & File Picker: grants access only to the specific images or CSV files you explicitly select.',
                      ],
                    ),
                    const _PolicySection(
                      icon: Icons.cloud_sync_outlined,
                      title: '4. Offline Storage & Third-Party Services',
                      bullets: [
                        'On-Device Storage: an internal SQLite database and app preferences cache records so your shop can operate offline.',
                        'Supabase: hosts authentication, encrypted PostgreSQL databases, Row-Level Security (RLS), private cloud object storage (repair photos and expense receipts), and staff invitation services.',
                        'Google LLC: used only when you choose Sign in with Google and for typography fonts.',
                        'User-Initiated Sharing: receipts, khata reminders, or reports are shared via WhatsApp, email, or printers only when you tap to share or print.',
                      ],
                    ),
                    const _PolicySection(
                      icon: Icons.lock_outline_rounded,
                      title: '5. Security Controls',
                      bullets: [
                        'All network traffic with cloud servers uses HTTPS/TLS encryption.',
                        'Strict multi-tenant Row-Level Security (RLS) isolates each shop workspace.',
                        'Role-Based Access Control (RBAC) restricts staff access by branch and permission.',
                        'Private storage buckets with signed URLs protect uploaded repair photos and expense receipts.',
                      ],
                    ),
                    const _PolicySection(
                      icon: Icons.delete_outline_rounded,
                      title: '6. Account & Data Deletion',
                      bullets: [
                        'In-App: open Account & Settings -> Privacy & Account -> Delete Account and follow the confirmation prompt.',
                        'Owners with other active staff accounts must deactivate or transfer staff accounts before deleting the owner account.',
                        'Solo shop deletion permanently disables login, scrubs personal profile data (name, email, phone, PIN), and suspends the shop workspace.',
                        'Web Request: visit ${LegalUrls.accountDeletionUrl} for full deletion instructions.',
                      ],
                    ),
                    const _PolicySection(
                      icon: Icons.people_outline_rounded,
                      title: '7. Children\'s Privacy',
                      bullets: [
                        'Nizaaam is intended strictly for business owners and authorized staff aged 18 and older.',
                        'We do not knowingly collect personal information from children.',
                      ],
                    ),
                    const SizedBox(height: 12),
                    Card(
                      elevation: 0,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Full Web Version',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              LegalUrls.privacyPolicyUrl,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.primary),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: () => _openWebPolicy(context),
                              icon: const Icon(Icons.open_in_new_rounded),
                              label: const Text('Open Privacy Policy in Browser'),
                            ),
                          ],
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
    );
  }
}

class _PolicySection extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<String> bullets;

  const _PolicySection({
    required this.icon,
    required this.title,
    required this.bullets,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    foregroundColor: AppColors.primary,
                    child: Icon(icon, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (final bullet in bullets)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '• ',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Expanded(child: Text(bullet)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

