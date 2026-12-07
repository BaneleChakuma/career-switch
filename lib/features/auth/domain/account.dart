/// The signed-in person, as the Profile screen shows them (#119).
///
/// Pure Dart: the data layer builds it from the Supabase user, so screens
/// never touch Supabase types.
library;

/// How someone signs in.
enum SignInMethod {
  email('Email'),
  google('Google'),
  github('GitHub');

  const SignInMethod(this.label);

  /// What Profile shows next to "Signed in with".
  final String label;

  /// From the `provider` Supabase keeps in the user's app metadata.
  /// Anything unknown counts as email, the only way to sign up until
  /// Google (#22) and GitHub (#117) arrive.
  static SignInMethod fromProvider(String? provider) => switch (provider) {
        'google' => google,
        'github' => github,
        _ => email,
      };
}

class Account {
  const Account({
    required this.email,
    required this.displayName,
    required this.signInMethod,
  });

  /// Reads the name from the user's [metadata]: `first_name` and
  /// `last_name` from email sign-up (#21), or the `full_name` or `name`
  /// that Google and GitHub send. Falls back to the email.
  factory Account.fromMetadata({
    required String email,
    required String? provider,
    required Map<String, dynamic>? metadata,
  }) {
    String text(String key) {
      final value = metadata?[key];
      return value is String ? value.trim() : '';
    }

    final fromParts = [text('first_name'), text('last_name')]
        .where((part) => part.isNotEmpty)
        .join(' ');
    final name = [fromParts, text('full_name'), text('name')].firstWhere(
      (candidate) => candidate.isNotEmpty,
      orElse: () => email,
    );
    return Account(
      email: email,
      displayName: name,
      signInMethod: SignInMethod.fromProvider(provider),
    );
  }

  final String email;

  /// "First Last", or the email when no name is known.
  final String displayName;
  final SignInMethod signInMethod;

  /// Up to two capital letters for the avatar circle.
  String get initials => displayName
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .take(2)
      .map((word) => word[0].toUpperCase())
      .join();
}
