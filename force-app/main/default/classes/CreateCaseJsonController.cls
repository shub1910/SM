public with sharing class CreateCaseJsonController {
    public static List<AppSetting__mdt> apsMdt = [SELECT Id, TextValue__c,Long_Text_Area_Value__c,Label FROM AppSetting__mdt WHERE Label = 'PDCStatusToBeInludedForPDCUpdate'];
    
    @AuraEnabled(cacheable=true)
    public static List<Sales_Booking__c> getSalesBookings(Id accountId) {
        return [SELECT Id, Name FROM Sales_Booking__c WHERE Account__c = :accountId];
    }
    
    @AuraEnabled(cacheable=true)
    Public static list<case> validateSR_Exists(Id SalesBookingId)
    {
        String[] SR_IgnoreStatuses = new String[]{'Rejected', 'Closed'};
        System.debug('******SR Count : ' +[SELECT ID, Existing_Customer_Unit__c, Status FROM Case WHERE Sales_booking__c = :SalesBookingId AND RecordType.developerName = 'PDC_Update' AND Status NOT IN :SR_IgnoreStatuses].size());
        return [SELECT ID, Sales_booking__c, Status FROM Case WHERE Sales_booking__c = :SalesBookingId AND RecordType.developerName = 'PDC_Update' AND Status NOT IN :SR_IgnoreStatuses]; //Status IN : SR_ActiveStatuses AND
    }

    @AuraEnabled
    public static List<PDC__c> getPDCRecords(Id salesBookingId) {
        //String[] FetchPDC_statuses = new String[]{'Bounced', 'Cleared and Bounced', 'Collected', 'Hold', 'Replaced', 'Settled', 'Un-Warehoused', 'Warehoused', 'Withdrawable', 'Submitted to Finance'};
        List<PDC__c> filteredPDCList = new List<PDC__c>();
        if(apsMdt != null && apsMdt.size() > 0 && apsMdt[0].Long_Text_Area_Value__c != null) {
            List<String> fetchPDCStatusList = apsMdt[0].Long_Text_Area_Value__c.split(',');
            filteredPDCList = [SELECT Id, Name, Hold_till_date__c, Customer_Unit__r.Account__c, Customer_Unit__r.Account__r.Name,Cheque__c, Cheque_Date__c, Cheque_Amount__c, Inventory_cheque_status__c, Customer_Unit__r.Sales_Booking__c, Customer_Unit__r.Sales_Booking__r.Name, Cheque_replacement_copy__c
                                FROM PDC__c
                                WHERE Customer_Unit__r.Sales_Booking__c = :salesBookingId AND Inventory_cheque_status__c IN :fetchPDCStatusList
                                ORDER BY Cheque_Date__c];
        }
       return filteredPDCList;

    }

    @AuraEnabled
    public static string createSR(String jsonStr, string accId, string SalesBookingId) {
        List<Case_Unit__c> caseUnitsToInsert = new List<Case_Unit__c>();
        Id currentUserId = UserInfo.getUserId();
        User UserRec = [SELECT Manager.ManagerId FROM User WHERE Id = :currentUserId LIMIT 1];
        System.System.debug('*****ManagerManagerId  :' +UserRec.Manager.ManagerId);
        
        System.debug('Received JSON: ' + jsonStr);
         Case CaseObj = new Case();
            CaseObj.RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('PDC_Update').getRecordTypeId();
            CaseObj.AccountId = accId;
            CaseObj.Status = 'Pending For Manager Approval';
            CaseObj.Existing_Customer_Unit__c = getCustomerUnit(SalesBookingId).Id; 
            CaseObj.Sales_booking__c = SalesBookingId;
            CaseObj.JSON_Data__c = jsonStr;
            CaseObj.Manager_Manager__c = UserRec.Manager.ManagerId;
            insert CaseObj;

            if(caseObj.Id != null) {
                Case caseRecord = [SELECT Id, Subject, CaseNumber, RecordTypeId, RecordType.Name,JSON_Data__c FROM Case WHERE Id = :caseObj.Id ];
                update new Case(Id = caseRecord.Id, Subject = 'SR - '+(caseRecord.RecordTypeId != null ? caseRecord.RecordType.Name : '') + ' : ' + caseRecord.CaseNumber);
                if(caseRecord.JSON_Data__c != null) {
                    List<Object> rawList = (List<Object>) JSON.deserializeUntyped(caseRecord.JSON_Data__c);
                    for (Object rawEntry : rawList) {
                        Map<String, Object> entry = (Map<String, Object>) rawEntry;
                        Case_Unit__c cu = new Case_Unit__c();
                        cu.Case__c = caseRecord.Id;
                        if(entry.containsKey('Id') && String.ValueOf(entry.get('Id')) != null){
                           cu.PDC__c = String.ValueOf(entry.get('Id')); 
                        }
                        if(entry.containsKey('Cheque_replacement_copy') && String.ValueOf(entry.get('Cheque_replacement_copy')) != null &&
                          String.ValueOf(entry.get('Cheque_replacement_copy')) != '') {
                            Case_Unit__c cuReplacementCopy = new Case_Unit__c();
                            cuReplacementCopy.Case__c = caseRecord.Id;
                            cuReplacementCopy.PDC__c = String.ValueOf(entry.get('Cheque_replacement_copy')); 
                            caseUnitsToInsert.add(cuReplacementCopy);
                        }
                        caseUnitsToInsert.add(cu);
                    }
                    /*String approvalProcessName = 'Case_Approval_PDC_update';
    
                    Approval.ProcessSubmitRequest req = new Approval.ProcessSubmitRequest();
                    req.setObjectId(CaseObj.Id);
                    req.setProcessDefinitionNameOrId(approvalProcessName);
                    req.setComments('Case submitted automatically for approval upon creation.');
                    Approval.ProcessResult result = Approval.process(req);*/
    
                    /*if (!result.isSuccess()) {
                        System.debug('Error submitting case for approval: ' + result.getErrors());
                    }*/
                    if (!caseUnitsToInsert.isEmpty()) {
                        insert caseUnitsToInsert;
                    }
                }
                
            }
            return CaseObj.Id;
    }
    
     private static Customer_unit__c getCustomerUnit(string SalesBookingId){
        return [SELECT Id, Sales_booking__c FROM Customer_unit__c WHERE Sales_booking__c = :SalesBookingId];
    }
    
    @AuraEnabled
    public static List<PDC__c> searchPDCs(Id salesBookingId, String searchTerm) {
        String likeTerm = '%' + searchTerm + '%';
        return [
            SELECT Id, Name
            FROM PDC__c
            WHERE Customer_Unit__r.Sales_Booking__c = :salesBookingId
            AND Name LIKE :likeTerm
            LIMIT 10
        ];
    }

    //Documents
     @auraEnabled
    public static list<DocList> fetchCRMDocumentDetails() {
    List<CRM_Mandatory_Document__mdt> myMetadataRecords = [SELECT Id, Document_Type__c, Is_Required__c,Buyer_Type__c,Support_Process__c FROM CRM_Mandatory_Document__mdt where Support_Process__c='PDC Update'];
    System.debug('*****myMetadataRecords : ' +myMetadataRecords);
    list<DocList> lstDocList = new list<DocList>();
    for(CRM_Mandatory_Document__mdt record : myMetadataRecords) {
                DocList tempDoc = new DocList();
                tempDoc.docName = record.Document_Type__c;
                tempDoc.required = record.Is_Required__c;
                lstDocList.add(tempDoc);
            }
        return lstDocList;
    }

    public class DocList{
        @auraEnabled
        public String docName;
        @auraEnabled
        public Boolean required;
    }

    public class DocUploadList{
        @AuraEnabled
        public String docId {get; set;}
        @AuraEnabled
        public String docFileName {get; set;}
        @AuraEnabled
        public String docName {get; set;}
        @AuraEnabled
        public String documentId {get; set;}
    }
}