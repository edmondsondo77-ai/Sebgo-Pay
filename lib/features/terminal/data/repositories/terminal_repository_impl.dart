import '../../domain/entities/terminal_transaction_entity.dart';
import '../../domain/entities/terminal_transaction_result.dart';
import '../../domain/repositories/terminal_repository.dart';
import '../datasources/terminal_remote_datasource.dart';
import '../models/terminal_transaction_model.dart';

class TerminalRepositoryImpl implements TerminalRepository {
  final TerminalRemoteDataSource _remoteDataSource;

  TerminalRepositoryImpl(this._remoteDataSource);

  @override
  Future<TerminalTransactionResult> executeTerminalAction(
    TerminalTransactionEntity transaction,
  ) async {
    final model = TerminalTransactionModel.fromEntity(transaction);

    final response = await _remoteDataSource.executeTerminalAction(
      payload: model.toFunctionPayload(),
    );

    return TerminalTransactionModel.fromFunctionResponse(response);
  }
}
