import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobileshop_saas/core/constants/legal_urls.dart';
import 'package:mobileshop_saas/features/settings/presentation/screens/privacy_policy_screen.dart';

void main() {
  group('Legal URLs & Account Deletion Backend Integrity', () {
    test('LegalUrls points to live Nizaam website privacy policy', () {
      expect(
        LegalUrls.privacyPolicyUrl,
        equals('https://nizaam-website.vercel.app/privacy-policy'),
      );
      expect(
        LegalUrls.accountDeletionUrl,
        equals(
          'https://nizaam-website.vercel.app/privacy-policy#account-deletion',
        ),
      );
    });

    test('self-service account deletion migration defines RPC and audit table', () {
      final migration = File(
        'supabase/migrations/20261222000200_self_service_account_deletion.sql',
      );
      expect(migration.existsSync(), isTrue);

      final content = migration.readAsStringSync();
      expect(content, contains('public.account_deletion_requests'));
      expect(content, contains('public.delete_my_account'));
      expect(
        content,
        contains(
          'Shop owner account delete karne se pehle doosre active staff accounts deactivate karein ya ownership transfer karein.',
        ),
      );
      expect(content, contains("full_name = 'Deleted User'"));
      expect(content, contains('grant execute on function public.delete_my_account(text)'));
      expect(content, contains('to authenticated, service_role'));
    });

    test('delete-account edge function calls RPC with deleteUser and ban fallback', () {
      final fn = File('supabase/functions/delete-account/index.ts');
      expect(fn.existsSync(), isTrue);

      final content = fn.readAsStringSync();
      expect(content, contains("caller.rpc(\n      'delete_my_account'"));
      expect(content, contains('service.auth.admin.deleteUser(userId)'));
      expect(content, contains('service.auth.admin.updateUserById(userId'));
      expect(content, contains("ban_duration: '876000h'"));
      expect(content, contains('anonymized_and_banned'));
    });
  });

  group('PrivacyPolicyScreen widget', () {
    testWidgets('renders key sections and Open Web action', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: PrivacyPolicyScreen()),
      );

      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Open Web'), findsOneWidget);
      expect(find.text('Privacy Policy for Nizaaam'), findsOneWidget);
      expect(find.text('1. Information We Collect'), findsOneWidget);
      expect(find.text('2. Information We Do Not Collect'), findsOneWidget);
      expect(find.text('3. Device Permissions'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Open Privacy Policy in Browser'),
        400,
      );
      expect(find.text('6. Account & Data Deletion'), findsOneWidget);
      expect(find.text('Open Privacy Policy in Browser'), findsOneWidget);
    });
  });
}

