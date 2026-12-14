// Só aceita caminhos internos, como "/checkout". Um valor como "//site.com" ou
// "https://site.com" não é uma tela da Can, então é ignorado.
String? getSafeRedirectPath(String? value) {
  if (value == null) {
    return null;
  }
  final isInternalPath = value.startsWith('/') && !value.startsWith('//') && !value.startsWith(r'/\');
  return isInternalPath ? value : null;
}

/// withRedirect("/login", "/checkout") vira "/login?redirectTo=%2Fcheckout".
String withRedirect(String path, String? redirectTo) {
  if (redirectTo == null || redirectTo.isEmpty) {
    return path;
  }
  return '$path?redirectTo=${Uri.encodeComponent(redirectTo)}';
}
