import 'package:flutter/widgets.dart';

import '../../features/auth/domain/auth_failure.dart';
import '../../l10n/app_localizations.dart';
import 'l10n_extension.dart';

/// Categories of network and synchronization errors.
enum NetworkErrorType {
  noInternet,
  timeout,
  serverUnavailable,
  syncFailed,
  offlineActionBlocked,
  generic,
}

/// Categories of CSV import errors and row validation states.
enum CsvErrorType {
  missingColumns,
  emptyFile,
  unsupportedFormat,
  readFailed,
  importFailed,
  invalidAmountRow,
  invalidDateRow,
  possibleDuplicateRow,
}

/// Categories of OCR receipt scanner errors and draft warnings.
enum OcrErrorType {
  scanFailed,
  unreadableReceipt,
  cameraPermissionDenied,
  lowConfidence,
  noTextDetected,
}

/// Categories of AI assistant errors and guardrail notices.
enum AiErrorType {
  unavailable,
  rateLimited,
  responseFailed,
  offline,
  emptyPrompt,
  actionBlocked,
}

/// Categories of transfer validation errors.
enum TransferErrorType { missingSource, sameAccount, insufficientBalance }

/// Maps domain error codes and states to localized Arabic/English strings
/// from [AppLocalizations].
final class LocalizedErrorMapper {
  LocalizedErrorMapper._();

  /// Returns a localized user-facing message for an [AuthFailureCode].
  static String fromAuthFailure(AppLocalizations l10n, AuthFailureCode code) {
    switch (code) {
      case AuthFailureCode.invalidCredentials:
        return l10n.authInvalidCredentials;
      case AuthFailureCode.emailAlreadyInUse:
        return l10n.authEmailAlreadyInUse;
      case AuthFailureCode.emailNotConfirmed:
        return l10n.authEmailNotConfirmed;
      case AuthFailureCode.weakPassword:
        return l10n.authWeakPassword;
      case AuthFailureCode.invalidEmail:
        return l10n.authInvalidEmail;
      case AuthFailureCode.invalidOtp:
        return l10n.authInvalidOtp;
      case AuthFailureCode.rateLimited:
        return l10n.authRateLimited;
      case AuthFailureCode.networkError:
        return l10n.authNetworkError;
      case AuthFailureCode.oauthCancelled:
        return l10n.authErrorOauthCancelled;
      case AuthFailureCode.providerError:
        return l10n.authErrorProvider;
      case AuthFailureCode.notConfigured:
        return l10n.authNotConfigured;
      case AuthFailureCode.unknown:
        return l10n.authUnknownError;
    }
  }

  /// Returns a localized message for [NetworkErrorType].
  static String fromNetworkError(AppLocalizations l10n, NetworkErrorType type) {
    switch (type) {
      case NetworkErrorType.noInternet:
        return l10n.noInternetConnection;
      case NetworkErrorType.timeout:
        return l10n.connectionTimedOut;
      case NetworkErrorType.serverUnavailable:
        return l10n.serverUnavailable;
      case NetworkErrorType.syncFailed:
        return l10n.syncFailedError;
      case NetworkErrorType.offlineActionBlocked:
        return l10n.offlineActionBlocked;
      case NetworkErrorType.generic:
        return l10n.networkErrorMessage;
    }
  }

  /// Returns a localized message for [CsvErrorType].
  static String fromCsvError(AppLocalizations l10n, CsvErrorType type) {
    switch (type) {
      case CsvErrorType.missingColumns:
        return l10n.csvMissingColumnsError;
      case CsvErrorType.emptyFile:
        return l10n.csvEmptyFileError;
      case CsvErrorType.unsupportedFormat:
        return l10n.csvUnsupportedFormatError;
      case CsvErrorType.readFailed:
        return l10n.csvReadFailedError;
      case CsvErrorType.importFailed:
        return l10n.csvImportFailedError;
      case CsvErrorType.invalidAmountRow:
        return l10n.csvInvalidAmountRow;
      case CsvErrorType.invalidDateRow:
        return l10n.csvInvalidDateRow;
      case CsvErrorType.possibleDuplicateRow:
        return l10n.csvPossibleDuplicateRow;
    }
  }

  /// Returns a localized message for [OcrErrorType].
  static String fromOcrError(AppLocalizations l10n, OcrErrorType type) {
    switch (type) {
      case OcrErrorType.scanFailed:
        return l10n.ocrScanFailedError;
      case OcrErrorType.unreadableReceipt:
        return l10n.ocrUnreadableReceiptError;
      case OcrErrorType.cameraPermissionDenied:
        return l10n.ocrCameraPermissionDenied;
      case OcrErrorType.lowConfidence:
        return l10n.ocrLowConfidenceWarning;
      case OcrErrorType.noTextDetected:
        return l10n.ocrNoTextDetected;
    }
  }

  /// Returns a localized message for [AiErrorType].
  static String fromAiError(AppLocalizations l10n, AiErrorType type) {
    switch (type) {
      case AiErrorType.unavailable:
        return l10n.aiUnavailableError;
      case AiErrorType.rateLimited:
        return l10n.aiRateLimitedError;
      case AiErrorType.responseFailed:
        return l10n.aiResponseFailedError;
      case AiErrorType.offline:
        return l10n.aiOfflineNotice;
      case AiErrorType.emptyPrompt:
        return l10n.aiEmptyPromptError;
      case AiErrorType.actionBlocked:
        return l10n.aiActionBlockedGuardrail;
    }
  }

  /// Returns a localized message for [TransferErrorType].
  static String fromTransferError(
    AppLocalizations l10n,
    TransferErrorType type,
  ) {
    switch (type) {
      case TransferErrorType.missingSource:
        return l10n.transferSelectSourceError;
      case TransferErrorType.sameAccount:
        return l10n.transferSameAccountError;
      case TransferErrorType.insufficientBalance:
        return l10n.transferInsufficientBalanceError;
    }
  }
}

/// Convenience [BuildContext] helpers for localized domain errors.
extension LocalizedErrorContextExtension on BuildContext {
  String authErrorText(AuthFailureCode code) =>
      LocalizedErrorMapper.fromAuthFailure(l10n, code);

  String networkErrorText(NetworkErrorType type) =>
      LocalizedErrorMapper.fromNetworkError(l10n, type);

  String csvErrorText(CsvErrorType type) =>
      LocalizedErrorMapper.fromCsvError(l10n, type);

  String ocrErrorText(OcrErrorType type) =>
      LocalizedErrorMapper.fromOcrError(l10n, type);

  String aiErrorText(AiErrorType type) =>
      LocalizedErrorMapper.fromAiError(l10n, type);

  String transferErrorText(TransferErrorType type) =>
      LocalizedErrorMapper.fromTransferError(l10n, type);
}
