import 'package:budget_ai/core/localization/localized_error_mapper.dart';
import 'package:budget_ai/features/auth/domain/auth_failure.dart';
import 'package:budget_ai/l10n/app_localizations_ar.dart';
import 'package:budget_ai/l10n/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ar = AppLocalizationsAr();
  final en = AppLocalizationsEn();

  group('LocalizedErrorMapper & New ARB Translations', () {
    test(
      'maps every AuthFailureCode to non-empty Arabic and English strings',
      () {
        for (final code in AuthFailureCode.values) {
          final msgAr = LocalizedErrorMapper.fromAuthFailure(ar, code);
          final msgEn = LocalizedErrorMapper.fromAuthFailure(en, code);

          expect(msgAr.trim(), isNotEmpty, reason: 'Missing AR for $code');
          expect(msgEn.trim(), isNotEmpty, reason: 'Missing EN for $code');
          expect(
            msgAr,
            isNot(equals(msgEn)),
            reason: 'AR/EN should differ for $code',
          );
        }
      },
    );

    test(
      'maps every NetworkErrorType to non-empty Arabic and English strings',
      () {
        for (final type in NetworkErrorType.values) {
          final msgAr = LocalizedErrorMapper.fromNetworkError(ar, type);
          final msgEn = LocalizedErrorMapper.fromNetworkError(en, type);

          expect(msgAr.trim(), isNotEmpty, reason: 'Missing AR for $type');
          expect(msgEn.trim(), isNotEmpty, reason: 'Missing EN for $type');
          expect(msgAr, isNot(equals(msgEn)));
        }
      },
    );

    test('maps every CsvErrorType to non-empty Arabic and English strings', () {
      for (final type in CsvErrorType.values) {
        final msgAr = LocalizedErrorMapper.fromCsvError(ar, type);
        final msgEn = LocalizedErrorMapper.fromCsvError(en, type);

        expect(msgAr.trim(), isNotEmpty, reason: 'Missing AR for $type');
        expect(msgEn.trim(), isNotEmpty, reason: 'Missing EN for $type');
        expect(msgAr, isNot(equals(msgEn)));
      }
    });

    test('maps every OcrErrorType to non-empty Arabic and English strings', () {
      for (final type in OcrErrorType.values) {
        final msgAr = LocalizedErrorMapper.fromOcrError(ar, type);
        final msgEn = LocalizedErrorMapper.fromOcrError(en, type);

        expect(msgAr.trim(), isNotEmpty, reason: 'Missing AR for $type');
        expect(msgEn.trim(), isNotEmpty, reason: 'Missing EN for $type');
        expect(msgAr, isNot(equals(msgEn)));
      }
    });

    test('maps every AiErrorType to non-empty Arabic and English strings', () {
      for (final type in AiErrorType.values) {
        final msgAr = LocalizedErrorMapper.fromAiError(ar, type);
        final msgEn = LocalizedErrorMapper.fromAiError(en, type);

        expect(msgAr.trim(), isNotEmpty, reason: 'Missing AR for $type');
        expect(msgEn.trim(), isNotEmpty, reason: 'Missing EN for $type');
        expect(msgAr, isNot(equals(msgEn)));
      }
    });

    test(
      'maps every TransferErrorType to non-empty Arabic and English strings',
      () {
        for (final type in TransferErrorType.values) {
          final msgAr = LocalizedErrorMapper.fromTransferError(ar, type);
          final msgEn = LocalizedErrorMapper.fromTransferError(en, type);

          expect(msgAr.trim(), isNotEmpty, reason: 'Missing AR for $type');
          expect(msgEn.trim(), isNotEmpty, reason: 'Missing EN for $type');
          expect(msgAr, isNot(equals(msgEn)));
        }
      },
    );

    test(
      'formats parameterized ARB messages cleanly in Arabic and English',
      () {
        expect(
          ar.resetPasswordSent('ahmed@budgetai.eg'),
          'تم إرسال رابط إعادة التعيين إلى ahmed@budgetai.eg',
        );
        expect(
          en.resetPasswordSent('ahmed@budgetai.eg'),
          'Password reset link sent to ahmed@budgetai.eg',
        );

        expect(ar.csvStepProgress(2, 3), 'الخطوة 2 من 3 · مطابقة الأعمدة');
        expect(en.csvStepProgress(2, 3), 'Step 2 of 3 · Map columns');

        expect(ar.csvImportRowsButton(138), 'استيراد 138 معاملة');
        expect(en.csvImportRowsButton(138), 'Import 138 rows');

        expect(ar.csvImportSuccess(138), 'تم استيراد 138 معاملة بنجاح');
        expect(
          en.csvImportSuccess(138),
          '138 transactions imported successfully',
        );

        expect(
          ar.unableToSaveError('رصيد غير كافٍ'),
          'تعذر حفظ المعاملة: رصيد غير كافٍ',
        );
        expect(
          en.unableToSaveError('Insufficient balance'),
          'Unable to save: Insufficient balance',
        );
      },
    );
  });
}
