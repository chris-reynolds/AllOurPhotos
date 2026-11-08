import 'package:aopmodel/domain_object.dart';
import 'package:test/test.dart';

/// Decode the query string the way the server does and return the `where`.
String serverSeesWhere(String url) =>
    Uri.splitQueryString(url.substring(url.indexOf('?') + 1))['where']!;

void main() {
  final factory = RestURLFactory('snaps');

  group('getSomeStatement', () {
    test('search text starting with two hex digits survives the round trip', () {
      // "%ca" in "like '%castlepoint%'" used to be decoded as byte 0xCA.
      const where = "caption like '%castlepoint%' and ranking in (2,3)";
      final (verb, url) = factory.getSomeStatement(where);
      expect(verb, 'GET');
      expect(serverSeesWhere(url), where);
    });

    test('quotes, percent, plus, ampersand and unicode round trip', () {
      const where = "location like '%Māori 100% & a+b%' and x='it''s'";
      final (_, url) = factory.getSomeStatement(where);
      expect(serverSeesWhere(url), where);
    });

    test('orderby is carried separately and intact', () {
      final (_, url) = factory.getSomeStatement('1=1', orderBy: 'taken_date,id');
      final params = Uri.splitQueryString(url.substring(url.indexOf('?') + 1));
      expect(params['orderby'], 'taken_date,id');
    });
  });
}
