/// Base domain exception for WhatsMyBudget.
sealed class AppException implements Exception {
  const AppException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}

/// Raised when user input or domain invariants fail validation.
final class ValidationException extends AppException {
  const ValidationException(super.message, [super.cause]);
}

/// Raised when attempting to pay a recurring bill twice for the same period.
final class DuplicateBillPaymentException extends AppException {
  const DuplicateBillPaymentException([
    super.message = 'This bill has already been paid for the current period.',
    super.cause,
  ]);
}

/// Raised when a requested record does not exist.
final class NotFoundException extends AppException {
  const NotFoundException(super.message, [super.cause]);
}

/// Raised when an unexpected local database failure occurs.
final class LocalDatabaseException extends AppException {
  const LocalDatabaseException(super.message, [super.cause]);
}
