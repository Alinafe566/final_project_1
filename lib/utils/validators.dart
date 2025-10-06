class Validators {
  static final _emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
  static final _batchIdRegex = RegExp(r'^[A-Za-z0-9_-]{3,50}$');
  static final _nameRegex = RegExp(r"^[a-zA-Z\s'.-]{1,100}$");

  static bool isValidEmail(String email) {
    return email.isNotEmpty && _emailRegex.hasMatch(email.trim());
  }

  static bool isValidPassword(String password) {
    return password.length >= 8 && 
           password.contains(RegExp(r'[A-Z]')) &&
           password.contains(RegExp(r'[a-z]')) &&
           password.contains(RegExp(r'[0-9]'));
  }

  static bool isValidName(String name) {
    return name.trim().isNotEmpty && 
           name.trim().length <= 100 && 
           _nameRegex.hasMatch(name.trim());
  }

  static bool isValidBatchId(String batchId) {
    return batchId.isNotEmpty && _batchIdRegex.hasMatch(batchId);
  }

  static String sanitizeName(String name) {
    return name.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  static String sanitizeText(String text) {
    return text.trim().replaceAll(RegExp(r'''[<>"'&]'''), '');
  }
}
