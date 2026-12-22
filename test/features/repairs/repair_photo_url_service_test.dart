import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobileshop_saas/features/repairs/data/services/repair_photo_url_service.dart';

void main() {
  group('RepairPhotoUrlService.extractStorageObjectPath', () {
    test('returns raw private storage object path as-is', () {
      expect(
        RepairPhotoUrlService.extractStorageObjectPath(
          'tenant-1/ticket-1/photo.jpg',
        ),
        equals('tenant-1/ticket-1/photo.jpg'),
      );
    });

    test('extracts object path from legacy public URL', () {
      expect(
        RepairPhotoUrlService.extractStorageObjectPath(
          'https://abc.supabase.co/storage/v1/object/public/repair-photos/tenant-1/ticket-1/photo.jpg',
        ),
        equals('tenant-1/ticket-1/photo.jpg'),
      );
    });

    test('extracts object path from signed URL ignoring query token', () {
      expect(
        RepairPhotoUrlService.extractStorageObjectPath(
          'https://abc.supabase.co/storage/v1/object/sign/repair-photos/tenant-1/ticket-1/photo.jpg?token=xyz',
        ),
        equals('tenant-1/ticket-1/photo.jpg'),
      );
    });

    test('returns null for Android local filesystem path', () {
      expect(
        RepairPhotoUrlService.extractStorageObjectPath(
          '/data/user/0/com.app/files/photo.jpg',
        ),
        isNull,
      );
    });

    test('returns null for Windows local filesystem path', () {
      expect(
        RepairPhotoUrlService.extractStorageObjectPath(
          r'C:\Users\Shop\Pictures\photo.jpg',
        ),
        isNull,
      );
    });

    test('returns null for transient web-photo key', () {
      expect(
        RepairPhotoUrlService.extractStorageObjectPath('web-photo:123'),
        isNull,
      );
    });
  });

  group('RepairPhotoUrlService.isUploadedReference', () {
    test('identifies remote storage references vs local paths', () {
      expect(
        RepairPhotoUrlService.isUploadedReference(
          'tenant-1/ticket-1/photo.jpg',
        ),
        isTrue,
      );
      expect(
        RepairPhotoUrlService.isUploadedReference(
          'https://abc.supabase.co/storage/v1/object/public/repair-photos/tenant-1/ticket-1/photo.jpg',
        ),
        isTrue,
      );
      expect(
        RepairPhotoUrlService.isUploadedReference(
          'https://abc.supabase.co/storage/v1/object/sign/repair-photos/tenant-1/ticket-1/photo.jpg?token=xyz',
        ),
        isTrue,
      );
      expect(
        RepairPhotoUrlService.isUploadedReference(
          '/data/user/0/com.app/files/photo.jpg',
        ),
        isFalse,
      );
      expect(
        RepairPhotoUrlService.isUploadedReference(
          r'C:\Users\Shop\Pictures\photo.jpg',
        ),
        isFalse,
      );
      expect(
        RepairPhotoUrlService.isUploadedReference('web-photo:123'),
        isFalse,
      );
    });
  });

  group('Private bucket hardening integrity', () {
    test('migration sets repair-photos bucket private with RLS policies', () {
      final migration = File(
        'supabase/migrations/20261222000100_repair_photos_private_bucket.sql',
      );
      expect(migration.existsSync(), isTrue);

      final content = migration.readAsStringSync();
      expect(content, contains("('repair-photos', 'repair-photos', false)"));
      expect(content, contains('public = false'));
      expect(content, contains('repair_photos_tenant_read'));
      expect(content, contains('repair_photos_tenant_insert'));
      expect(content, contains('repair_photos_tenant_update'));
      expect(content, contains('repair_photos_tenant_delete'));
    });

    test('repair_repository no longer calls getPublicUrl', () {
      final repo = File(
        'lib/features/repairs/data/repositories/repair_repository.dart',
      );
      expect(repo.existsSync(), isTrue);

      final content = repo.readAsStringSync();
      expect(content, isNot(contains('getPublicUrl')));
    });
  });
}

