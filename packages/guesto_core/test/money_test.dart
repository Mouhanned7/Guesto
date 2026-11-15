import 'package:guesto_core/guesto_core.dart';
import 'package:test/test.dart';

void main() {
  group('divRound : demi vers l\'extérieur, comme round() de Postgres', () {
    test('positifs', () {
      expect(divRound(1, 2), 1); // 0,5 → 1
      expect(divRound(999500, 1000), 1000); // 999,5 → 1000
      expect(divRound(1499, 1000), 1);
      expect(divRound(1500, 1000), 2);
    });
    test('négatifs : symétrique, pas de demi vers +∞', () {
      expect(divRound(-1, 2), -1);
      expect(divRound(-999500, 1000), -1000);
      expect(divRound(-1499, 1000), -1);
      expect(divRound(1, -2), -1);
      expect(divRound(-1, -2), 1);
    });
    test('exact', () {
      expect(divRound(6000, 3), 2000);
      expect(divRound(0, 7), 0);
    });
    test('division par zéro', () {
      expect(() => divRound(1, 0), throwsArgumentError);
    });
  });

  test('pourcentDe : centièmes de pour cent', () {
    expect(pourcentDe(13000, 1000), 1300); // 10 %
    expect(pourcentDe(10000, 3333), 3333); // 33,33 %
    expect(pourcentDe(1005, 5000), 503); // 50 % de 1005 = 502,5 → 503
  });

  test('formaterMillimes imite l\'affichage de numeric(12,3)', () {
    expect(formaterMillimes(7000), '7.000');
    expect(formaterMillimes(12500), '12.500');
    expect(formaterMillimes(5), '0.005');
    expect(formaterMillimes(0), '0.000');
    expect(formaterMillimes(-1500), '-1.500');
  });

  test('lireMillimes ne passe jamais par un double', () {
    expect(lireMillimes('12.5'), 12500);
    expect(lireMillimes('12,500'), 12500);
    expect(lireMillimes('12'), 12000);
    expect(lireMillimes(' 0.005 '), 5);
    expect(lireMillimes('-3,2'), -3200);
    expect(lireMillimes('12.5555'), isNull);
    expect(lireMillimes('abc'), isNull);
    expect(lireMillimes(''), isNull);
    expect(lireMillimes('0.1'), 100); // 0,1 n'est pas représentable en double
  });
}
