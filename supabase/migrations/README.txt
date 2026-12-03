SEBGO PAY — LOT 1 / CORRECTION CIBLEE

Contenu :
- lib/features/auth/presentation/screens/pin_lock_screen.dart
  Après succès biométrique local, vérifie le rôle marchand et l'onboarding
  auprès de Supabase avant d'ouvrir le terminal.
- supabase/migrations/20261126120000_harden_merchant_access_check.sql
  Redéfinit is_merchant_onboarding_complete() pour exiger role=merchant,
  is_active=true, identité renseignée et PIN haché.

APPLICATION :
1. Sauvegardez vos fichiers actuels.
2. Remplacez PinLockScreen par le fichier fourni.
3. Placez la migration dans supabase/migrations.
4. Vérifiez le schéma et la fonction distante avant d'appliquer la migration.
   Cette migration ne modifie pas les profils existants.
5. Exécutez flutter analyze puis flutter test.

Cette correction ne réalise pas encore le parcours client ni le paiement QR.
Elle corrige le contournement biométrique et renforce le contrôle marchand.
Aucun déploiement Supabase n'a été effectué depuis cette session.
