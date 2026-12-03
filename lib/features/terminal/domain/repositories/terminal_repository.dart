import '../entities/terminal_transaction_entity.dart';
import '../entities/terminal_transaction_result.dart';

abstract class TerminalRepository {
  Future<TerminalTransactionResult> executeTerminalAction(
    TerminalTransactionEntity transaction,
  );
}
