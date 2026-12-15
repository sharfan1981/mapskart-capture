/// Staff ID → login email. Input with `@` is used as the email; anything
/// else signs in as `{staffId}@staff.mapskart.com.my`. Both lower-cased and
/// trimmed.
String loginEmailFor(String staffIdOrEmail) {
  final id = staffIdOrEmail.trim().toLowerCase();
  return id.contains('@') ? id : '$id@staff.mapskart.com.my';
}
