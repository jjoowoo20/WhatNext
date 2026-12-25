/// 가입과 비밀번호 변경에서 새 비밀번호를 검사한다. 문제가 없으면 null.
String? validateNewPassword(String? value) =>
    (value ?? '').length < 8 ? '비밀번호는 8자 이상이어야 해요.' : null;

/// 이미 있는 비밀번호는 비어 있는지만 보고, 맞는지는 서버가 확인한다.
String? validateExistingPassword(String? value) =>
    (value ?? '').isEmpty ? '비밀번호를 입력해 주세요.' : null;
