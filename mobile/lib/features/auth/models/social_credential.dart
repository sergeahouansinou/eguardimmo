enum SocialProvider(final String label) {
  google('Google'),
  apple('Apple'),
}

class const SocialCredential({
  required final String idToken,
  required final String nonce,
  final String? authorizationCode,
  final String? fullName,
}) {}
