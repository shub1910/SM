public class Create_COCD_Controller {
    /*@auraEnabled
    public static CaseWrapper checkExsistingCaseForCOCD(String recordId){
        List<Case> caseList = new List<Case>();
        
        CaseWrapper CaseWrp = new CaseWrapper();
        
        caseList = [select id from case where AccountId!=null and AccountId=: recordId and status in ('New','Draft')];
        
        if(caseList.size() > 0){
            CaseWrp.caseRecord = caseList[0];
            CaseWrp.hasExistingCase = true;
        }
        
        return CaseWrp;
    }*/
    @auraEnabled
    public static Boolean checkForActiveCases(String accountId){
        Set<String> statusValues = new Set<String>{'Closed', 'Rejected'};
        List<Case> caseList = [SELECT Id, CaseNumber, Status FROM Case WHERE AccountId =: accountId AND Status NOT IN: statusValues AND RecordType.Name = 'COCD'];
        Boolean activeCasesFound = caseList.size() > 0 ? true : false;
        String bypass = System.Label.bypass_active_case_validation;
        activeCasesFound = bypass == 'true' ? false : activeCasesFound;
        return activeCasesFound;
    }
    @auraEnabled
    public static COCD_Wrapper getCustomerUnitDetails(String recordId){
        COCD_Wrapper wrapper = new COCD_Wrapper();
        System.debug(recordId);
        List<Id> buyerIds = new List<Id>();
        
        // for (Relationship__c rl : [select id , buyer__c from Relationship__c where account__c=:recordId and buyer__c != null]) {
        //     buyerIds.add(rl.buyer__c);
        // }
        
        // if(buyerIds.size() > 0){
            
            List<Account> acc = [select id , City__c, All_Cities__c,Email_Address_Masked__c, Secondary_Email_Masked__c, Mobile_Number_Masked__c, Alternate_Mobile_Number_Masked__c,
                                Alternate_Mobile_Number__c, Secondary_Email__c, Postal_Code__c ,Country_of_Residence__c , Address_Line_1__c , Address_Line_2__c , 
                                Alternate_Mobile_Country_Code__c, Mobile_Country_Code__c, Name , FirstName, LastName, Mobile_Number__c , Email_Address__c , Passport_Number__c , 
                                Passport_Issue_Place__c,Passport_Issue_Date__c,Passport_Expiry_Date__c, RecordType.DeveloperName from Account where id =:recordId];
            
            wrapper.buyerList = acc;
            wrapper.isBusinessAccount = acc[0].RecordType.DeveloperName == 'Business_Account' ? true : false;
            
            //wrapper.lstCustomerUnit = [Select Id, Name from  Customer_Unit__c where Account__c = :recordId AND Unit_Active__c = 'Yes'];
            
            List<CRM_Mandatory_Document__mdt> myMetadataRecords = [SELECT Id, Document_Type__c, Is_Required__c,Buyer_Type__c,Support_Process__c FROM CRM_Mandatory_Document__mdt where Support_Process__c='COCD'];
            
            wrapper.docList = new List<DocList>();
            
            for(CRM_Mandatory_Document__mdt record : myMetadataRecords) {
                DocList tempDoc = new DocList();
                tempDoc.docName = record.Document_Type__c;
                tempDoc.required = record.Is_Required__c;
                wrapper.docList.add(tempDoc);
            }
            
            for (Schema.PicklistEntry entry : Buyer__c.Country_Code__c.getDescribe().getPicklistValues()) {
                wrapper.CountryCode.add(new options(entry.getValue() , entry.getValue()));
                System.debug(entry.getValue());
            }
            
            for (Schema.PicklistEntry entry : Buyer__c.Country_of_Residence__c.getDescribe().getPicklistValues()) {
                wrapper.CountryList.add(new options(entry.getValue() , entry.getValue()));
                System.debug(entry.getValue());
            }
            
        // }
        
        return wrapper;
    }
    
    // @auraEnabled
    // public static COCD_Wrapper getBuyerDetails(String recordId){
    //     COCD_Wrapper wrapper = new COCD_Wrapper();
        
    //     wrapper.custUnit = [Select Id, Name , Sales_Booking__c from  Customer_Unit__c where Id = :recordId];
        
    //     if(wrapper.custUnit.Sales_Booking__c != null){
    //         wrapper.salesBooking = [select id , (select id , City__c,AllCities__c, Alternate_Mobile_Number__c, Secondary_Email__c, Postal_Code__c ,Country_of_Residence__c , Address_Line_1__c , Address_Line_2__c , Country_Code__c, name , First_Name__c , Last_Name__c , Mobile__c , Email__c , Passport_Number__c , Passport_Issue_Place__c,Passport_Issue_Date__c,Passport_Expiry_Date__c from buyers__r) from Sales_Booking__c where id=:wrapper.custUnit.Sales_Booking__c];
    //         wrapper.buyerList = wrapper.salesBooking.buyers__r;
    //     }
        
    //     return wrapper;
    // }
    
    @auraEnabled
    public static String submitCase(case caseRecord , List<DocUploadList> docList, String accountId, Boolean isCustomerPOA){
        String caseId;
        try {
            Id recordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('COCD')?.getRecordTypeId();
            caseRecord.recordTypeId = recordTypeId;
            caseRecord.status = isCustomerPOA
                ? 'Pending for POA Validation' :
                 'Pending for Manager Approval';
            
            caseRecord.Approval_Status__c = 'Submitted';
            caseRecord.Origin = 'Salesforce';
            caseRecord.AccountId = accountId;
            caseRecord.Is_Customer_POA__c = isCustomerPOA;
            
            //caseRecord.Postal_Code__c
            insert caseRecord;
            
            caseId = caseRecord.Id;
            
            // List<Document__c> docListToUpdate = new List<Document__c>();
            // for (DocUploadList doc : docList) {
            //     if(doc.documentId != null){
            //         Document__c docToUpdate = new Document__c();
            //         docToUpdate.Id = doc.documentId;
            //         docToUpdate.case__c = caseRecord.Id;
            //         docListToUpdate.add(docToUpdate);
            //     }
            // }
            // update docListToUpdate;
            return caseId;
        } catch (Exception e) {
            return caseId;
        }
    }
    
    @InvocableMethod(label='Save COCD details on Buyer' description='Save COCD details on Buyer after approval')
    public static void saveCOCDDetailsOnBuyer(List<Id> caseIds) {
        // Map<Id, Case> accountIdToCaseMap = new Map<Id, Case>();
        // Map<Id, Buyer__c> accountIdToBuyerMap = new Map<Id, Buyer__c>();
        // List<Buyer__c> buyerListToUpdate = new List<Buyer__c>();
        // List<Case> caseList = [SELECT Id, Country_Code__c, Mobile__c, Email__c, Address_Line_1__c, AccountId,
        //                         Address_Line_2__c, Country_of_Residence__c, City__c, Postal_Code__c,
        //                         Alternate_Mobile_Number__c, Secondary_Email__c, Passport_Number__c, 
        //                         Passport_Issue_Place__c, Passport_Issue_Date__c, Passport_Expiry_Date__c,
        //                         Buyer__c, Buyer__r.Country_Code__c, Buyer__r.Mobile__c, Buyer__r.Email__c,
        //                         Buyer__r.Address_Line_1__c, Buyer__r.Address_Line_2__c, Buyer__r.Country_of_Residence__c, 
        //                         Buyer__r.City__c, Buyer__r.Postal_Code__c, Buyer__r.Account__c,
        //                         Buyer__r.Alternate_Mobile_Number__c, Buyer__r.Secondary_Email__c, Buyer__r.Passport_Number__c, 
        //                         Buyer__r.Passport_Issue_Place__c, Buyer__r.Passport_Issue_Date__c, Buyer__r.Passport_Expiry_Date__c
        //                         FROM Case WHERE Id IN :caseIds];
        
        // for(Case caseRec : caseList){
        //     Buyer__c buyerRecTemp = new Buyer__c();
        //     buyerRecTemp.Id = caseRec.Buyer__c;
        //     buyerRecTemp.Country_Code__c = caseRec.Country_Code__c != NULL ? caseRec.Country_Code__c : caseRec.Buyer__r.Country_Code__c;
        //     buyerRecTemp.Mobile__c = caseRec.Mobile__c != NULL ? caseRec.Mobile__c : caseRec.Buyer__r.Mobile__c;
        //     buyerRecTemp.Email__c = caseRec.Email__c != NULL ? caseRec.Email__c : caseRec.Buyer__r.Email__c;
        //     buyerRecTemp.Address_Line_1__c = caseRec.Address_Line_1__c != NULL ? caseRec.Address_Line_1__c : caseRec.Buyer__r.Address_Line_1__c;
        //     buyerRecTemp.Address_Line_2__c = caseRec.Address_Line_2__c != NULL ? caseRec.Address_Line_2__c : caseRec.Buyer__r.Address_Line_2__c;
        //     buyerRecTemp.Country_of_Residence__c = caseRec.Country_of_Residence__c != NULL ? caseRec.Country_of_Residence__c : caseRec.Buyer__r.Country_of_Residence__c;
        //     buyerRecTemp.City__c = caseRec.City__c != NULL ? caseRec.City__c : caseRec.Buyer__r.City__c;
        //     buyerRecTemp.Postal_Code__c = caseRec.Postal_Code__c != NULL ? caseRec.Postal_Code__c : caseRec.Buyer__r.Postal_Code__c;
        //     buyerRecTemp.Alternate_Mobile_Number__c = caseRec.Alternate_Mobile_Number__c != NULL ? caseRec.Alternate_Mobile_Number__c : caseRec.Buyer__r.Alternate_Mobile_Number__c;
        //     buyerRecTemp.Secondary_Email__c = caseRec.Secondary_Email__c != NULL ? caseRec.Secondary_Email__c : caseRec.Buyer__r.Secondary_Email__c;
        //     buyerRecTemp.Passport_Number__c = caseRec.Passport_Number__c != NULL ? caseRec.Passport_Number__c : caseRec.Buyer__r.Passport_Number__c;
        //     buyerRecTemp.Passport_Issue_Place__c = caseRec.Passport_Issue_Place__c != NULL ? caseRec.Passport_Issue_Place__c : caseRec.Buyer__r.Passport_Issue_Place__c;
        //     buyerRecTemp.Passport_Issue_Date__c = caseRec.Passport_Issue_Date__c != NULL ? caseRec.Passport_Issue_Date__c : caseRec.Buyer__r.Passport_Issue_Date__c;
        //     buyerRecTemp.Passport_Expiry_Date__c = caseRec.Passport_Expiry_Date__c != NULL ? caseRec.Passport_Expiry_Date__c : caseRec.Buyer__r.Passport_Expiry_Date__c;
        //     buyerListToUpdate.add(buyerRecTemp);
        // }
        // System.debug('buyerListToUpdate ::::: '+ buyerListToUpdate);
        // try{
        //     update buyerListToUpdate;
        // } catch(Exception e){
        //     System.debug('Exception Ocurred ::::: '+ e.getMessage());
        // }
    }
    
    public class COCD_Wrapper{
        @auraEnabled
        public Case caseRecord;
        @auraEnabled
        public Boolean hasExistingCase = false;
        @AuraEnabled
        public List<Customer_Unit__c> lstCustomerUnit;
        @AuraEnabled
        public Sales_Booking__c salesBooking;
        @AuraEnabled
        public Customer_Unit__c custUnit;
        @AuraEnabled
        public List<Account> buyerList;
        @AuraEnabled
        public Boolean isBusinessAccount;
        @AuraEnabled
        public Account accRecord;
        @AuraEnabled
        public List<DocList> docList;
        @AuraEnabled
        public List<Options> CountryCode = new List<Options>();
        @AuraEnabled
        public List<Options> CountryList = new List<Options>();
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
    
    public class options{
        @AuraEnabled public String label{get;set;}
        @AuraEnabled public String value{get;set;}
        // Constructor
        public Options(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }
}