import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/admin/domain/entities/merchant_application.dart';
import 'package:sebgo_pay/features/admin/presentation/controllers/admin_controller.dart';
import 'package:sebgo_pay/core/notifications/presentation/screens/staging_push_test_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  final AdminController controller;
  final Future<void> Function() onSignOut;
  final Future<void> Function()? onActivateStagingPushInstallation;
  final Future<void> Function()? onSendStagingPushTest;

  const AdminDashboardScreen({
    super.key,
    required this.controller,
    required this.onSignOut,
    this.onActivateStagingPushInstallation,
    this.onSendStagingPushTest,
  });

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _RejectReasonDialog extends StatefulWidget {
  const _RejectReasonDialog();

  @override
  State<_RejectReasonDialog> createState() => _RejectReasonDialogState();
}

class _RejectReasonDialogState extends State<_RejectReasonDialog> {
  late final TextEditingController _reasonController;

  @override
  void initState() {
    super.initState();
    _reasonController = TextEditingController();
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rejeter la demande'),
      content: TextField(
        controller: _reasonController,
        maxLines: 3,
        decoration: const InputDecoration(
          labelText: 'Motif du rejet',
          hintText: 'Expliquez le motif du rejet',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () {
            final value = _reasonController.text.trim();
            if (value.isNotEmpty) {
              Navigator.pop(context, value);
            }
          },
          child: const Text('Confirmer'),
        ),
      ],
    );
  }
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  @override
  void initState() {
    super.initState();
    widget.controller.loadApplications();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _review(
    MerchantApplication application,
    String decision, {
    String? reason,
  }) async {
    final success = await widget.controller.reviewApplication(
      requestId: application.requestId,
      decision: decision,
      rejectionReason: reason,
    );

    if (!mounted) return;

    final refreshError = widget.controller.errorMessage;

    final message =
        refreshError == 'Impossible de charger les demandes marchands.'
            ? 'Décision enregistrée, mais la liste n’a pas pu être actualisée.'
            : !success
                ? 'Le traitement de la demande a échoué.'
                : 'Demande traitée avec succès.';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Semantics(
          key: const ValueKey('admin-review-feedback'),
          label: message,
          liveRegion: true,
          child: Text(message),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _approve(MerchantApplication application) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Confirmer l'approbation"),
        content: Text(
          "Voulez-vous vraiment approuver la demande de "
          "${application.businessName} ?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text("Annuler"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text("Confirmer"),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await _review(application, "APPROVED");
  }

  Future<void> _reject(MerchantApplication application) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _RejectReasonDialog(),
    );

    if (reason == null || reason.trim().isEmpty) return;

    await _review(
      application,
      'REJECTED',
      reason: reason,
    );
  }

  Widget _applicationCard(MerchantApplication application) {
    final status = application.requestStatus.toUpperCase();
    final isPending = status == 'PENDING';
    final isReviewing = widget.controller.isReviewing(application.requestId);

    final Color statusColor;
    final Color statusBackground;

    switch (status) {
      case 'APPROVED':
        statusColor = Colors.green.shade800;
        statusBackground = Colors.green.shade50;
        break;
      case 'REJECTED':
        statusColor = Colors.red.shade800;
        statusBackground = Colors.red.shade50;
        break;
      default:
        statusColor = Colors.orange.shade900;
        statusBackground = Colors.orange.shade50;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    application.businessName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusBackground,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Statut : ${application.requestStatus}',
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.category_outlined,
                  size: 18,
                  color: Theme.of(context).colorScheme.secondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Type : ${application.businessType}'),
                ),
              ],
            ),
            if (application.registrationNumber != null) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.badge_outlined,
                    size: 18,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Enregistrement : ${application.registrationNumber}',
                    ),
                  ),
                ],
              ),
            ],
            if (application.businessDescription != null) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.description_outlined,
                    size: 18,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Description : ${application.businessDescription}',
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_outlined, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Soumise le : ${application.submittedAt.toLocal()}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            if (application.rejectionReason != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.red.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.red.shade700,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Motif : ${application.rejectionReason}',
                        style: TextStyle(
                          color: Colors.red.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (isPending) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Semantics(
                    key: ValueKey(
                      'admin-approve-${application.requestId}',
                    ),
                    label: isReviewing
                        ? 'Traitement de la demande pour ${application.businessName}'
                        : 'Approuver la demande pour ${application.businessName}',
                    button: true,
                    enabled: !isReviewing,
                    liveRegion: isReviewing,
                    onTap: isReviewing ? null : () => _approve(application),
                    child: ExcludeSemantics(
                      child: FilledButton.icon(
                        onPressed:
                            isReviewing ? null : () => _approve(application),
                        icon: isReviewing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.check),
                        label: Text(
                          isReviewing ? 'Traitement...' : 'Approuver',
                        ),
                      ),
                    ),
                  ),
                  Semantics(
                    key: ValueKey(
                      'admin-reject-${application.requestId}',
                    ),
                    label: isReviewing
                        ? 'Traitement de la demande pour ${application.businessName}'
                        : 'Rejeter la demande pour ${application.businessName}',
                    button: true,
                    enabled: !isReviewing,
                    liveRegion: isReviewing,
                    onTap: isReviewing ? null : () => _reject(application),
                    child: ExcludeSemantics(
                      child: OutlinedButton.icon(
                        onPressed:
                            isReviewing ? null : () => _reject(application),
                        icon: isReviewing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.close),
                        label: Text(
                          isReviewing ? 'Traitement...' : 'Rejeter',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _searchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Semantics(
        key: const ValueKey('admin-merchant-search-semantics'),
        label: 'Rechercher un commerce',
        hint: 'Saisir le nom du commerce',
        textField: true,
        child: TextField(
          key: const ValueKey('admin-merchant-search'),
          controller: _searchController,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: 'Rechercher un commerce',
            hintText: 'Saisir le nom du commerce',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchQuery.isEmpty
                ? null
                : Semantics(
                    key: const ValueKey('admin-search-clear-semantics'),
                    label: 'Effacer la recherche',
                    button: true,
                    container: true,
                    onTap: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                    child: ExcludeSemantics(
                      child: IconButton(
                        tooltip: 'Effacer la recherche',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                        icon: const Icon(Icons.clear),
                      ),
                    ),
                  ),
            border: const OutlineInputBorder(),
          ),
          onChanged: (value) {
            setState(() => _searchQuery = value);
          },
        ),
      ),
    );
  }

  Widget _statusFilters() {
    const filters = <({String label, String? status})>[
      (label: 'Toutes', status: null),
      (label: 'En attente', status: 'PENDING'),
      (label: 'Approuvées', status: 'APPROVED'),
      (label: 'Rejetées', status: 'REJECTED'),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: filters.map((filter) {
          final isSelected = widget.controller.selectedStatus == filter.status;

          return Semantics(
            key: ValueKey('admin-filter-${filter.status ?? 'all'}'),
            label: 'Filtrer les demandes : ${filter.label}',
            button: true,
            selected: isSelected,
            child: ChoiceChip(
              label: Text(filter.label),
              selected: isSelected,
              onSelected: (_) {
                widget.controller.filterApplications(filter.status);
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administration SebGo Pay'),
        actions: [
          if (widget.onSendStagingPushTest != null)
            IconButton(
              key: const ValueKey('admin-staging-fcm-test'),
              tooltip: 'Diagnostic FCM Staging',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => StagingPushTestScreen(
                      onActivate: widget.onActivateStagingPushInstallation!,
                      onSendTest: widget.onSendStagingPushTest!,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.notifications_active_outlined),
            ),
          IconButton(
            tooltip: 'Actualiser',
            onPressed: () => widget.controller.loadApplications(
              preserveStatus: true,
            ),
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Déconnexion',
            onPressed: widget.onSignOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          return Column(
            children: [
              _statusFilters(),
              _searchField(),
              _resultsSummary(),
              Expanded(child: _buildApplicationsContent()),
            ],
          );
        },
      ),
    );
  }

  String _normalizeSearchText(String value) {
    const accentMap = <String, String>{
      'à': 'a',
      'á': 'a',
      'â': 'a',
      'ã': 'a',
      'ä': 'a',
      'å': 'a',
      'ç': 'c',
      'è': 'e',
      'é': 'e',
      'ê': 'e',
      'ë': 'e',
      'ì': 'i',
      'í': 'i',
      'î': 'i',
      'ï': 'i',
      'ñ': 'n',
      'ò': 'o',
      'ó': 'o',
      'ô': 'o',
      'õ': 'o',
      'ö': 'o',
      'ù': 'u',
      'ú': 'u',
      'û': 'u',
      'ü': 'u',
      'ý': 'y',
      'ÿ': 'y',
      'œ': 'oe',
      'æ': 'ae',
    };

    final normalized =
        value.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');

    return normalized
        .split('')
        .map((character) => accentMap[character] ?? character)
        .join();
  }

  Widget _resultsSummary() {
    final query = _normalizeSearchText(_searchQuery);
    final loadedCount = widget.controller.applications.length;
    final matchingCount = widget.controller.applications
        .where(
          (application) =>
              _normalizeSearchText(application.businessName).contains(query),
        )
        .length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          Text('Demandes chargees : $loadedCount'),
          Text('Resultats affiches : $matchingCount'),
        ],
      ),
    );
  }

  Widget _buildApplicationsContent() {
    if (widget.controller.isLoading && widget.controller.applications.isEmpty) {
      return Center(
        child: Semantics(
          key: const ValueKey('admin-initial-loading'),
          label: 'Chargement des demandes marchands',
          liveRegion: true,
          child: const CircularProgressIndicator(),
        ),
      );
    }

    if (widget.controller.errorMessage != null &&
        widget.controller.applications.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                key: const ValueKey('admin-initial-error'),
                label: widget.controller.errorMessage!,
                liveRegion: true,
                child: Text(widget.controller.errorMessage!),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => widget.controller.loadApplications(
                  preserveStatus: true,
                ),
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    final query = _normalizeSearchText(_searchQuery);

    if (widget.controller.applications.isEmpty) {
      final emptyMessage = query.isNotEmpty
          ? 'Aucun commerce ne correspond a votre recherche.'
          : widget.controller.selectedStatus == null
              ? 'Aucune demande marchand pour le moment.'
              : 'Aucune demande pour ce statut.';

      return RefreshIndicator(
        onRefresh: () => widget.controller.loadApplications(
          preserveStatus: true,
        ),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 48),
            Center(
              child: Semantics(
                key: ValueKey(
                  query.isNotEmpty
                      ? 'admin-search-empty-state'
                      : 'admin-empty-state',
                ),
                label: emptyMessage,
                liveRegion: true,
                child: Text(
                  emptyMessage,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      );
    }
    final visibleApplications = widget.controller.applications
        .where(
          (application) =>
              _normalizeSearchText(application.businessName).contains(query),
        )
        .toList();

    if (visibleApplications.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => widget.controller.loadApplications(
          preserveStatus: true,
        ),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 48),
            Center(
              child: Semantics(
                key: const ValueKey('admin-search-empty-state'),
                label: query.isEmpty
                    ? 'Aucune demande marchand pour le moment.'
                    : 'Aucun commerce ne correspond \u00e0 votre recherche.',
                liveRegion: true,
                child: Text(
                  query.isEmpty
                      ? 'Aucune demande marchand pour le moment.'
                      : 'Aucun commerce ne correspond \u00e0 votre recherche.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            if (widget.controller.hasMore ||
                widget.controller.isLoadingMore ||
                widget.controller.loadMoreErrorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Center(
                  child: widget.controller.isLoadingMore
                      ? Semantics(
                          key: const ValueKey('admin-load-more-loading'),
                          label: 'Chargement des demandes supplémentaires',
                          liveRegion: true,
                          child: const CircularProgressIndicator(),
                        )
                      : Column(
                          children: [
                            if (widget.controller.loadMoreErrorMessage != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Semantics(
                                  key: const ValueKey(
                                      'admin-empty-pagination-error'),
                                  label:
                                      widget.controller.loadMoreErrorMessage!,
                                  liveRegion: true,
                                  child: Text(
                                    widget.controller.loadMoreErrorMessage!,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            OutlinedButton.icon(
                              onPressed: widget.controller.isLoading
                                  ? null
                                  : widget.controller.loadMoreApplications,
                              icon: const Icon(Icons.expand_more),
                              label: Text(
                                widget.controller.loadMoreErrorMessage == null
                                    ? 'Charger plus de demandes'
                                    : 'R\u00e9essayer',
                              ),
                            ),
                          ],
                        ),
                ),
              ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => widget.controller.loadApplications(
        preserveStatus: true,
      ),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Demandes marchands',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          ...visibleApplications.map(_applicationCard),
          if (widget.controller.hasMore ||
              widget.controller.isLoadingMore ||
              widget.controller.loadMoreErrorMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: widget.controller.isLoadingMore
                    ? Semantics(
                        key: const ValueKey('admin-load-more-loading'),
                        label: 'Chargement des demandes supplémentaires',
                        liveRegion: true,
                        child: const CircularProgressIndicator(),
                      )
                    : Column(
                        children: [
                          if (widget.controller.loadMoreErrorMessage != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Semantics(
                                key: const ValueKey(
                                    'admin-list-pagination-error'),
                                label: widget.controller.loadMoreErrorMessage!,
                                liveRegion: true,
                                child: Text(
                                  widget.controller.loadMoreErrorMessage!,
                                ),
                              ),
                            ),
                          OutlinedButton.icon(
                            onPressed: widget.controller.isLoading
                                ? null
                                : widget.controller.loadMoreApplications,
                            icon: const Icon(Icons.expand_more),
                            label: Text(
                              widget.controller.loadMoreErrorMessage == null
                                  ? 'Charger plus'
                                  : 'Réessayer',
                            ),
                          ),
                        ],
                      ),
              ),
            ),
        ],
      ),
    );
  }
}
