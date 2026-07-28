import 'package:flutter_test/flutter_test.dart';
import 'package:kardo_contact_scanner/features/scans/services/business_card_parser_service.dart';

void main() {
  group('BusinessCardParserService', () {
    test(
      'prefers person name over company banner and normalizes OCR tokens',
      () {
        final parser = BusinessCardParserService();

        final result = parser.parse('''
ACME SOLUTIONS LTD
John Doe
Senior Product Manager
E: john @ acme . com
W: www . acme . com
+234 801 234 5678
''');

        expect(result.contact.fullName, 'John Doe');
        expect(result.contact.company, 'ACME SOLUTIONS LTD');
        expect(result.contact.jobTitle, 'Senior Product Manager');
        expect(result.contact.primaryEmail, 'john@acme.com');
        expect(result.contact.website, contains('acme.com'));
        expect(result.contact.primaryPhone, '+234 801 234 5678');
        expect(result.linkedinSuggestions, isNotEmpty);
      },
    );

    test(
      'keeps brand and phone lines out of person fields on real estate card',
      () {
        final parser = BusinessCardParserService();

        final result = parser.parse('''
RealLiving
RealEstate
804-368-5864
816-564-8978
sophie@mywebsite.com
www.mywebsite.com
Sophie Smith
REALTOR
123 main street.
anytown, usa. 33609
''');

        expect(result.contact.fullName, 'Sophie Smith');
        expect(result.contact.jobTitle, 'REALTOR');
        expect(result.contact.company, 'RealEstate');
        expect(result.contact.primaryEmail, 'sophie@mywebsite.com');
        expect(result.contact.primaryPhone, '804-368-5864');
        expect(result.contact.website, 'www.mywebsite.com');
        expect(result.contact.address, '123 main street., anytown, usa. 33609');
      },
    );

    test('extracts a printed LinkedIn profile URL as a real field', () {
      final parser = BusinessCardParserService();

      final result = parser.parse('''
Michael T. Anderson
Managing Partner
Altitude Consulting Group
michael.anderson@altitudecg.com
+1 (617) 555-2678
linkedin.com/in/michael-t-anderson
www.altitudecg.com
''');

      expect(
        result.contact.linkedInUrl,
        'https://linkedin.com/in/michael-t-anderson',
      );
      expect(result.contact.website, 'www.altitudecg.com');
      expect(result.linkedinSuggestions, isEmpty);
    });
  });
}
