/****************************************************************************************************************************************************************
 * Class Name   : FieldTrackingHandler
 * Created date : 
 * Created by   : 
 * Description  : 
 * 
 * Version  | Modified Date | Modified By      |  Description
 * ------------------------------------------------------------------------------
 * 1.1      | 15-10-2025    | Adarsh Puthalath | For validating the Queueable jobs limit before enqueueing 
 *                                               and inserting in sync
 *********************************************************************************************************************************************************************/
public class FieldTrackingHandler {
    
    private static Boolean alreadyQueued = false; 
    public static  Boolean bypassLog  = false ;
    private static Map<String, List<Field_Tracking_Config__c>> fieldConfigRec = new Map<String, List<Field_Tracking_Config__c>>();
    private static Map<Schema.SObjectType, Schema.DescribeSObjectResult> sObjectTypeDescribeMap = new Map<Schema.SObjectType, Schema.DescribeSObjectResult>();


    public static void logChanges(List<SObject> newList, Map<Id, SObject> oldMap) {
        
        if (newList.isEmpty() || bypassLog) return; 
        
        Id firstId = (Id)newList[0].get('Id');
        Schema.SObjectType objType = firstId.getSObjectType();

        if(sObjectTypeDescribeMap == null || !sObjectTypeDescribeMap.containsKey(objType)){
            sObjectTypeDescribeMap.put(objType, objType.getDescribe());
        }
        Schema.DescribeSObjectResult objDesc = sObjectTypeDescribeMap.get(objType);

        String objectApiName = objDesc.getName();
        String objectLabel   = objDesc.getLabel(); 
        
        if(fieldConfigRec.isEmpty()){
            getFieldConfigList();
        }

        List<Field_Tracking_Config__c> configs = fieldConfigRec != null ? fieldConfigRec.get(objectApiName) : new List<Field_Tracking_Config__c>();
        if (configs == null || configs.isEmpty()) return;
        Map<String, Schema.SObjectField> fieldMap = objDesc.fields.getMap();

        Set<String> trackedFields = new Set<String>();
        for (Field_Tracking_Config__c cfg : configs) {
            if (cfg.Field_API__c != null) {
                trackedFields.add(cfg.Field_API__c.trim());
            }
        }
        if (trackedFields.isEmpty()) return;

        Map<String, Schema.DescribeFieldResult> fieldDescribeMap = new Map<String, Schema.DescribeFieldResult>();
        for(String apiName : trackedFields){
            if(fieldMap.containsKey(apiName)){
                fieldDescribeMap.put(apiName, fieldMap.get(apiName).getDescribe());
            }
        }
        //List<Data_Change_Tracker__c> historyList = new List<Data_Change_Tracker__c>();
        List<Data_Change_Tracker__c> historyList = new List<Data_Change_Tracker__c>();
        for (SObject newRec : newList) {
            Id recId = (Id)newRec.get('Id');  
            SObject oldRec = (oldMap != null) ? oldMap.get(recId) : null;
            for (String fieldApi : trackedFields) {
                if (!fieldMap.containsKey(fieldApi)) continue; 
                Object oldVal = (oldRec != null) ? oldRec.get(fieldApi) : null;
                Object newVal = newRec.get(fieldApi);
                if (oldVal != newVal && (oldVal == null || !oldVal.equals(newVal))) {
                    String fieldLabel = fieldDescribeMap.get(fieldApi).getLabel();
                    Data_Change_Tracker__c history = new Data_Change_Tracker__c(
                        Field_Name__c       = fieldLabel,
                        Field_Api__c        = fieldApi,
                        Object_Name__c      = objectApiName,
                        Old_Value__c        = (oldVal != null) ? String.valueOf(oldVal) : '',
                        New_Value__c        = (newVal != null) ? String.valueOf(newVal) : ''
                    );
                    switch on objectApiName {
                        when 'Sales_Booking__c'       { history.Sales_Booking__c        = recId; } 
                        when 'Inventory__c'           { history.Record_Id__c            = recId; }
                        when 'Customer_Unit__c'       { history.Customer_Unit__c        = recId; }
                        when 'Account'                { history.Account__c              = recId; }
                        when 'Lead'                   { history.Lead__c                 = recId; }
                        when 'Case'                   { history.Case__c                 = recId; }
                        when 'Deal_Exception_Request__c' { history.Deal_Exception_Request__c = recId; }
                        when 'DER_Units__c'           { history.DER_Unit__c             = recId; }
                        when 'EOI__c'                 { history.EOI__c                  = recId; }
                        when 'Calling_List__c'        { history.Calling_List__c         = recId; }
                        when 'Buyer__c'               { history.Buyer__c                = recId; }
                        when 'Agency__c'              { history.Agency__c               = recId; }
                        when 'Agency_Onboarding__c'   { history.Agency_Onboarding__c    = recId; }
                        when 'Commission_Detail__c'   { history.Commission_Detail__c    = recId; }
                        when 'CommissionPayable__c'   { history.Commission_Payable__c   = recId; }
                        when 'Receipt__c'             { history.Receipt__c              = recId; }
                        when 'Invoice__c'             { history.Invoice__c              = recId; }
                        when 'Payment_Plan__c'        { history.Payment_Plan__c         = recId; }
                        when 'Payment_Line_Item__c'   { history.Payment_Term__c         = recId; }
                        when 'Credit_Memo__c'         { history.Credit_Memo__c          = recId; }
                        when 'Debit_Memo__c'          { history.Debit_Memo__c           = recId; }
                        when 'Campaign__c'            { history.Campaign__c             = recId; }
                        when 'User'                   { history.User__c                 = recId; }
                    }
                    historyList.add(history);
                }
            }
        }

        if (!historyList.isEmpty()) {
            //v1.1 start
            Boolean queueablelimitOk = Limits.getQueueableJobs() < Constants.QUEUEABLE_JOBS_THRESHOLD;
            Boolean soqlLimitOk = Limits.getQueries() < Constants.SOQL_LIMITS_THRESHOLD;
            Boolean dmlLimitOk = Limits.getDMLStatements() < Constants.DML_LIMITS_THRESHOLD;
            //v1.1 end

            if(!alreadyQueued && (!queueablelimitOk || !soqlLimitOk || !dmlLimitOk)){ //v1.1
                alreadyQueued = true;
                System.debug('Enqueuing historyList: ' + historyList);
                System.enqueueJob(new FieldHistoryQueueable(historyList));
            }else{
                //v1.1 start
                try {
                    insert historyList;
                } catch (Exception e) {
                    System.debug('Error inserting Data Change Tracker: ' + e.getStackTraceString());
                }
                //v1.1 end
            }
        }
    }

    public static void getFieldConfigList() {
        for(Field_Tracking_Config__c ftc : [SELECT Id, Object_API__c, Object_Name__c, Field_API__c FROM Field_Tracking_Config__c WHERE Is_Active__c = TRUE]) {
            if (!fieldConfigRec.containsKey(ftc.Object_API__c)) {
                fieldConfigRec.put(ftc.Object_API__c, new List<Field_Tracking_Config__c>());
            }
            fieldConfigRec.get(ftc.Object_API__c).add(ftc);
        }
    }
}