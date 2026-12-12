import 'package:flutter/foundation.dart';

import 'package:sebgo_pay/features/admin/domain/entities/merchant_application.dart';
import 'package:sebgo_pay/features/admin/domain/usecases/list_merchant_applications_usecase.dart';
import 'package:sebgo_pay/features/admin/domain/usecases/review_merchant_application_usecase.dart';

class AdminController extends ChangeNotifier {
  static const int pageSize = 20;

  final ListMerchantApplicationsUseCase listApplicationsUseCase;
  final ReviewMerchantApplicationUseCase reviewApplicationUseCase;

  AdminController({
    required this.listApplicationsUseCase,
    required this.reviewApplicationUseCase,
  });

  List<MerchantApplication> _applications = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;
  String? _loadMoreErrorMessage;
  String? _selectedStatus;
  int _offset = 0;
  int _requestVersion = 0;
  bool _isDisposed = false;
  final Set<String> _reviewingRequestIds = <String>{};

  void _notifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  String? get selectedStatus => _selectedStatus;

  List<MerchantApplication> get applications =>
      List.unmodifiable(_applications);

  bool get isLoading => _isLoading;

  bool get isLoadingMore => _isLoadingMore;

  bool get hasMore => _hasMore;

  int get offset => _offset;

  String? get errorMessage => _errorMessage;

  String? get loadMoreErrorMessage => _loadMoreErrorMessage;

  bool isReviewing(String requestId) =>
      _reviewingRequestIds.contains(requestId);

  List<MerchantApplication> _withoutDuplicates(
    Iterable<MerchantApplication> incoming,
    Set<String> existingIds,
  ) {
    final result = <MerchantApplication>[];

    for (final application in incoming) {
      if (existingIds.add(application.requestId)) {
        result.add(application);
      }
    }

    return result;
  }

  Future<void> loadApplications({
    String? status,
    bool preserveStatus = false,
  }) async {
    if (_isDisposed) return;

    if (!preserveStatus) {
      _selectedStatus = status;
    }

    final version = ++_requestVersion;

    _isLoading = true;
    _isLoadingMore = false;
    _hasMore = true;
    _offset = 0;
    _errorMessage = null;
    _loadMoreErrorMessage = null;
    _notifyListeners();

    try {
      final page = await listApplicationsUseCase(
        status: _selectedStatus,
        limit: pageSize,
        offset: 0,
      );

      if (_isDisposed || version != _requestVersion) return;

      final ids = <String>{};
      _applications = _withoutDuplicates(page, ids);
      _offset = page.length;
      _hasMore = page.length == pageSize;
    } catch (_) {
      if (_isDisposed || version != _requestVersion) return;
      _errorMessage = 'Impossible de charger les demandes marchands.';
    } finally {
      if (!_isDisposed && version == _requestVersion) {
        _isLoading = false;
        _notifyListeners();
      }
    }
  }

  Future<void> filterApplications(String? status) {
    return loadApplications(status: status);
  }

  Future<void> loadMoreApplications() async {
    if (_isDisposed || _isLoading || _isLoadingMore || !_hasMore) return;

    final version = _requestVersion;
    final requestedOffset = _offset;

    _isLoadingMore = true;
    _loadMoreErrorMessage = null;
    _notifyListeners();

    try {
      final page = await listApplicationsUseCase(
        status: _selectedStatus,
        limit: pageSize,
        offset: requestedOffset,
      );

      if (_isDisposed || version != _requestVersion) return;

      final ids = _applications.map((item) => item.requestId).toSet();
      final newApplications = _withoutDuplicates(page, ids);

      _applications = [..._applications, ...newApplications];
      _offset = requestedOffset + page.length;
      _hasMore = page.length == pageSize;
    } catch (_) {
      if (_isDisposed || version != _requestVersion) return;
      _loadMoreErrorMessage =
          'Impossible de charger les demandes supplémentaires.';
    } finally {
      if (!_isDisposed && version == _requestVersion) {
        _isLoadingMore = false;
        _notifyListeners();
      }
    }
  }

  Future<bool> reviewApplication({
    required String requestId,
    required String decision,
    String? rejectionReason,
  }) async {
    if (_isDisposed || _reviewingRequestIds.contains(requestId)) {
      return false;
    }

    _reviewingRequestIds.add(requestId);
    _errorMessage = null;
    _notifyListeners();

    try {
      await reviewApplicationUseCase(
        requestId: requestId,
        decision: decision,
        rejectionReason: rejectionReason,
      );

      if (_isDisposed) return false;

      await loadApplications(preserveStatus: true);
      return true;
    } catch (_) {
      if (_isDisposed) return false;
      _errorMessage = 'La d\u00e9cision administrative a \u00e9chou\u00e9.';
      _notifyListeners();
      return false;
    } finally {
      _reviewingRequestIds.remove(requestId);
      _notifyListeners();
    }
  }
}
