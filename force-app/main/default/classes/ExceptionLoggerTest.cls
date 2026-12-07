@IsTest
private class ExceptionLoggerTest {
    
    @IsTest
    static void testExceptionLogger_withSobjectId() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        try {
            Account acc2 = new Account(Name = 'Test Account 2', Id = acc.Id);
            insert acc2;
        } catch (Exception ex) {
            ExceptionLogger.log(ex, 'ExceptionLoggerTest', 'testExceptionLogger_withSobjectId', null);
        }
        
        Exception__c exc = [
            SELECT Class_Name__c, Method_Name__c, Error__c,
            Line_Number__c, Sobject_Id__c
            FROM Exception__c
            LIMIT 1
        ];
        
        System.assertEquals('ExceptionLoggerTest', exc.Class_Name__c);
        System.assertEquals('testExceptionLogger_withSobjectId', exc.Method_Name__c);
        System.assertNotEquals(null, exc.Line_Number__c);
    }
}