import 'package:material_ui/material_ui.dart';

class AccessDeniedScreen extends StatelessWidget {
  final Future<void> Function() onSignOut;

  const AccessDeniedScreen({super.key, required this.onSignOut});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, size: 48),
                const SizedBox(height: 16),
                const Text(
                  'Accès marchand non autorisé.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: onSignOut,
                  child: const Text('Se déconnecter'),
                ),
              ],
            ),
          ),
        ),
      );
}
