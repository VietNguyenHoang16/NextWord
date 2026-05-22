String repairVietnameseText(String value) {
  if (value.isEmpty) return value;

  const replacements = {
    'Mac dinh': 'Mặc định',
    'Máº·c Ä‘á»‹nh': 'Mặc định',
    'NghÄ©a': 'Nghĩa',
    'tiáº¿ng Viá»‡t': 'tiếng Việt',
    'Danh tá»«': 'Danh từ',
    'Äá»™ng tá»«': 'Động từ',
    'TÃ­nh tá»«': 'Tính từ',
    'Tráº¡ng tá»«': 'Trạng từ',
    'Äáº¡i tá»«': 'Đại từ',
    'Giá»›i tá»«': 'Giới từ',
    'LiÃªn tá»«': 'Liên từ',
    'ThÃ¡n tá»«': 'Thán từ',
    'Máº¡o tá»«': 'Mạo từ',
    'Sá»‘ tá»«': 'Số từ',
    'Tá»« háº¡n Ä‘á»‹nh': 'Từ hạn định',
  };

  var repaired = value;
  for (final entry in replacements.entries) {
    repaired = repaired.replaceAll(entry.key, entry.value);
  }
  return repaired;
}
