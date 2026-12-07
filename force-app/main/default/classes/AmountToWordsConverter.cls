public without sharing class AmountToWordsConverter {
    private static final String[] belowTwenty = new String[]{ '', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine', 'Ten', 'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen', 'Sixteen', 'Seventeen', 'Eighteen', 'Nineteen'};
    private static final String[] tens = new String[]{ '', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy', 'Eighty', 'Ninety'};
    private static final String[] thousands = new String[]{ '', 'Thousand', 'Million', 'Billion', 'Trillion', 'Quadrillion', 'Quintillion' };

    public static String convertAmountToWords(Decimal amount) {
        try {
            if (amount == null) {
                return 'Invalid amount';
            }

            Long wholePart = Math.floor(amount).longValue();
            Integer decimalPart = Math.round((amount - wholePart) * 100);

            String words = convertNumberToWords(wholePart) + ' Dirhams';
            
            if (decimalPart > 0) {
                words += ' and ' + convertNumberToWords(decimalPart) + ' Fils';
            }
            
            return words + ' Only';
        } catch (Exception e) {
            System.debug('Error converting amount to words: ' + e.getMessage());
            return 'Error processing amount';
        }
    }

    private static String convertNumberToWords(Long num) {
        try {
            if (num == 0) return 'Zero';

            String wordRepresentation = '';
            Integer i = 0;

            while (num > 0) {
                if (Math.mod(num, 1000) != 0) {  
                    wordRepresentation = convertBelowThousand((Integer)Math.mod(num, 1000)) + ' ' + thousands[i] + ' ' + wordRepresentation;
                }
                num = num / 1000;
                i++;
            }
            return wordRepresentation.trim();
        } catch (Exception e) {
            System.debug('Error converting number to words: ' + e.getMessage());
            return 'Error processing number';
        }
    }

    private static String convertBelowThousand(Integer num) {
        try {
            if (num == 0) return '';
            else if (num < 20) return belowTwenty[num];
            else if (num < 100) return tens[num / 10] + ' ' + belowTwenty[Math.mod(num, 10)]; 
            else return belowTwenty[num / 100] + ' Hundred ' + convertBelowThousand(Math.mod(num, 100)); 
        } catch (Exception e) {
            System.debug('Error converting number below thousand: ' + e.getMessage());
            return 'Error processing number';
        }
    }
}