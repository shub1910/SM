public with sharing class ExceptionLogger {
    public static void log(Exception ex, String className, String methodName, String sobjectId){
        Exception__c exc = new Exception__c();
        exc.Class_Name__c = className;
        exc.Method_Name__c = methodName;
        exc.Error__c = ex.getMessage();
        exc.Line_Number__c = String.valueOf(ex.getLineNumber());
        if (sobjectId != null) {
            exc.Sobject_Id__c = sobjectId;
        }
        try {
            insert exc;
        } catch (Exception e) {
            System.debug('Failed to log exception: ' + e.getMessage());
        }
    }
}