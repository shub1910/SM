/**
 * Created by Karishma on 2024-03-06.
 */

 public without sharing class Logger {

    
    public static Exception__c createIntegrationExpLog(String logType,  Exception exp, String details, Id ObjId, String input, String output) {
        Exception__c exLog = createExceptionLog(logType,  exp, details, ObjId);
        
       exLog.Input__c = input != null && input.length()>131070 ? input.substring(0,131070):input;
       exLog.Output__c = output != null && output.length()>131070 ? output.substring(0,131070):output;

       return exLog;
    }


    public static Exception__c createExceptionLog(String logType,  Exception exp, String details, Id ObjId) {
        Exception__c exLog = new Exception__c();
        
        exLog.Log_Type__c = logType;
        exLog.Details__c = details;
        if (exp != null) {
            exLog.Class_Name__c = getClassName(exp.getStackTraceString());
            exLog.Method_Name__c = getMethod(exp.getStackTraceString());
            exLog.Line_Number__c = '' + exp.getLineNumber();
            exLog.Error__c = exp.getMessage();
            if (exp.getCause() != null) {
                exLog.Error__c = exLog.Error__c + '\n Cause = ' + exp.getCause();
            }
        }

        exLog = setRcordIDtoLog(exLog, ObjId); 
        return exLog;
    }

    public static Exception__c createIntegrationExceptionLog(String logType,  Exception exp, String details, Id ObjId, String Req, String res) {
        Exception__c exLog = new Exception__c();
        if(Req!=null)
            exLog.Input__c = Req.length()>131070 ? Req.substring(0,131070):Req;
        if(res!=null)    
            exLog.Output__c = res.length()>131070 ? res.substring(0,31070):res;

        exLog.Log_Type__c = logType;
        exLog.Details__c = details;
        if (exp != null) {
            exLog.Class_Name__c = getClassName(exp.getStackTraceString());
            exLog.Method_Name__c = getMethod(exp.getStackTraceString());
            exLog.Line_Number__c = '' + exp.getLineNumber();
            exLog.Error__c = exp.getMessage();
            if (exp.getCause() != null) {
                exLog.Error__c = exLog.Error__c + '\n Cause = ' + exp.getCause();
            }
        }

        exLog = setRcordIDtoLog(exLog, ObjId); 
        return exLog;
    }
    

    public static Exception__c createIntegrationLog(String logType, String input, String output, String details, Id ObjId, String className, String methodName, String result, Boolean isInsert) {
        Exception__c exLog = new Exception__c();
        if(input!=null)
        exLog.Input__c = input.length()>131070 ? input.substring(0,131070):input;
        if(output!=null)
        exLog.Output__c = output.length()>131070 ? output.substring(0,131070):output;

        exLog.Log_Type__c = logType;
        exLog.Details__c = details;
        exLog.Class_Name__c = className;
        exLog.Method_Name__c = methodName;
        exLog.Message__c= result;

        exLog = setRcordIDtoLog(exLog, ObjId);  
        if(isInsert == true){
            insert exLog;
            return exLog;
        }else{
            return exLog;
}
    }
    
    private static Exception__c setRcordIDtoLog(Exception__c exLog, ID ObjId){

        if(ObjId != null){
            Schema.SObjectType sobjectType = ObjId.getSObjectType();
            String sobjectName = sobjectType.getDescribe().getName();

            system.debug('Logger sobjectName>>'+sobjectName);

            if(sobjectName == 'Invoice__c'){
                exLog.Invoice__c = ObjId;
            }
            else if(sobjectName == 'Receipt__c'){
                exLog.Receipt__c = ObjId;
            }
            else if(sobjectName == 'Transaction__c'){
                exLog.Transaction__c = ObjId;
            }
            else if(sobjectName == 'Advance__c'){
                exLog.Advance__c = ObjId;
            }
            else if(sobjectName == 'Agency__c'){
                exLog.Agency__c = ObjId;
            }
            else if(sobjectName == 'Credit_Memo__c'){
                exLog.Credit_Memo__c = ObjId;
            }
            else if(sobjectName == 'Debit_Memo__c'){
                exLog.Debit_Memo__c = ObjId;
            }
            else if(sobjectName == 'PDC__c'){
                exLog.PDC__c = ObjId;
            }
            else if(sobjectName == 'CommissionPayable__c'){
                exLog.Commission_Payable__c = ObjId;
            }
            else if(sobjectName == 'Inventory__c'){
                exLog.Inventory__c = ObjId;
            }
            else if(sobjectName == 'Case'){
                exLog.Case__c = ObjId;
            }
            else if(sobjectName == 'Customer_Unit__c'){
                exLog.Customer_Unit__c = ObjId;
            } else if(sobjectName == 'FGR_Payment_Schedule__c'){
                exLog.FGR_Payment_Schedule__c = ObjId;
            }
            else if(sobjectName == 'AP_Invoice__c') {
                exLog.AP_Invoice__c = ObjId;
            } else if(sobjectName == 'AP_Credit_Memo__c') {
                exLog.AP_Credit_Memo__c = ObjId;
            } else if(sobjectName == 'Merchant_Settlement__c') {
                exLog.Merchant_Settlement__c = ObjId;
            } else if(sobjectName == 'Commission_Detail__c') {
                exLog.Commission_Detail__c = objId;
            } else if(sobjectName == 'Calling_List__c') {
                exLog.Calling_List__c = objId;
            } else if(sobjectName == 'Lead') {
                exLog.Lead__c = objId;
            }
            else {
                exLog.Sobject_Id__c = ObjId;
            }
        }
        return  exLog;
    }

    //=========================================== use above once =================//
    
    /*public static String log(String stackTrace, String details) {
        if (System.Label.DEBUGGING == 'ENABLE') {
            return createLog('DEBUG', stackTrace, null, '', '', details, null);
        }
        return null;
    }*/
    public static String logException(Exception e, String input, String output, String details) {
        return createLog('EXCEPTION', '', e, input, output, details, null);
    }
    public static String logException(Exception e, String input, String output) {
        return logException(e, input, output, '');
    }
    public static String logException(Exception e, String details) {
        return logException(e, '', '', details);
    }
    public static String logException(Exception e) {
        return logException(e, '', '', '');
    }

    public static String logError(String stackTrace, String input, String output, String details) {
        return createLog('ERROR', stackTrace, null, input, output, details, null);
    }

    public static String logError(String stackTrace, String details) {
        return logError(stackTrace, '', '', details);
    }

    public static String getExceptionNumber(Id exceptionId) {
        if (exceptionId != null) {
            try {
                return [SELECT Id, Name from Exception__c WHERE Id = :exceptionId].Name;
            } catch (Exception e) {
            }
        }
        return null;
    }

    public static Id insertException(Exception__c exceptionLog) {
        if (exceptionLog != null) {
            try {
                insert exceptionLog;
                return exceptionLog.Id;
            } catch (Exception e) {
            }
        }
        return null;
    }

    public static String getClassName(String stackTrace) {
        if (stackTrace.startsWith('Class.'))
            stackTrace = stackTrace.substringAfter('Class.');
        return stackTrace.substringBefore(':').substringBeforeLast('.');
    }
    public static String getMethod(String stackTrace) {
        return stackTrace.substringBefore(':').substringAfterLast('.');
    }
    public static String getLineNumber(String stackTrace) {
        return stackTrace.substringAfter('line').substringBefore(',').trim();
    }
    
    public static void exceptionSetup(Exception e, String originalId, String exContext, String className, String MethodName){
        
        Exception__c err = new Exception__c();
        if( e.getLineNumber() != null )             err.Line_Number__c = String.valueOf(e.getLineNumber());
        if( e.getMessage() != null )                err.Message__c = e.getMessage();
        if( e.getStackTraceString() != null )       err.Details__c = e.getStackTraceString();
        if( e.getTypeName() != null )               err.Error__c = e.getTypeName();
        if( originalId != null )                    err.Sobject_Id__c = originalId;
        if( exContext != null )                     err.Output__c = exContext;
        if( className != null )                     err.Class_Name__c = className;
        if( MethodName != null )                     err.Method_Name__c = MethodName;
        
        try{
            insert err; 
        } 
        catch( Exception ex ){
            system.debug('Logger Exception saving errors = ' + ex.getMessage());
        }
    }
    
     public static void exceptionMultipleRecords(Map<Id, List<Database.Error>> errorResults, String exContext, String className, String MethodName){
        List<Exception__c> errorList = new List<Exception__c>();
        String errorMesg, errorFields;

        for(Id originalId : errorResults.keySet()) {
            errorMesg = '';
            errorFields = '';
            list<Database.Error> errors = errorResults.get(originalId);
            for(Database.Error err : errors) {
                errorMesg += err.getStatusCode() + ': ' + err.getMessage() + '\n';
                errorFields += err.getFields() + '\n';
            }

            Exception__c err = new Exception__c();
            if( errorMesg != null )                     err.Error__c = errorMesg;
            if( errorFields != null )                   err.Details__c = errorFields;
            if( originalId != null )                    err.Sobject_Id__c = originalId;
            if( exContext != null )                     err.Message__c = exContext;
            if( className != null )                     err.Class_Name__c = className;
            if( MethodName != null )                     err.Method_Name__c = MethodName;
            
            errorList.add(err);
        }
        try{
            insert errorList;
        } 
        catch( Exception ex ){
            system.debug('Logger Exception saving errors = ' + ex.getMessage());
        }
    }

    public static String createLog(String logType, String stackTrace, Exception e, String input, String output, String details, Id ObjId) {
        Exception__c exLog = new Exception__c();
        exLog.Input__c = input;
        exLog.Output__c = output;
        exLog.Log_Type__c = logType;
        exLog.Details__c = details;
       
        if (stackTrace != null && stackTrace != '') {
            exLog.Class_Name__c = getClassName(stackTrace);
            exLog.Method_Name__c = getMethod(stackTrace);
            exLog.Line_Number__c = getLineNumber(stackTrace);
        }
        if (e != null) {
            exLog.Class_Name__c = getClassName(e.getStackTraceString());
            exLog.Method_Name__c = getMethod(e.getStackTraceString());
            exLog.Line_Number__c = '' + e.getLineNumber();
            exLog.Message__c = e.getMessage();
            if (e.getCause() != null) {
                exLog.Details__c = exLog.Details__c + '\n Cause = ' + e.getCause();
            }
        }
        if(ObjId != null){
            Schema.SObjectType sobjectType = ObjId.getSObjectType();
            String sobjectName = sobjectType.getDescribe().getName();
            if(sobjectName == 'Invoice__c'){
                exLog.Invoice__c = ObjId;
            }
            if(sobjectName == 'Receipt__c'){
                exLog.Receipt__c = ObjId;
            }
            if(sobjectName == 'Transaction__c'){
                exLog.Transaction__c = ObjId;
            }
            if(sobjectName == 'Advance__c'){
                exLog.Advance__c = ObjId;
            }
            if(sobjectName == 'Agency__c'){
                exLog.Agency__c = ObjId;
            }
            if(sobjectName == 'Credit_Memo__c'){
                exLog.Credit_Memo__c = ObjId;
            }
            if(sobjectName == 'AP_Invoice__c') {
                exLog.AP_Invoice__c = ObjId;
            }
        }
        return getExceptionNumber(insertException(exLog));
    }
    
    public static Exception__c createInvoiceLog(String logType, String input, String output, String details, String invoiceId, String className, String methodName, Boolean isInsert) {
            Exception__c exLog = new Exception__c();
            exLog.Input__c = input;
            exLog.Output__c = output;
            exLog.Log_Type__c = logType;
            exLog.Message__c = details;
            exLog.Class_Name__c = className;
            exLog.Method_Name__c = methodName;
            if(invoiceId != null)
                exLog.Invoice__c = Id.valueOf(invoiceId);
            if(isInsert == true){
                insert exLog;
                return exLog;
            }else{
                return exLog;
            }
    }
    public static Exception__c createSObjectLog(String logType, String input, String output, String details, Id ObjId, String className, String methodName, Boolean isInsert) {
        Exception__c exLog = new Exception__c();
        exLog.Input__c = input;
        exLog.Output__c = output;
        exLog.Log_Type__c = logType;
        exLog.Message__c = details;
        exLog.Class_Name__c = className;
        exLog.Method_Name__c = methodName;
        if(ObjId != null){
            Schema.SObjectType sobjectType = ObjId.getSObjectType();
            String sobjectName = sobjectType.getDescribe().getName();
            if(sobjectName == 'Invoice__c'){
                exLog.Invoice__c = ObjId;
            }
            if(sobjectName == 'Receipt__c'){
                exLog.Receipt__c = ObjId;
            }  
            if(sobjectName == 'Transaction__c'){
                exLog.Transaction__c = ObjId;
            }
            if(sobjectName == 'Advance__c'){
                exLog.Advance__c = ObjId;
            }
            if(sobjectName == 'Agency__c'){
                exLog.Agency__c = ObjId;
            }
            if(sobjectName == 'Credit_Memo__c'){
                exLog.Credit_Memo__c = ObjId;
            }
            if(sobjectName == 'Sales_Booking__c'){
                exLog.Sales_Booking__c = ObjId;
            }
            if(sobjectName == 'AP_Invoice__c') {
                exLog.AP_Invoice__c = ObjId;
            }
        }       
        if(isInsert == true){
            insert exLog;
            return exLog;
        }else{
            return exLog;
        }
    }
    public static Exception__c createLogWithoutInsert(String logType, String stackTrace, Exception e, String input, String output, String details, Id ObjId) {
        Exception__c exLog = new Exception__c();
        exLog.Input__c = input;
        exLog.Output__c = output;
        exLog.Log_Type__c = logType;
        exLog.Details__c = details;
        if (stackTrace != null && stackTrace != '') {
            exLog.Class_Name__c = getClassName(stackTrace);
            exLog.Method_Name__c = getMethod(stackTrace);
            exLog.Line_Number__c = getLineNumber(stackTrace);
        }
        if (e != null) {
            exLog.Class_Name__c = getClassName(e.getStackTraceString());
            exLog.Method_Name__c = getMethod(e.getStackTraceString());
            exLog.Line_Number__c = '' + e.getLineNumber();
            exLog.Message__c = e.getMessage();
            if (e.getCause() != null) {
                exLog.Details__c = exLog.Details__c + '\n Cause = ' + e.getCause();
            }
        }
        if(ObjId != null){
            Schema.SObjectType sobjectType = ObjId.getSObjectType();
            String sobjectName = sobjectType.getDescribe().getName();
            if(sobjectName == 'Invoice__c'){
                exLog.Invoice__c = ObjId;
            }
            if(sobjectName == 'Receipt__c'){
                exLog.Receipt__c = ObjId;
            }
            if(sobjectName == 'Transaction__c'){
                exLog.Transaction__c = ObjId;
            }
            if(sobjectName == 'Advance__c'){
                exLog.Advance__c = ObjId;
            }
            if(sobjectName == 'Agency__c'){
                exLog.Agency__c = ObjId;
            }
            if(sobjectName == 'Credit_Memo__c'){
                exLog.Credit_Memo__c = ObjId;
            }
            if(sobjectName == 'AP_Invoice__c') {
                exLog.AP_Invoice__c = ObjId;
            }
        }
        return exLog;
    }

}