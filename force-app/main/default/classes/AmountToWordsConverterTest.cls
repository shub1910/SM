@isTest
public class AmountToWordsConverterTest {
        @isTest
    static void testConvertAmountToWordsEdgeCases() {
        System.assertEquals('Zero Dirhams Only', AmountToWordsConverter.convertAmountToWords(0), 'Zero case failed');
        System.assertEquals('One Dirhams Only', AmountToWordsConverter.convertAmountToWords(1), 'One case failed');
        System.assertEquals('Ninety Nine Dirhams Only', AmountToWordsConverter.convertAmountToWords(99), '99 case failed');
        System.assertEquals('One Hundred Dirhams Only', AmountToWordsConverter.convertAmountToWords(100), '100 case failed');
        System.assertEquals('One Hundred Twenty Three Dirhams and Forty Five Fils Only', AmountToWordsConverter.convertAmountToWords(123.45), 'Decimal case failed');
        System.assertEquals('One Thousand Two Hundred Thirty Four Dirhams Only', AmountToWordsConverter.convertAmountToWords(1234), 'Thousand case failed');
        System.assertEquals('One Million Dirhams Only', AmountToWordsConverter.convertAmountToWords(1000000), 'Million case failed');
    }
}