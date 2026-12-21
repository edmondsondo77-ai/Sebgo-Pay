import 'package:material_ui/material_ui.dart';

class StagingPushTestScreen extends StatefulWidget {
  final Future<void> Function() onActivate;
  final Future<void> Function() onSendTest;

  const StagingPushTestScreen({
    super.key,
    required this.onActivate,
    required this.onSendTest,
  });

  @override
  State<StagingPushTestScreen> createState() => _StagingPushTestScreenState();
}

class _StagingPushTestScreenState extends State<StagingPushTestScreen> {
  bool _isActivating = false;
  bool _isActivated = false;
  bool _isSending = false;
  bool? _activationSucceeded;
  bool? _wasSuccessful;

  Future<void> _activate() async {
    if (_isActivating || _isActivated) return;

    setState(() {
      _isActivating = true;
      _activationSucceeded = null;
      _wasSuccessful = null;
    });

    try {
      await widget.onActivate();
      if (!mounted) return;

      setState(() {
        _isActivating = false;
        _isActivated = true;
        _activationSucceeded = true;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isActivating = false;
        _isActivated = false;
        _activationSucceeded = false;
      });
    }
  }

  Future<void> _sendTest() async {
    if (!_isActivated || _isSending || _isActivating) return;

    setState(() {
      _isSending = true;
      _wasSuccessful = null;
    });

    try {
      await widget.onSendTest();
      if (!mounted) return;

      setState(() {
        _isSending = false;
        _wasSuccessful = true;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isSending = false;
        _wasSuccessful = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Diagnostic FCM Staging')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(Icons.notifications_active_outlined, size: 56),
          const SizedBox(height: 20),
          Text(
            'Activation des notifications',
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          const Text(
            'Activez cet appareil pour associer son installation Firebase '
            'au compte administrateur Staging actuellement connecté.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const ValueKey('staging-fcm-activate'),
            onPressed: _isActivating || _isActivated ? null : _activate,
            icon: _isActivating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.phonelink_ring_outlined),
            label: Text(
              _isActivating
                  ? 'Activation en cours...'
                  : _isActivated
                      ? 'Appareil activé'
                      : 'Activer cet appareil',
            ),
          ),
          if (_activationSucceeded != null) ...[
            const SizedBox(height: 12),
            Semantics(
              key: const ValueKey('staging-fcm-activation-result'),
              liveRegion: true,
              child: Text(
                _activationSucceeded!
                    ? 'Appareil associé au compte connecté.'
                    : 'Activation impossible. Vérifiez la permission, '
                        'la connexion et la session, puis réessayez.',
                textAlign: TextAlign.center,
              ),
            ),
          ],
          const Divider(height: 36),
          const Text(
            'Notification de test',
            style: TextStyle(fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const ValueKey('staging-fcm-send-test'),
            onPressed:
                !_isActivated || _isSending || _isActivating ? null : _sendTest,
            icon: _isSending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_outlined),
            label: Text(
              _isSending
                  ? 'Envoi en cours...'
                  : 'Envoyer une notification de test',
            ),
          ),
          if (_wasSuccessful != null) ...[
            const SizedBox(height: 20),
            Semantics(
              key: const ValueKey('staging-fcm-result'),
              liveRegion: true,
              child: Text(
                _wasSuccessful!
                    ? 'Firebase a accepté la demande d’envoi. '
                        'Cela ne confirme pas encore la réception '
                        'sur le téléphone.'
                    : 'Échec de la demande de test. Vérifiez la '
                        'connexion et les installations FCM actives.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _wasSuccessful!
                      ? Colors.green.shade700
                      : Colors.red.shade700,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          const Text(
            'L’activation est manuelle. Aucune permission n’est demandée '
            'automatiquement au démarrage de SebGo Pay.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
