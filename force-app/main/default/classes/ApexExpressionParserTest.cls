@isTest
public class ApexExpressionParserTest {
  
    @isTest
    static void testSimpleTrue() {
        String expression = 'TRUE';
        Boolean result = ApexExpressionParser.evaluateExpression(expression);
        System.assertEquals(true, result, 'Simple TRUE expression should evaluate to true');
    }
    
    @isTest
    static void testSimpleFalse() {
        String expression = 'FALSE';
        Boolean result = ApexExpressionParser.evaluateExpression(expression);
        System.assertEquals(false, result, 'Simple FALSE expression should evaluate to false');
    }
    
    @isTest
    static void testSimpleAnd() {
        String expression = 'TRUE AND TRUE';
        Boolean result = ApexExpressionParser.evaluateExpression(expression);
        System.assertEquals(true, result, 'TRUE AND TRUE should evaluate to true');
        
        expression = 'TRUE AND FALSE';
        result = ApexExpressionParser.evaluateExpression(expression);
        System.assertEquals(false, result, 'TRUE AND FALSE should evaluate to false');
    }
    
    @isTest
    static void testSimpleOr() {
        String expression = 'TRUE OR FALSE';
        Boolean result = ApexExpressionParser.evaluateExpression(expression);
        System.assertEquals(true, result, 'TRUE OR FALSE should evaluate to true');
        
        expression = 'FALSE OR FALSE';
        result = ApexExpressionParser.evaluateExpression(expression);
        System.assertEquals(false, result, 'FALSE OR FALSE should evaluate to false');
    }
    
    @isTest
    static void testComplexExpression() {
        String expression = 'TRUE AND (FALSE OR TRUE)';
        Boolean result = ApexExpressionParser.evaluateExpression(expression);
        System.assertEquals(true, result, 'TRUE AND (FALSE OR TRUE) should evaluate to true');
    }
    
    @isTest
    static void testNestedParentheses() {
        String expression = '(TRUE AND (FALSE OR TRUE)) AND TRUE';
        Boolean result = ApexExpressionParser.evaluateExpression(expression);
        System.assertEquals(true, result, '(TRUE AND (FALSE OR TRUE)) AND TRUE should evaluate to true');
    }
    
    @isTest
    static void testMultipleAnds() {
        String expression = 'TRUE AND TRUE AND TRUE';
        Boolean result = ApexExpressionParser.evaluateExpression(expression);
        System.assertEquals(true, result, 'Multiple ANDs with all TRUE should evaluate to true');
        
        expression = 'TRUE AND FALSE AND TRUE';
        result = ApexExpressionParser.evaluateExpression(expression);
        System.assertEquals(false, result, 'Multiple ANDs with one FALSE should evaluate to false');
    }
    
    @isTest
    static void testMultipleOrs() {
        String expression = 'FALSE OR FALSE OR TRUE';
        Boolean result = ApexExpressionParser.evaluateExpression(expression);
        System.assertEquals(true, result, 'Multiple ORs with one TRUE should evaluate to true');
        
        expression = 'FALSE OR FALSE OR FALSE';
        result = ApexExpressionParser.evaluateExpression(expression);
        System.assertEquals(false, result, 'Multiple ORs with all FALSE should evaluate to false');
    }
    
    @isTest
    static void testCaseInsensitive() {
        String expression = 'true AND (false OR True)';
        Boolean result = ApexExpressionParser.evaluateExpression(expression);
        System.assertEquals(true, result, 'Expression should be case insensitive');
    }
    
    @isTest
    static void testWhitespace() {
        String expression = ' TRUE  AND  ( FALSE   OR   TRUE ) ';
        Boolean result = ApexExpressionParser.evaluateExpression(expression);
        System.assertEquals(true, result, 'Expression should handle extra whitespace');
    }
    
    @isTest
    static void testInvalidValue() {
        String expression = 'TRUE AND INVALID';
        try {
            ApexExpressionParser.evaluateExpression(expression);
            System.assert(false, 'Should have thrown an exception for invalid boolean value');
        } catch (IllegalArgumentException e) {
            System.assert(e.getMessage().contains('Invalid boolean value'), 
                         'Exception message should indicate invalid boolean value');
        }
    }
}