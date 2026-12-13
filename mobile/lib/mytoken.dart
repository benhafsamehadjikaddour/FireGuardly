// SECURITY: Service-account private keys must never be embedded in a mobile app.
// The original credential was removed from this public-source package.
// Move Firebase Cloud Messaging HTTP v1 sending to the Django backend and
// authenticate the mobile app/device before enabling server-side notifications.
Future<String> getAccessToken() async {
  throw UnsupportedError(
    'FCM access tokens must be issued by the authenticated backend.',
  );
}
