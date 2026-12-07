/******************************************************************************************************************************
 * Classname        : ApexExpressionParser
 * TestClasses      : 
 * Author           : deepak.patil@dxfuturetech.com
 * ==================================================================================================================
 * ver      Date            Author              Description
 * 1.0      06-Sep-2024     Deepak Patil        Parser Class created to parse boolean logic
 *******************************************************************************************************************************/
public class ApexExpressionParser {
    
    public static Boolean evaluateExpression(String expression) {
        expression = expression.replaceAll(' ', ''); 
        while (expression.contains('(')) {
            Integer openParen = expression.lastIndexOf('(');
            Integer closeParen = expression.indexOf(')', openParen);
            
            String innerExpression = expression.substring(openParen + 1, closeParen);
            Boolean result = evaluateSimpleExpression(innerExpression);
            expression = expression.substring(0, openParen) + result + expression.substring(closeParen + 1);
        }
        return evaluateSimpleExpression(expression);
    }
    
    private static Boolean evaluateSimpleExpression(String expression) {
        if (expression.contains('OR')) {
            List<String> parts = expression.split('OR');
            for (String part : parts) {
                if (evaluateSimpleAndExpression(part)) {
                    return true;
                }
            }
            return false;
        } else {
            return evaluateSimpleAndExpression(expression);
        }
    }
    
    private static Boolean evaluateSimpleAndExpression(String expression) {
        if (expression.contains('AND')) {
            List<String> parts = expression.split('AND');
            for (String part : parts) {
                if (!parseBoolean(part)) {
                    return false;
                }
            }
            return true;
        } else {
            return parseBoolean(expression);
        }
    }
    
    private static Boolean parseBoolean(String value) {
        if (value.equalsIgnoreCase('TRUE')) {
            return true;
        } else if (value.equalsIgnoreCase('FALSE')) {
            return false;
        } else {
            throw new IllegalArgumentException('Invalid boolean value: ' + value);
        }
    }
}