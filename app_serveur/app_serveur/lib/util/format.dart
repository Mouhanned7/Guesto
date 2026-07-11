// Formatting helpers (Guesto is Tunisia-based → TND, 1 point = 0,01 TND).

String money(double v) => '${v.toStringAsFixed(2)} TND';

String points(int p) => '${p >= 0 ? '+' : ''}$p pts';

String rating(double r) => r.toStringAsFixed(1);
