public class CreateQueryController {
    
    @auraEnabled
    public static Boolean checkForActiveCases(String mobile, string email){
        Set<String> statusValues = new Set<String>{'Closed', 'Rejected'};
            
            
            List<String> conditions = new List<String>();
        
        if (mobile != null && mobile != '') {
            conditions.add('Mobile__c = :mobile');
        }
        if (email != null && email != '') {
            conditions.add('Email__c = :email');
        }
        
        if (conditions.isEmpty()) {
            return false; // no input, no need to query
        }
        
        String whereClause = '(' + String.join(conditions, ' OR ') + ')';
        whereClause += ' AND Status NOT IN :statusValues AND RecordType.Name = \'Query\'';
        
        String query = 'SELECT Id, CaseNumber, Status FROM Case WHERE ' + whereClause;
        List<Case> caseList = Database.query(query);
        
        return !caseList.isEmpty();
        
    }
    
    //Venkatesh
    @AuraEnabled
    public static updateWrapper createCaseForRequest(String requestJSON){
        updateWrapper wr = new updateWrapper();
        try{
            String recordTypeID = Schema.SObjectType.Case.getRecordTypeInfosByName().get('Query').getRecordTypeId();
            // Parse the JSON string
            Map<String, Object> dataList = (Map<String, Object>)JSON.deserializeUntyped(requestJSON);
            
            Map<String, Object> buyer = (Map<String, Object>)dataList.get('buyerDetails');
            
            
            Case newCase = new Case();
            newCase.First_Name__c = (String)buyer.get('First_Name__c');
            newCase.Last_Name__c = (String)buyer.get('Last_Name__c');
            newCase.Full_Name__c = (String)buyer.get('Full_Name__c');
            newCase.Email__c = (String)buyer.get('Email__c');
            newCase.Country_Code__c = (String)buyer.get('Country_Code__c');
            newCase.Mobile__c = (String)buyer.get('Mobile__c');
            newCase.Address_Line_1__c = (String)buyer.get('Address_Line_1__c');
            newCase.Address_Line_2__c = (String)buyer.get('Address_Line_2__c');
            newCase.Country_of_Residence__c = (String)buyer.get('Country_of_Residence__c');
            newCase.AllCities__c = (String)buyer.get('City__c');
            newCase.Postal_Code__c = (String)buyer.get('Postal_Code__c');
              newCase.Case_Source__c = (String)buyer.get('Case_Source__c');
            
            newCase.Status = 'Closed';
            
            newCase.Origin = 'Salesforce';
            
            newCase.recordTypeId = recordTypeID;
            newCase.Complaint_Type__c = (String)dataList.get('requestType');
            newCase.Complaint_Sub_Type__c = (String)dataList.get('requestSubtype');
            newCase.Description = (String)dataList.get('description');
            insert newCase;
            
            
            newCase = [Select Id, CaseNumber from Case where Id = : newCase.Id limit 1];
            newCase.Subject = 'SR-Request' + ' : ' + String.valueOf(newCase.CaseNumber);
            System.debug('Check case subject >> '+newCase.Subject);
            update newCase;
            
            wr.cs = newCase;
            wr.status = 'Success'; 
        } catch(Exception e){
            wr.cs = null;
            wr.status = 'Failed:'+e.getmessage();
            system.debug('error--'+e.getmessage());
            //throw new AuraHandledException(e.getMessage());
        }
        return wr;
    }
    
     
    
    public class updateWrapper{
        @AuraEnabled
        public Case cs;
        @AuraEnabled
        public String status;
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
    
     public class RenameRequest {
        @AuraEnabled public String contentDocumentId;
        @AuraEnabled public String newTitle;
    }
}