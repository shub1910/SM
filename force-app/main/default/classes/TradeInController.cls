public without sharing class TradeInController {
    
    @AuraEnabled
    public static Id createTradeInRecordExisting(sObject tradeInRecord, List<filesWrapper> filesData) {
        try{
            insert tradeInRecord;
            Map<String,filesWrapper> fwMap = new Map<String,filesWrapper>();
            for(filesWrapper fw : filesData){
                fwMap.put(fw.documentId,fw);
            }
            return tradeInRecord.Id;
        }catch(Exception e){
            System.debug('Error: ' + e.getMessage() + '\nStackTrace: ' + e.getStackTraceString());
            throw new AuraHandledException('Error: ' + e.getMessage());
        }
    }
    
    
    @AuraEnabled
    public static Id createTradeInRecord(sObject tradeInRecord, List<filesWrapper> filesData) {
        try{
            insert tradeInRecord;
            Map<String,filesWrapper> fwMap = new Map<String,filesWrapper>();
            for(filesWrapper fw : filesData){
                fwMap.put(fw.documentId,fw);
            }
            System.debug('Tradein Id '+ tradeInRecord.Id);
            Id tradeinId = tradeInRecord.Id;
            if (tradeinId != NULL) {
                Id leadId = createLead(tradeinId);
                Id accountId = createAccount(tradeinId,leadId);
                // Now associate the Account with the TradeIn record
                Trade_In__c updatedTradeIn = (Trade_In__c) tradeInRecord;
                updatedTradeIn.Account__c = accountId;
                System.debug('Tradein Account' + updatedTradeIn.Account__c);
                updatedTradeIn.Lead__c = leadId;
                System.debug('Tradein Lead ' + updatedTradeIn.Lead__c);
                
                update updatedTradeIn;
            }
            return tradeInRecord.Id;
        }catch(Exception e){
            System.debug('Error: ' + e.getMessage() + '\nStackTrace: ' + e.getStackTraceString());
            throw new AuraHandledException('Error: ' + e.getMessage());
        }
    }
    
    
    
    @AuraEnabled
    public static Id createAccount(Id tradeId, Id leadId) {
        try {
            
            // Query Trade_In__c with all the relevant fields
            Trade_In__c trd = [
                SELECT Id, 
                Type__c,
                Company_Name__c,
                First_Name__c, 
                Middle_Name__c, 
                Last_Name__c, 
                All_Cities__c, 
                Country_of_Residence__c, 
                Nationality__c, 
                Mobile__c, 
                Email_Address__c, 
                Arabic_First_Name__c, 
                Arabic_Last_Name__c, 
                Arabic_Middle_Name__c, 
                Address_Line_1__c, 
                Address_Line_2__c, 
                Arabic_Address_Line_1__c, 
                Arabic_Address_Line_2__c, 
                Postal_Code__c, 
                Country_Code__c, 
                National_ID_Emirates_ID__c, 
                National_ID_Emirates_ID_Issue_Date__c, 
                National_ID_Emirates_ID_Expiry_Date__c, 
                Passport_No__c, 
                Passport_Issue_Date__c, 
                Passport_Expiry_Date__c
                FROM Trade_In__c 
                WHERE Id = :tradeId 
                LIMIT 1
            ];
            
            System.debug('TRD type ' + trd.Type__c);
            // Get RecordType Ids
            Map<String, Id> recordTypeMap = new Map<String, Id>();
            for (RecordType rt : [SELECT Id, Name FROM RecordType WHERE SObjectType = 'Account']) {
                recordTypeMap.put(rt.Name, rt.Id);
            }
            
            Account acc = new Account();
            // Determine RecordType based on Type__c
            Id recordTypeId;
            if (trd.Type__c == 'Individual') {
                System.debug('Individual');
                recordTypeId = recordTypeMap.get('Person Account'); // Ensure the record type name matches your org's configuration
                acc.FirstName = trd.First_Name__c;
                acc.MiddleName = trd.Middle_Name__c;
                acc.LastName = trd.Last_Name__c;
                acc.Arabic_First_Name__c = trd.Arabic_First_Name__c;
                acc.Arabic_Last_Name__c = trd.Arabic_Last_Name__c;
                // acc.Name = trd.First_Name__c + ' ' + trd.Last_Name__c; // Required for insertion
                // acc.Arabic_Middle_Name__c = trd.Arabic_Middle_Name__c;
                acc.PersonEmail = trd.Email_Address__c;
            } else if (trd.Type__c == 'Corporate') {
                System.debug('Corporate');
                recordTypeId = recordTypeMap.get('Business Account');
                acc.Name = trd.Company_Name__c;
            }
            System.debug('Account ' + acc.Name);
            acc.City__c = trd.All_Cities__c;
            acc.Country_of_Residence__c = trd.Country_of_Residence__c;
            acc.Nationality__c = trd.Nationality__c;
            acc.Mobile_Number__c = trd.Mobile__c;
            acc.Email_Address__c = trd.Email_Address__c;
            acc.Address_Line_1__c = trd.Address_Line_1__c;
            acc.Address_Line_2__c = trd.Address_Line_2__c;
            acc.Arabic_Address_Line_1__c = trd.Arabic_Address_Line_1__c;
            acc.Arabic_Address_Line_2__c = trd.Arabic_Address_Line_2__c;
            acc.Postal_Code__c = trd.Postal_Code__c;
            acc.Mobile_Country_Code__c = trd.Country_Code__c;
            acc.EID_Number__c = trd.National_ID_Emirates_ID__c;
            acc.EID_Issue_Date__c = trd.National_ID_Emirates_ID_Issue_Date__c;
            acc.EID_Expiry_Date__c = trd.National_ID_Emirates_ID_Expiry_Date__c;
            acc.Passport_Number__c = trd.Passport_No__c;
            acc.Passport_Issue_Date__c = trd.Passport_Issue_Date__c;
            acc.Passport_Expiry_Date__c = trd.Passport_Expiry_Date__c;
            System.debug('Account ' + acc);
            // Insert Account record
            insert acc;
            
            System.debug('Account Created: ' + acc);
            
            Lead ld = [SELECT Id, Account__c FROM Lead WHERE Id = :leadId LIMIT 1];
            ld.Account__c = acc.Id;
            update ld;
            System.debug('Lead Update ');
            // Return the Account Id
            return acc.Id;
        } catch (Exception e) {
            throw new AuraHandledException('Error in creating Account: ' + e.getMessage());
        }
    }
    
    
    
    @AuraEnabled
    public static Id createLead(Id tradeId) {
        try {
            // Retrieve the Trade_In__c record
            Trade_In__c trd = [
                SELECT Id, 
                Type__c,
                Company_Name__c,
                First_Name__c, 
                Middle_Name__c, 
                Last_Name__c, 
                All_Cities__c, 
                Country_of_Residence__c, 
                Nationality__c, 
                Mobile__c, 
                Email_Address__c, 
                Arabic_First_Name__c, 
                Arabic_Last_Name__c, 
                Arabic_Middle_Name__c, 
                Address_Line_1__c, 
                Address_Line_2__c, 
                Arabic_Address_Line_1__c, 
                Arabic_Address_Line_2__c, 
                Postal_Code__c, 
                Country_Code__c, 
                National_ID_Emirates_ID__c, 
                National_ID_Emirates_ID_Issue_Date__c, 
                National_ID_Emirates_ID_Expiry_Date__c, 
                Passport_No__c, 
                Passport_Issue_Date__c, 
                Passport_Expiry_Date__c
                FROM Trade_In__c 
                WHERE Id = :tradeId 
                LIMIT 1
            ];
            
            if (trd == null) {
                throw new AuraHandledException('Trade_In__c record not found for the provided Id.');
            }
            
            Lead newLead = new Lead();
            
            // Retrieve Record Types for Lead
            Map<String, Id> recordTypeMap = new Map<String, Id>();
            for (RecordType rt : [SELECT Id, Name FROM RecordType WHERE SObjectType = 'Lead']) {
                recordTypeMap.put(rt.Name, rt.Id);
            }
            
            // Assign Record Type based on Trade_In__c Type__c
            if (trd.Type__c == 'Individual') {
                if (recordTypeMap.containsKey('Person Lead')) {
                    newLead.RecordTypeId = recordTypeMap.get('Person Lead');
                } else {
                    throw new AuraHandledException('Person Lead record type not found.');
                }
            } else if (trd.Type__c == 'Corporate') {
                if (recordTypeMap.containsKey('Business Lead')) {
                    newLead.RecordTypeId = recordTypeMap.get('Business Lead');
                } else {
                    throw new AuraHandledException('Business Lead record type not found.');
                }
            }
            
            // Check for existing Leads
            List<Lead> existingLeads = [
                SELECT Id, Email, MobilePhone 
                FROM Lead 
                WHERE Email = :trd.Email_Address__c 
                OR MobilePhone = :trd.Mobile__c 
                LIMIT 1
            ];
            
            if (!existingLeads.isEmpty()) {
                System.debug('Matching Lead Found: ' + existingLeads[0]);
                return existingLeads[0].Id; // Return the existing Lead Id
            } else {
                // Create a new Lead
                newLead.FirstName = trd.First_Name__c;
                newLead.LastName = trd.Last_Name__c;
                newLead.MiddleName = trd.Middle_Name__c;
                newLead.Email = trd.Email_Address__c;
                newLead.MobilePhone = trd.Mobile__c;
                newLead.LeadSource = 'Self';
                newLead.Arabic_First_Name__c = trd.Arabic_First_Name__c;
                newLead.Arabic_Last_Name__c = trd.Arabic_Last_Name__c;
                newLead.Nationality__c = trd.Nationality__c;
                newLead.Arabic_Nationality__c = trd.Nationality__c;
                newLead.Mobile_Country_Code__c = trd.Country_Code__c;
                newLead.Passport__c = trd.Passport_No__c;
                newLead.Status = 'New';
                newLead.Address_Line_1__c = trd.Address_Line_1__c;
                newLead.Address_Line_2__c = trd.Address_Line_2__c;
                newLead.Arabic_Address_Line_1__c = trd.Arabic_Address_Line_1__c;
                newLead.Arabic_Address_Line_2__c = trd.Arabic_Address_Line_2__c;
                newLead.National_Id__c = trd.National_ID_Emirates_ID__c;
                newLead.City__c = trd.All_Cities__c;
                newLead.Country_of_Residence__c = trd.Country_of_Residence__c;
                newLead.Postal_Code__c = trd.Postal_Code__c;
                newLead.National_ID_Issue_Date__c = trd.National_ID_Emirates_ID_Issue_Date__c;
                newLead.National_Id_Expiry_Date__c = trd.National_ID_Emirates_ID_Expiry_Date__c;
                newLead.Passport_Issue_Date__c = trd.Passport_Issue_Date__c;
                newLead.Passport_Expiry_Date__c = trd.Passport_Expiry_Date__c;
                
                insert newLead; // Insert the new Lead
                return newLead.Id; // Return the new Lead Id
            }
        } catch (Exception e) {
            System.debug('Error in createLead method: ' + e.getMessage());
            throw new AuraHandledException('Error in creating Lead: ' + e.getMessage());
        }
    }
    
    
    @AuraEnabled(cacheable=true)
    public static List<Account> findAccounts(String searchTerm) {
        // Retrieve Account record types for 'Person Account' and 'Business Account'
        Set<Id> validRecordTypeIds = new Set<Id>();
        for (RecordType rt : [SELECT Id, Name FROM RecordType WHERE SObjectType = 'Account' AND (Name = 'Person Account' OR Name = 'Business Account')]) {
            validRecordTypeIds.add(rt.Id);
        }
        // Query accounts with matching criteria
        return [
            SELECT Id, Name 
            FROM Account 
            WHERE Name LIKE :('%' + searchTerm + '%')
            AND RecordTypeId IN :validRecordTypeIds
            AND Status__c = 'Active'
            LIMIT 10
        ];
    }
    @AuraEnabled(cacheable=true)
    public static List<Lead> findLeads(String searchTerm) {
        // Query leads with matching criteria (you can modify this based on your needs)
        return [
            SELECT Id, Name 
            FROM Lead 
            WHERE Name LIKE :('%' + searchTerm + '%')
            AND Status = 'New'
            AND MobilePhone != null
            AND Mobile_Country_Code__c != null
            AND Email != null
            AND Duplicate_Lead__c = false
            LIMIT 10
        ];
    }
    
    @AuraEnabled(cacheable=true)
    public static List<String> getAccPicklistValues(String fieldName) {
        List<String> picklistValues = new List<String>();
        Schema.DescribeFieldResult fieldResult = Account.SObjectType.getDescribe().fields.getMap().get(fieldName).getDescribe();
        List<Schema.PicklistEntry> picklistEntries = fieldResult.getPicklistValues();
        for (Schema.PicklistEntry entry : picklistEntries) {
            picklistValues.add(entry.getLabel());
        }
        return picklistValues;
    }
    
    @AuraEnabled(cacheable=true)
    public static List<String> getLeadPicklistValues(String fieldName) {
        List<String> picklistValues = new List<String>();
        Schema.DescribeFieldResult fieldResult = Lead.SObjectType.getDescribe().fields.getMap().get(fieldName).getDescribe();
        List<Schema.PicklistEntry> picklistEntries = fieldResult.getPicklistValues();
        for (Schema.PicklistEntry entry : picklistEntries) {
            picklistValues.add(entry.getLabel());
        }
        return picklistValues;
    }
    
    @AuraEnabled
    public static Lead getRelatedLead(Id accountIdLead) {
        try {
            return [SELECT Id FROM Lead WHERE Account__c = :accountIdLead LIMIT 1];
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching Associated Lead details: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static Account getAccountDetails(Id accountId) {
        try {
            return [SELECT FirstName, LastName, MiddleName, Email_Address__c, PersonEmail, Address_Line_1__c,Address_Line_2__c,Arabic_Address_Line_1__c,Arabic_Address_Line_2__c, Mobile_Country_Code__c,Mobile_Number__c,Passport_Number__c,Country_of_Residence__c,All_Cities__c,EID_Number__c,EID_Issue_Date__c,EID_Expiry_Date__c,Postal_Code__c,Passport_Issue_Date__c,Passport_Expiry_Date__c
                    FROM Account WHERE Id = :accountId LIMIT 1];
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching account details: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static Lead getLeadDetails(Id leadId) {
        try {
            return [SELECT FirstName, LastName, MiddleName, Account__c, Email, Address_Line_1__c,Address_Line_2__c,Arabic_Address_Line_1__c,Arabic_Address_Line_2__c, Mobile_Country_Code__c,City,Country_of_Residence__c, MobilePhone,Passport__c,LeadSource,Status,Trade_License_Number__c,National_Id__c,National_ID_Issue_Date__c, National_Id_Expiry_Date__c,Postal_Code__c,Passport_Issue_Date__c,Passport_Expiry_Date__c
                    FROM Lead WHERE Id = :leadId LIMIT 1];
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching Lead details: ' + e.getMessage());
        }
    }
    
    
    @AuraEnabled
    public static String getContentVersionId(String documentId) {
        try {
            ContentDocument contentDocument = [
                SELECT LatestPublishedVersionId
                FROM ContentDocument
                WHERE Id = :documentId
                LIMIT 1
            ];
            return contentDocument.LatestPublishedVersionId;
        } catch (Exception e) {
            System.debug('Error fetching ContentVersionId: ' + e.getMessage());
            throw new AuraHandledException('Failed to fetch ContentVersionId. Please try again later.');
        }
    }
    
    
    public class filesWrapper {
        @AuraEnabled
        public String documentId;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String label;
    }
}