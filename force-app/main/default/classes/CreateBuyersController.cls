/* Description - this class is creating Buyer records it gets from lwc CreateLeadsChild, and also returns list of the same after insertion to the same lwc.
* Date - 08/12/2023
* Author - Harshal
*/
public without sharing class CreateBuyersController {
    
    @auraenabled
    public static list<Lead> findDuplicateLead(lead leadObj){
        
        list<Lead> duplicateLead = [SELECT Id,MobilePhone,FirstName,LastName,OwnerId FROM Lead WHERE MobilePhone = :leadObj.MobilePhone];
        if(!duplicateLead.isEmpty())
            return duplicateLead;
        else
            return null;
    }
    
    public static list<Account> findDuplicateAccount(string nationality, string passport){
        list<Account> duplicateAccounts = [SELECT Id,Nationality__c,Passport_Number__c  FROM Account WHERE Passport_Number__c = :passport AND Nationality__c = :nationality];
        if(!duplicateAccounts.isEmpty())
            return duplicateAccounts;
        else
            return new list<Account>();
    }
    
    @AuraEnabled(cacheable=true)
    public static List<Account> searchAccounts(String searchTerm) {
        return [SELECT Id, Name FROM Account WHERE Name LIKE :('%' + searchTerm + '%') ORDER BY Name LIMIT 10];
    }

    @AuraEnabled(cacheable = true)
    public static Map<String, String> getArabicNationalities(){
        try {
            Map<String, String> nationalityMap = new Map<String, String>();
            for (Arabic_Nationality__mdt metadata : Arabic_Nationality__mdt.getAll().values()) {
                nationalityMap.put(metadata.English__c, metadata.Arabic__c);
            }
            return nationalityMap;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static lead CreateLead(lead leadObj,string InterestedProjectId){
        try{
            // leadObj.Not_to_Trigger_Auto_Assignment_Rule__c = true;
            if(InterestedProjectId != null || InterestedProjectId != ''){
                leadObj.Interested_Project__c = InterestedProjectId;
            }
            
              // Map English to Arabic names from custom metadata
            Map<String, String> nationalityMap = new Map<String, String>();
            for (Arabic_Nationality__mdt metadata : Arabic_Nationality__mdt.getAll().values()) {
                nationalityMap.put(metadata.English__c, metadata.Arabic__c);
            }
            // Check if the Lead's Nationality__c matches the English__c field
            if (leadObj.Nationality__c != null && nationalityMap.containsKey(leadObj.Nationality__c)) {
                leadObj.Arabic_Nationality__c = nationalityMap.get(leadObj.Nationality__c);
                System.debug('Arabic Nationality ' + leadObj.Arabic_Nationality__c);
            }   
            
            list<Account> duplicateAccounts = findDuplicateAccount(leadObj.Nationality__c,leadObj.Passport__c);
            upsert leadObj;
            return leadObj;
        }
        catch (Exception e) {
        throw new AuraHandledException(e.getMessage());
         }
    }
    
    public static Lead generateLeadFromBuyer(Buyer__c buy ,BuyerWrapper byerWrp){
        
        try {
            // List<Lead> leadList = [SELECT Id,]

            // List<Lead> leadList = [SELECT Id FROM lead WHERE Duplicate_Lead__c = FALSE AND (Email != null AND Email =:buy.Email__c) OR (MobilePhone != null AND MobilePhone =:buy.Mobile__c AND Mobile_Country_Code__c =:buy.Country_Code__c)];
            // if(leadList != null && !leadList.isEmpty()) return leadList[0];
            Lead l = new Lead();
            l.Nationality__c = buy.Nationality__c;
            l.UAE_Resident__c = buy.UAE_Residence__c;
            l.FirstName = buy.First_Name__c;
            l.LastName = buy.Last_Name__c;
            l.Email = buy.Email__c;
            l.MobilePhone = buy.Mobile__c;
            l.Mobile_Country_Code__c = buy.Country_Code__c;
            l.Company = buy.Company__c;
            l.Company_Registration_Date__c = buy.Company_Registration_Date__c;
            l.Company_Registration_Place__c = buy.Company_Registration_Place__c;
            l.Trade_License_Number__c = buy.Trade_License_Number__c;
            l.Trade_License_Expiry_Date__c = buy.Trade_License_Expiry_Date__c;
            l.Arabic_First_Name__c = buy.First_Name_Arabic__c;
            l.Arabic_Last_Name__c = buy.Arabic_Last_Name__c;
            l.LeadSource = buy.Channel__c;
            if(String.isNotBlank(buy.Platform_Source__c)) {
                l.Platform_Source__c = buy.Platform_Source__c;
                l.Medium__c = buy.Medium__c;
            }
            l.UAE_Resident__c = buy.UAE_Residence__c;
            l.Passport__c = buy.Passport_Number__c;
            l.Passport_Expiry_Date__c = buy.Passport_Expiry_Date__c;
            l.Passport_Issue_Date__c = buy.Passport_Issue_Date__c; 
            l.National_Id__c = String.isNotBlank(buy.Emirates_ID__c) ? buy.Emirates_ID__c : buy.Visa_Number__c;
            l.National_Id_Expiry_Date__c = buy.Emirates_ID_Expiry_Date__c != null ? buy.Emirates_ID_Expiry_Date__c : buy.Visa_Expiry_Date__c;
            l.National_ID_Issue_Date__c = buy.EId_Issue_Date__c != null ? buy.EId_Issue_Date__c : buy.Visa_Issue_Date__c;
            l.Country_of_Residence__c = buy.Country_of_Residence__c;
            l.Country_of_Registration__c = buy.Country_of_Registration__c;
            l.Remarks_Box__c = buy.Remarks__c;
            l.Authorized_Person_Designation__c = buy.Authorized_Person_Designation__c;
            l.Campaign__c = (byerWrp != null && byerWrp.campaign != null) ? byerWrp.campaign : null;

            l.Status = 'Qualified';
            insert l;
            return l;
        } catch(exception ex) {
            System.debug('error at lead creation: '+ex.getlinenumber()+'  :  '+ex.getMessage());
            return null;
        }
        
    }

    
    @AuraEnabled
    public static list<string> getDependantValuesOfLeadSource(string sourceValue){
        map<string, set<string>> controllingInfo = new map<string, set<string>>();
        Schema.SObjectType objType = Schema.getGlobalDescribe().get('Lead');
        Schema.DescribeSObjectResult describeResult = objType.getDescribe();
        Schema.DescribeFieldResult controllingFieldInfo = describeResult.fields.getMap().get('LeadSource').getDescribe();
        Schema.DescribeFieldResult dependentFieldInfo = describeResult.fields.getMap().get('Platform_Source__c').getDescribe();
        List<Schema.PicklistEntry> controllingValues = controllingFieldInfo.getPicklistValues();
        List<Schema.PicklistEntry> dependentValues = dependentFieldInfo.getPicklistValues();
        for(Schema.PicklistEntry currControllingValue : controllingValues){
            controllingInfo.put(currControllingValue.getValue(), new Set<String>());
        }
        for(Schema.PicklistEntry currDependentValue : dependentValues){
            String jsonString = JSON.serialize(currDependentValue);
            MyPickListInfo info = (MyPickListInfo) JSON.deserialize(jsonString, MyPickListInfo.class);
            String hexString = EncodingUtil.convertToHex(EncodingUtil.base64Decode(info.validFor));
            Integer baseCount = 0;
            for(Integer curr : hexString.getChars()){
                Integer val = (curr >= 65)?(curr - 65 + 10):(curr - 48);
                    if((val & 8) == 8){
                        controllingInfo.get(controllingValues[baseCount + 0].getValue()).add(currDependentValue.getLabel());
                    }
                if((val & 4) == 4){
                    controllingInfo.get(controllingValues[baseCount + 1].getValue()).add(currDependentValue.getLabel());
                }
                if((val & 2) == 2){
                    controllingInfo.get(controllingValues[baseCount + 2].getValue()).add(currDependentValue.getLabel());
                }
                if((val & 1) == 1){
                    controllingInfo.get(controllingValues[baseCount + 3].getValue()).add(currDependentValue.getLabel());
                }
                baseCount += 4;
            }
            System.debug('controllingInfo '+controllingInfo);
        }
        set<string> pickLists = new set<string>();
        list<string> pickListss = new list<string>();
        for(set<string> s : controllingInfo.values()){
            if(controllingInfo.containsKey(sourceValue)){
                pickLists = (controllingInfo.get(sourceValue));
            }
        }
        pickListss.addAll(pickLists);
        System.debug('ssssss > '+pickLists);
        if(!pickListss.isEmpty())
            return pickListss;
        else
            return null;
    }         
    
    @AuraEnabled
    public static list<string> getDependantValuesOfPlatformSource(string sourceValue){
        map<string, set<string>> controllingInfo = new map<string, set<string>>();
        Schema.SObjectType objType = Schema.getGlobalDescribe().get('Lead');
        Schema.DescribeSObjectResult describeResult = objType.getDescribe();
        Schema.DescribeFieldResult controllingFieldInfo = describeResult.fields.getMap().get('Platform_Source__c').getDescribe();
        Schema.DescribeFieldResult dependentFieldInfo = describeResult.fields.getMap().get('Medium__c').getDescribe();
        List<Schema.PicklistEntry> controllingValues = controllingFieldInfo.getPicklistValues();
        List<Schema.PicklistEntry> dependentValues = dependentFieldInfo.getPicklistValues();
        for(Schema.PicklistEntry currControllingValue : controllingValues){
            controllingInfo.put(currControllingValue.getValue(), new Set<String>());
        }
        for(Schema.PicklistEntry currDependentValue : dependentValues){
            String jsonString = JSON.serialize(currDependentValue);
            MyPickListInfo info = (MyPickListInfo) JSON.deserialize(jsonString, MyPickListInfo.class);
            String hexString = EncodingUtil.convertToHex(EncodingUtil.base64Decode(info.validFor));
            Integer baseCount = 0;
            for(Integer curr : hexString.getChars()){
                Integer val = (curr >= 65)?(curr - 65 + 10):(curr - 48);
                    if((val & 8) == 8){
                        controllingInfo.get(controllingValues[baseCount + 0].getValue()).add(currDependentValue.getLabel());
                    }
                if((val & 4) == 4){
                    controllingInfo.get(controllingValues[baseCount + 1].getValue()).add(currDependentValue.getLabel());
                }
                if((val & 2) == 2){
                    controllingInfo.get(controllingValues[baseCount + 2].getValue()).add(currDependentValue.getLabel());
                }
                if((val & 1) == 1){
                    controllingInfo.get(controllingValues[baseCount + 3].getValue()).add(currDependentValue.getLabel());
                }
                baseCount += 4;
            }
            System.debug('controllingInfo '+controllingInfo);
        }
        set<string> pickLists = new set<string>();
        list<string> pickListss = new list<string>();
        for(set<string> s : controllingInfo.values()){
            if(controllingInfo.containsKey(sourceValue)){
                System.debug('here');
                pickLists = (controllingInfo.get(sourceValue));
            }
        }
        System.debug('pickLists '+pickLists);
        pickListss.addAll(pickLists);
        System.debug('ssssss > '+pickLists);
        if(!pickListss.isEmpty())
            return pickListss;
        else
            return null;
    }
    
    public class MyPickListInfo{
        public String validFor;
    }
    @AuraEnabled
    public static Map<String, Object> getDataFromEOI(Id eoiId){
        Map<String, Object> result = new Map<String, Object>();
        try{

            EOI__c eoi = [SELECT Id, Lead__c, Agency_Name__c, Agent__c FROM EOI__c WHERE Id = :eoiId LIMIT 1];
            result.put('leadId', eoi.Lead__c);
            result.put('unregistredAgency', eoi.Agent__c);
            result.put('agencyId', eoi.Agency_Name__c);
            result.put('issuccess', true);

            return result;
        }
        catch(exception e){
            result.put('issuccess', false);
            result.put('error', e.getMessage());
            return result;
        }
    }

    @AuraEnabled
    public static Id getLeadIdFromEOI(Id eoiId){
        try{

            EOI__c eoi = [SELECT Id, Lead__c FROM EOI__c WHERE Id = :eoiId LIMIT 1];
            return eoi.Lead__c;
        }
        catch(exception e){
            return null;
        }
    }

    // MS - V1.2
    @AuraEnabled
    public static Lead getLeadFromEOI(Id eoiId){
        
        EOI__c eoiRec = [SELECT Id, Agency_Employee__c, Agent__c, Agency_Name__c,Buyer_Type__c, Company_Name__c,Representative_First_Name__c,Passport_No__c,Passport_Expiry_Date__c,National_ID_Expiry_Date__c,Country_of_Residence__c,
            Email_Address__c, Last_Name__c, First_Name__c, Cities__c, Country__c, Mobile__c, Country_Code__c,National_ID_Number__c,Trade_License_Expiry_Date__c,Lead__c,Campaign__c,
            Postal_Code__c,Middle_Name__c,Representative_Middle_Name__c, Resident_Type__c, First_Applicant_Address__c, Company_Email__c,Trade_License_Number__c,Representative_Last_Name__c
        FROM EOI__c WHERE Id =: eoiId LIMIT 1];


        Lead lead = getSelectedLead(eoiRec.Lead__c);
         
        lead.Agency__c = eoiRec.Agent__c;
        lead.Company = eoiRec.Company_Name__c;
        lead.Email = eoiRec.Email_Address__c != null ? eoiRec.Email_Address__c : eoiRec.Company_Email__c;
        lead.LastName = eoiRec.Last_Name__c !=null ? eoiRec.Last_Name__c : eoiRec.Representative_Last_Name__c;
        lead.FirstName = eoiRec.First_Name__c !=null ? eoiRec.First_Name__c : eoiRec.Representative_First_Name__c;
        lead.MiddleName = eoiRec.Middle_Name__c !=null ? eoiRec.Middle_Name__c : eoiRec.Representative_Middle_Name__c;
        lead.Campaign__c = eoiRec.Campaign__c !=null ? eoiRec.Campaign__c : lead.Campaign__c;
        lead.City__c = eoiRec.Cities__c;
        lead.City = eoiRec.Cities__c;
        lead.MobilePhone = eoiRec.Mobile__c;
        lead.Passport_Expiry_Date__c = eoiRec.Passport_Expiry_Date__c;
        lead.Passport__c = eoiRec.Passport_No__c;
        lead.National_Id_Expiry_Date__c = eoiRec.National_ID_Expiry_Date__c;
        lead.Postal_Code__c = eoiRec.Postal_Code__c;
        lead.PostalCode = eoiRec.Postal_Code__c;
        lead.Nationality__c=  eoiRec.Country__c;
        lead.Country_of_Residence__c = eoiRec.Country_of_Residence__c;
        if(lead.Country_of_Residence__c =='United Arab Emirates' || eoiRec.Resident_Type__c == 'UAE' ){
            lead.UAE_Resident__c = true;
        }
        lead.Trade_License_Expiry_Date__c = eoiRec.Trade_License_Expiry_Date__c;
        lead.Mobile_Country_Code__c = eoiRec.Country_Code__c;
        lead.Address_Line_1__c = eoiRec.First_Applicant_Address__c;
        lead.Trade_License_Number__c = eoiRec.Trade_License_Number__c;
        lead.National_Id__c  =eoiRec.National_ID_Number__c ; 

        return lead;

     }


    
    @AuraEnabled
    public static Map<String, String> getLeadNameFromEOI(Id eoiId) {
        // Query EOI__c and fetch related Lead__c details
        EOI__c eoiRecord = [
            SELECT Lead__r.Id, Lead__r.Name
            FROM EOI__c
            WHERE Id = :eoiId
            LIMIT 1
        ];
        
        // Prepare result map
        if (eoiRecord.Lead__r != null) {
            Map<String, String> leadDetails = new Map<String, String>();
            leadDetails.put('Id', eoiRecord.Lead__r.Id);
            leadDetails.put('Name', eoiRecord.Lead__r.Name);
            return leadDetails;
        }
        return null; // No Lead associated
    }

    //  Tradein

    @AuraEnabled
    public static Map<String, String> getLeadNameFromTradin(Id tradeinId) {
        Trade_in__c tradin = [SELECT Id, Lead__r.Id, Lead__r.Name FROM Trade_in__c WHERE Id = :tradeinId LIMIT 1
        ];

        if (tradin.Lead__r != null) {
            Map<String, String> leadDetails = new Map<String, String>();
            leadDetails.put('Id', tradin.Lead__r.Id);
            leadDetails.put('Name', tradin.Lead__r.Name);
            return leadDetails;
        }
        return null; // No Lead associated
    }
    
    @AuraEnabled
    public static Lead getSelectedLead(string leadId){
        try{
            list<Lead> lstLead = [SELECT Id, Name, Agency__c, Unregistered_Broker_Name__c, FirstName, LastName,MiddleName, Email, Mobile_Country_Code__c, MobilePhone, Nationality__c, Arabic_First_Name__c, Trade_License_Expiry_Date__c,
                                  Arabic_Last_Name__c, LeadSource, Medium__c, Platform_Source__c ,Country_of_Residence__c,Country_of_Registration__c,Company, National_Id_Issue_Date__c,Middle_Name__c,
                                  Trade_License_Number__c, Arabic_Company_Name__c,Authorized_Person_Name__c,Date_Of_Birth__c,Company_Registration_Date__c,Company_Registration_Place__c,
                                  Authorized_Person_Designation__c, Passport__c, Passport_Expiry_Date__c, National_Id__c, National_Id_Expiry_Date__c,Passport_Issue_Date__c,Campaign__c,
                                  Address_Line_1__c,Address_Line_2__c,Arabic_Address_Line_1__c,Arabic_Address_Line_2__c,City__c,Postal_Code__c
                                  FROM Lead 
                                  WHERE Id = :leadId ];
            return lstLead[0];
        } catch(exception e){
            return null;
        }
    }

    public static list<BuyerWrapper> insertBuyersData(list<BuyerWrapper> buyers , String salesBookingId){ 
        return insertBuyersData(buyers, salesBookingId, false);
    }

    // public static list<BuyerWrapper> insertBuyersData(list<BuyerWrapper> buyers , List<Sales_Booking__c> bookings){
    public static void insertBuyersData(list<BuyerWrapper> buyers , List<Sales_Booking__c> bookings){  //BulkBookingQueueableHandler  //My availability - Second time after Booking are created
        List<Id> SBIds  = new  List<Id>();
        for (Sales_Booking__c objSB :bookings) {
            SBIds.add(objSB.Id);
        }
        System.debug('Sales booking Ids ==> '+ SBIds);
        boolean  allowAccountCreation =true;
        insertBuyersDataforBulk(buyers, SBIds, false,allowAccountCreation); //K1
        // return insertBuyersDataforBulk(buyers, SBIds, false);
    }

    @AuraEnabled                                                                                                               //K1
    public static void insertBuyersDataforBulk(list<BuyerWrapper> buyers , List<Id> SBIds, Boolean iscreateleadwithbuyer , boolean allowAccountCreation) { //CrmCreateSalesBookingFromDERController
        try { 
        
            string buyerLeadId;
            list<Buyer__c> lstBuyersToUpsert = new list<Buyer__c>();
            Lead leadtoinsert;
            Set<Id> existingBuyerIds = new Set<Id> ();
            for (Id salesBookingId :SBIds) {
                Integer buyerNo = 0;
                for(BuyerWrapper buyer :buyers) {
                    Buyer__c buy = new Buyer__c();
                    if(!existingBuyerIds.contains(buyer.Id)) {
                        existingBuyerIds.add(buyer.Id);
                        buy.Id = buyer.Id;
                    }
                    buy.Buyer_Seq__c = buyer.primaryParty ?  'PB' : 'JB' + String.valueOf(buyerNo); 
                    buy.Sales_Booking__c = salesBookingId;
                    buy.Name = buyer.buyerName;
                    buy.First_Name__c = buyer.firstName;
                    buy.Last_Name__c = buyer.lastName;
                    buy.Mobile__c = buyer.mobile;
                    buy.Country_Code__c = buyer.countryCode;
                    buy.Email__c = buyer.email;
                    buy.Primary_Party__c = buyer.primaryParty;
                    buy.Buyer_Type__c = buyer.buyerType;
                    buy.Company__c = buyer.company;
                    buy.Company_Registration_Date__c = buyer.companyRegistrationDate;
                    buy.Company_Registration_Place__c = buyer.companyRegistrationPlace;
                    buy.Ownership_Percentage__c = buyer.ownershipPercentage;
                    buy.UAE_Residence__c = (buyer.uaeResidence != null ) ? boolean.valueOf(buyer.uaeResidence) : false;
                    buy.Passport_Number__c = buyer.passportNumber;
                    buy.Passport_Expiry_Date__c = buyer.passportExpiryDate;
                    buy.Emirates_ID_Expiry_Date__c = buyer.emiratesIdExpiryDate;
                    buy.Country_of_Residence__c = buyer.countryOfResidence;
                    buy.Emirates_ID__c = buy.National_ID__c = buyer.visaNumber!=null? buyer.visaNumber: buyer.emirateID;
                    buy.Emirates_ID_Expiry_Date__c = buyer.visaExpiryDate;
                    buy.National_Expiry_Date__c = buyer.visaExpiryDate;
                    buy.EId_Issue_Date__c = buyer.visaIssueDate;
                    buy.Visa_Expiry_Date__c = buyer.visaExpiryDate;
                    buy.Visa_Number__c = buyer.visaNumber;
                    buy.Visa_Issue_Date__c = buyer.visaIssueDate;
                    buy.Country_of_Registration__c  = buyer.countryOfRegistration;
                    buy.First_Name_Arabic__c = buyer.arabicFirstName;
                    buy.Arabic_Last_Name__c = buyer.arabicLastName;
                    buy.Remarks__c = buyer.buyerRemarks;
                    buy.Trade_License_Expiry_Date__c = buyer.buyerTradeLicenseExpiryDate;
                    buy.Trade_License_Number__c = buyer.buyerTradeLicenseNumber;
                    buy.Authorized_Person_Designation__c = buyer.buyerAuthorizedPersonDesignation;
                    buy.Authorized_Person_Name__c = buyer.buyerAuthorizedPersonName;
                    buy.Nationality__c = buyer.buyerNation;
                    buy.Channel__c = buyer.buyerChanel ;
                    if(String.isNotBlank(buyer.buyerPlatformSource)) {
                        buy.Platform_Source__c = buyer.buyerPlatformSource;
                        buy.Medium__c = buyer.buyerMedium;
                    }
                    buy.Date_of_Birth__c = buyer.buyerDob;
                    buy.Address_Line_1__c = buyer.buyerAddressLine1;
                    buy.Address_Line_2__c = buyer.buyerAddressLine2;
                    buy.Address_Line_1_Arabic__c = buyer.buyerArabicAddLine1;
                    buy.Address_Line_2_Arabic__c = buyer.buyerArabicAddLine2;
                    buy.City__c = buyer.buyerCity;
                    buy.City_Arabic__c = buyer.buyerArabicCity;
                    buy.Postal_Code__c= buyer.buyerPostalCode;
                    buy.Passport_Issue_Date__c = buyer.passportIssueDate;
                    buy.Company_Trade_License_Registration_Type__c = buyer.companyRegistrationType;
                    buy.Middle_Name__c = buyer.middleName;
                    buy.Middle_Name_In_Arabic__c = buyer.arabicMiddleName;
                    buy.Status__c = 'Active';
                    if(buyer.leadId != ''){
                        buy.lead__c = buyer.leadId;
                        buyerLeadId = buyer.leadId;
                    }
                    if(leadtoinsert == null && iscreateleadwithbuyer != null && iscreateleadwithbuyer){
                        leadtoinsert = new Lead();
                        leadtoinsert = generateLeadFromBuyer(buy,buyer);
                        buy.lead__c = leadtoinsert.Id;
                    }
                    lstBuyersToUpsert.add(buy);
                    buyerNo++;
                }
            }
            
            if(!lstBuyersToUpsert.isEmpty()) UPSERT lstBuyersToUpsert;

            Map<String, Set<Id>> buyerMailWithIdsSet = new Map <String, Set<Id>> ();
            Map<String, Id> existingBuyerMailIdsMap = new Map<String, Id> ();

            for(Buyer__c buyer :lstBuyersToUpsert) {
                if(existingBuyerIds.contains(buyer.Id)) {
                    existingBuyerMailIdsMap.put(buyer.Email__c, buyer.Id);
                } else {
                    if(buyerMailWithIdsSet.containsKey(buyer.Email__c)) {
                        buyerMailWithIdsSet.get(buyer.Email__c).add(buyer.Id);
                    } else {
                        buyerMailWithIdsSet.put(buyer.Email__c, new Set<Id> {buyer.Id});
                    }
                }
            }
            

            Map<Id, Buyer__c> upsertedBuyers = new Map<Id, Buyer__c> ([SELECT Id, Email__c FROM Buyer__c WHERE Id IN :lstBuyersToUpsert]);
            //K1
            if(allowAccountCreation){
                system.debug('SBIds=='+SBIds);
                Map<id,Id > BuyerIdVsAccountIdMap = new Map<id,Id>();
                BuyerIdVsAccountIdMap =AccountUpsertAndSyncService.findCreateAccountForBuyer(SBIds);
                system.debug('BuyerIdVsAccountIdMap=='+BuyerIdVsAccountIdMap);
                AccountUpsertAndSyncService.UpdateAccounTo_BU_SB_CU(BuyerIdVsAccountIdMap);
            }
            //K1

            if(!existingBuyerIds.isEmpty()) {
                List<ContentDocumentLink> documentsOnExistingBuyers = [SELECT ContentDocumentId, LinkedEntityId FROM ContentDocumentLink WHERE LinkedEntityId IN:existingBuyerIds];
                Map<Id, Set<Id>> buyerWithDocIds = new Map<Id, Set<Id>> ();
                for(ContentDocumentLink cdl :documentsOnExistingBuyers) {
                    if(buyerWithDocIds.containsKey(cdl.LinkedEntityId)) {
                        buyerWithDocIds.get(cdl.LinkedEntityId).add(cdl.ContentDocumentId);
                    } else {
                        buyerWithDocIds.put(cdl.LinkedEntityId, new Set <Id> {cdl.ContentDocumentId});
                    }
                }

                List<ContentDocumentLink> newLinks = new List<ContentDocumentLink> ();
                for(Id existingBuyer :existingBuyerIds) {
                    if(upsertedBuyers.containsKey(existingBuyer) && upsertedBuyers.get(existingBuyer).Email__c != null){
                        
                    String emailId = upsertedBuyers.get(existingBuyer).Email__c;
                    System.debug('emailId ==>'+ emailId);

                    if(buyerMailWithIdsSet.containsKey(emailId)) {
                        for(Id newBuyerId :buyerMailWithIdsSet.get(emailId)) {
                            System.debug('newBuyerId ==>'+ newBuyerId);
                            for(Id contentDocId :buyerWithDocIds.get(existingBuyer)) {
                                System.debug('contentDocId ==>'+ contentDocId);
                                ContentDocumentLink newLink = new ContentDocumentLink();
                                newLink.ContentDocumentId = contentDocId;
                                newLink.LinkedEntityId = newBuyerId;
                                newLink.ShareType = 'V';
                                newLink.Visibility = 'AllUsers';
                                newLinks.add(newLink);                                                                
                            }
                        }
                    }
                }
            }
                if(!newLinks.isEmpty()) {
                    INSERT newLinks;
                }
            }
        } catch(exception e){
            string error ='Error in CreateBuyersController.insertBuyersDataforBulk=='+e.getMessage()+'==ON LINE=='+e.getLineNumber();
            system.debug(LoggingLevel.DEBUG, error); 
            Exception__c excepRec = new Exception__c();
            excepRec.Class_Name__c='CreateBuyersController';
            excepRec.Method_Name__c='insertBuyersDataforBulk';
            excepRec.Message__c = error;
            insert excepRec;
        }
    }

    @AuraEnabled
    public static list<BuyerWrapper> insertBuyersData(list<BuyerWrapper> buyers , String salesBookingId, Boolean iscreateleadwithbuyer){  //CreateLeads LWC My Availability -First Time , when only buyer is created  
        try{
            /*****************************************************************************************
             * Type_of_Customer__c => Buyer Type
             * Country_Of_Residence__c => Country Of Residence
             * Document_Type__c => Document Name
             * Person_Type__c ==> Nationality
             * Required__c => Required
             ******************************************************************************************/
            List<Mandaotry_Documents_Check__mdt > mandateDocumentLst = [SELECT Id, Type_of_Customer__c, Country_Of_Residence__c, Person_Type__c, Document_Type__c, Required__c
                                                                        FROM Mandaotry_Documents_Check__mdt];
            set<Id> buyerIds = new set<Id>();
            
            
            for(BuyerWrapper buyer :buyers) {
                System.debug('buyer '+buyer.Id);
                if(buyer.Id != '') buyerIds.add(buyer.Id);
            }
            System.debug( 'buyerIds > '+buyerIds);

            Map<Id, List<UploadDocumentWrapper>> buyerIdWithDocMap = new Map<Id, List<UploadDocumentWrapper>> ();
            if(!buyerIds.isEmpty()) {
                buyerIdWithDocMap = getBuyerFileMap(buyerIds);
            }

            map<Id,list<Document__c>> mapBuyerIdToDocuments = new map<Id,list<Document__c>>();
            if(!buyerIds.isEmpty()) {
                List<Document__c> documents = [SELECT Id, Name, buyer__c, buyer__r.Id, Document_Type__c, FileExtension__c, View_Document__c, File_URL__c FROM Document__c 
                                               WHERE Buyer__c IN :buyerIds];
                for(Document__c doc : documents) {
                    System.debug('docc '+doc.Buyer__c);
                    System.debug('docc '+(doc.Buyer__c != null));
                    if(doc.Buyer__c != null &&  mapBuyerIdToDocuments.containsKey(doc.Buyer__c)){
                        mapBuyerIdToDocuments.get(doc.Buyer__c).add(doc);
                    } else {
                        if(doc.Buyer__c != null) mapBuyerIdToDocuments.put(doc.Buyer__c,new list<Document__c>{doc});
                    }
                }
            }

            String buyerLeadId;
            list<Buyer__c> lstBuyersToUpsert = new list<Buyer__c>();
            Lead leadtoinsert;
            for(BuyerWrapper buyer : buyers) {
                Buyer__c buy = new Buyer__c();
                if(buyer.Id != '') buy.Id =  buyer.Id;
                if(salesBookingId != '') buy.Sales_Booking__c = salesBookingId;
                buy.Name = buyer.buyerName;
                buy.First_Name__c = buyer.firstName;
                buy.Last_Name__c = buyer.lastName;
                buy.Mobile__c = buyer.mobile;
                buy.Country_Code__c = buyer.countryCode;
                buy.Email__c = buyer.email;
                buy.Primary_Party__c = buyer.primaryParty;
                buy.Buyer_Type__c = buyer.buyerType;
                buy.Company__c = buyer.company;
                buy.Company_Registration_Date__c = buyer.companyRegistrationDate;
                buy.Company_Registration_Place__c = buyer.companyRegistrationPlace;
                buy.Ownership_Percentage__c = buyer.ownershipPercentage;
                buy.UAE_Residence__c = (buyer.uaeResidence != null ) ? boolean.valueOf(buyer.uaeResidence) : false;
                buy.Passport_Number__c = buyer.passportNumber;
                buy.Passport_Expiry_Date__c = buyer.passportExpiryDate;
                buy.Emirates_ID_Expiry_Date__c = buyer.emiratesIdExpiryDate;
                buy.National_Expiry_Date__c =buyer.emiratesIdExpiryDate; //K1
                system.debug('buyer.emiratesIdExpiryDate =='+buyer.emiratesIdExpiryDate +'=='+buy.Emirates_ID_Expiry_Date__c);
                buy.Visa_Expiry_Date__c = buyer.visaExpiryDate;
                system.debug('buyer.visaNumber =='+buyer.visaNumber +'=='+buyer.emirateID);
                buy.Visa_Number__c = buyer.visaNumber;
                buy.Visa_Issue_Date__c = buyer.visaIssueDate;
                buy.Emirates_ID__c = buyer.emirateID;
                buy.National_ID__c = buyer.emirateID; //K1
                   system.debug('buyer.emirateID =='+buyer.emirateID +'=='+ buy.National_ID__c);
                buy.Country_of_Residence__c = buyer.countryOfResidence;
                buy.Country_of_Registration__c  = buyer.countryOfRegistration;
                buy.First_Name_Arabic__c = buyer.arabicFirstName;
                buy.Arabic_Last_Name__c = buyer.arabicLastName;
                buy.Remarks__c = buyer.buyerRemarks;
                buy.Trade_License_Expiry_Date__c = buyer.buyerTradeLicenseExpiryDate;
                buy.Trade_License_Number__c = buyer.buyerTradeLicenseNumber;
                buy.Authorized_Person_Designation__c = buyer.buyerAuthorizedPersonDesignation;
                buy.Authorized_Person_Name__c = buyer.buyerAuthorizedPersonName;
                buy.Nationality__c = buyer.buyerNation;
                buy.Channel__c = buyer.buyerChanel ;
                if(String.isNotBlank(buyer.buyerPlatformSource)) {
                    buy.Platform_Source__c = buyer.buyerPlatformSource;
                    buy.Medium__c = buyer.buyerMedium;
                }
                buy.Date_of_Birth__c = buyer.buyerDob;
                buy.Address_Line_1__c = buyer.buyerAddressLine1;
                buy.Address_Line_2__c = buyer.buyerAddressLine2;
                buy.Address_Line_1_Arabic__c = buyer.buyerArabicAddLine1;
                buy.Address_Line_2_Arabic__c = buyer.buyerArabicAddLine2;
                buy.Company_Trade_License_Registration_Type__c = 'Free zone'; // static at the moment, to be mapped from UI by deepak.
                system.debug('buy.buyerCity=='+buyer.buyerCity);
                buy.City__c = buyer.buyerCity;
                system.debug('buy.City__c=='+buy.City__c);
                buy.City_Arabic__c = buyer.buyerArabicCity;
                buy.Postal_Code__c= buyer.buyerPostalCode;
                buy.Passport_Issue_Date__c = buyer.passportIssueDate;
                buy.Company_Trade_License_Registration_Type__c = buyer.companyRegistrationType;
                buy.Middle_Name__c = buyer.middleName;
                buy.Middle_Name_In_Arabic__c = buyer.arabicMiddleName;
                if(buyer.leadId != '') {
                    buy.lead__c = buyer.leadId;
                    buyerLeadId = buyer.leadId;
                }

                System.debug('buy before '+buy);
                if(leadtoinsert == null && iscreateleadwithbuyer != null && iscreateleadwithbuyer){
                    leadtoinsert = new Lead();
                    leadtoinsert = generateLeadFromBuyer(buy,buyer);
                    buy.lead__c = leadtoinsert.Id;
                }
                lstBuyersToUpsert.add(buy);
            }

            if(lstBuyersToUpsert.size() > 0 ) upsert lstBuyersToUpsert;

            list<BuyerWrapper> returnListOfBuyers = new list<BuyerWrapper>();
            for(Buyer__c data :lstBuyersToUpsert){
                BuyerWrapper accountObject = new BuyerWrapper();
                accountObject.buyerName = data.First_Name__c+' '+data.Last_Name__c;
                accountObject.firstName = data.First_Name__c;
                accountObject.LastName = data.Last_Name__c;
                accountObject.Email = data.Email__c;
                accountObject.mobile = data.mobile__c;
                accountObject.primaryParty = data.primary_Party__c;
                accountObject.countryCode = data.Country_Code__c;
                accountObject.buyerType = data.Buyer_Type__c;
                accountObject.company = data.Company__c;
                accountObject.ownershipPercentage = data.Ownership_Percentage__c;
                accountObject.uaeResidence = data.UAE_Residence__c;
                accountObject.passportCheck = !data.UAE_Residence__c;
                accountObject.passportNumber = data.Passport_Number__c;
                accountObject.passportExpiryDate = data.Passport_Expiry_Date__c;
                accountObject.emiratesIdExpiryDate = date.valueOf(data.Emirates_ID_Expiry_Date__c);
                accountObject.arabicFirstName = data.First_Name_Arabic__c;
                accountObject.arabicLastName = data.Arabic_Last_Name__c;
                accountObject.buyerRemarks = data.Remarks__c;
                accountObject.companyRegistrationPlace = data.Company_Registration_Place__c;
                accountObject.companyRegistrationDate = date.valueOf(data.Company_Registration_Date__c);
                accountObject.buyerTradeLicenseExpiryDate = date.valueOf(data.Trade_License_Expiry_Date__c);
                accountObject.buyerTradeLicenseNumber = data.Trade_License_Number__c;
                accountObject.buyerAuthorizedPersonDesignation = data.Authorized_Person_Designation__c;
                accountObject.buyerAuthorizedPersonName = data.Authorized_Person_Name__c;
                accountObject.visaExpiryDate = date.valueOf(data.Visa_Expiry_Date__c);
                accountObject.visaIssueDate = date.valueOf(data.Visa_Issue_Date__c);
                accountObject.visaNumber = data.Visa_Number__c;
                accountObject.emirateID = data.Emirates_ID__c; //K1
                system.debug('accountObject.emirateID =='+accountObject.emirateID );
                accountObject.countryOfResidence =data.Country_of_Residence__c;
                accountObject.buyerNation  = data.Nationality__c;
                accountObject.buyerChanel = data.Channel__c;
                accountObject.countryOfRegistration = data.Country_of_Registration__c;
                accountObject.Id = data.Id;
                accountObject.buyerAddressLine1 = data.Address_Line_1__c;
                accountObject.buyerAddressLine2 = data.Address_Line_2__c;
                accountObject.buyerArabicAddLine1 = data.Address_Line_1_Arabic__c;
                accountObject.buyerArabicAddLine2 = data.Address_Line_2_Arabic__c;
                accountObject.buyerCity = data.City__c;
                system.debug('accountObject.buyerCity=='+accountObject.buyerCity);
                accountObject.buyerArabicCity = data.City_Arabic__c;
                accountObject.buyerPostalCode = data.Postal_Code__c;
                accountObject.buyerDob = data.Date_of_Birth__c;
                accountObject.leadId = data.lead__c;
                accountObject.passportIssueDate = data.Passport_Issue_Date__c;
                accountObject.middleName  = data.Middle_Name__c;
                accountObject.arabicMiddleName  = data.Middle_Name_In_Arabic__c;
                Integer age = 0;
                if(accountObject.buyerType == 'Individual') {
                    age = System.today().year() - data.Date_of_Birth__c.year();
                }
                List<String> docList = new List <String> ();
                System.debug('docList '+docList);
                Boolean hasDocs = accountObject.isDisplayDocs = buyerIdWithDocMap.containsKey(data.Id) ? buyerIdWithDocMap.get(data.Id).size() > 0 ? TRUE : FALSE : FALSE;
                List<UploadDocumentWrapper> upDocWrapList = new List<UploadDocumentWrapper> ();
                if(!hasDocs) {
                    for(Mandaotry_Documents_Check__mdt mdCk :mandateDocumentLst) {
                        UploadDocumentWrapper udw = new UploadDocumentWrapper();
                        if(mdck.Document_Type__c == 'Guardian Document' && age >=21) {
                            continue;
                        }
                        if(data.Buyer_Type__c == 'Individual' && mdCk.Type_of_Customer__c == 'Individual') {
                            udw.documentType = mdck.Document_Type__c;
                            udw.docName = mdCk.Document_Type__c;
                            udw.isRequired = false;
                            if(mdck.Document_Type__c == 'Emirates Id' || mdck.Document_Type__c == 'Visa') {
                                udw.isRequired = data.Country_of_Residence__c == 'United Arab Emirates';
                            } else if(mdck.Document_Type__c == 'Passport') {
                                udw.isRequired = data.Country_of_Residence__c != 'United Arab Emirates';
                            } else {
                                udw.isRequired = mdCk.Required__c;
                            }
                            // if(mdCk.Person_Type__c == 'United Arab Emirates' && data.Nationality__c == 'United Arab Emirates' && mdck.Document_Type__c == 'Emirates Id') {
                            //     udw.isRequired = mdCk.Required__c;
                            // } else if(mdCk.Person_Type__c != 'United Arab Emirates' &&  data.Nationality__c != 'United Arab Emirates' && mdck.Country_Of_Residence__c == 'United Arab Residence' && (mdck.Document_Type__c == 'Passport' || mdck.Document_Type__c == 'Visa')) {
                            //     udw.isRequired = mdCk.Required__c;
                            // } else  if(mdck.Document_Type__c == 'Passport') {
                            //     udw.isRequired = true;
                            // } else {
                            //     udw.isRequired = false;
                            // }
                            upDocWrapList.add(udw);
                        } else if(data.Buyer_Type__c == 'Corporate' && mdCk.Type_of_Customer__c == 'Corporate') {
                            udw.docName = mdCk.Document_Type__c;
                            udw.isRequired = mdCk.Required__c;
                            udw.documentType = mdck.Document_Type__c;
                            upDocWrapList.add(udw);
                        }
                    }
                }
                accountObject.buyerDocsList = hasDocs ? buyerIdWithDocMap.get(data.Id) : upDocWrapList;
                // accountObject.isDisplayDocs = (mapBuyerIdToDocuments != null &&  mapBuyerIdToDocuments.containsKey(data.Id) && mapBuyerIdToDocuments.get(data.Id).size() > 0) ? true : false;
                accountObject.documentList = mapBuyerIdToDocuments.get(data.Id);
                returnListOfBuyers.add(accountObject);
            }
            System.debug('lstBuyersToUpsert '+lstBuyersToUpsert);
            return returnListOfBuyers;
        } catch(exception e) {
            System.debug('line no. '+e.getlinenumber()+'  :  '+e.getMessage());
            return null;
        }
    }


    public static Map<Id, List<UploadDocumentWrapper>> getBuyerFileMap(Set<Id> buyerIds) {
        
        if (buyerIds == null || buyerIds.isEmpty()) {
            return new Map<Id, List<UploadDocumentWrapper>> ();
        }

        Map<Id, Buyer__c> buyerMap = new Map<Id, Buyer__c> ([SELECT Id, Buyer_Type__c, Nationality__c, Country_of_Residence__c FROM Buyer__c WHERE Id IN :buyerIds]);

        List<ContentDocumentLink> contentLinks = [SELECT ContentDocumentId, LinkedEntityId FROM ContentDocumentLink WHERE LinkedEntityId IN :buyerIds];

        Map<Id, Id> cdMapWithBuyerId = new Map<Id, Id> ();
        for (ContentDocumentLink link : contentLinks) {
            cdMapWithBuyerId.put(link.ContentDocumentId, link.LinkedEntityId);
        }

        List<ContentVersion> cvList =  [SELECT Document_Type__c, contentDocumentId, contentDocument.Title, Id FROM ContentVersion WHERE IsLatest = true AND ContentDocumentId IN :cdMapWithBuyerId.keySet()];
        
        Map<Id, ContentVersion> docIdMapWithContentVersion = new Map<Id, ContentVersion> ();
        for(ContentVersion cv :cvList) {
            docIdMapWithContentVersion.put(cv.contentDocumentId, cv);
        }

        Map<Id, List<UploadDocumentWrapper>> buyerWithAttachedFileDetails = new Map<Id, List<UploadDocumentWrapper>> ();
        for(Id contentId :cdMapWithBuyerId.keySet()) {
            String buyerId = cdMapWithBuyerId.get(contentId);
            if(!buyerWithAttachedFileDetails.containsKey(buyerId)) {
                buyerWithAttachedFileDetails.put(buyerId, new List<UploadDocumentWrapper> ());
            }
            Buyer__c buyerRecord = buyerMap.get(buyerId);
            UploadDocumentWrapper udw = new UploadDocumentWrapper();
            udw.contentDocumentId = contentId;
            udw.docName = docIdMapWithContentVersion.get(contentId).contentDocument.Title;
            String documentType = udw.documentType = docIdMapWithContentVersion.get(contentId).Document_Type__c;
            if(buyerRecord.Buyer_Type__c == 'Individual') {
                if(buyerRecord.Nationality__c == 'United Arab Emirates' && documentType == 'EID') {
                    udw.isRequired = true;
                } else if(buyerRecord.Nationality__c != 'United Arab Emirates' && documentType == 'Passport') {
                    udw.isRequired = true;
                } else if(buyerRecord.Nationality__c != 'United Arab Emirates' && documentType == 'Visa' && buyerRecord.Country_of_Residence__c == 'United Arab Emirates') {
                    udw.isRequired = true;
                } else {
                    udw.isRequired = false;
                }
            } else {
                udw.isRequired = documentType == 'Valid Trade License' || documentType == 'POA Passport';   
            }
            buyerWithAttachedFileDetails.get(buyerId).add(udw);
        }
        return buyerWithAttachedFileDetails;
    }
        
    @AuraEnabled
    public static string removeSelectedBuyer(String removedBuyerId){
        try {
            DELETE [SELECT id,name FROM Buyer__c WHERE id =: removedBuyerId];
            return 'removed successfully';
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    
    @AuraEnabled
    public static list<documentWrapper> fetchDocumentData(String buyerId){
        try {
            set<Id> docIds = new set<Id>();
            
            map<string,contentVersion> mapUniqueNameToContentVersion = new map<string,contentVersion>();
            map<Document__c,contentVersion> mapDocumentsToContentVersions = new map<Document__c,contentVersion>();
            map<string,Document__c> mapContentDocsToDocuments = new map<string,Document__c>();
            map<string,Document__c> mapDocIdsToDoc = new map<string,Document__c>();
            set<string> documentTypes = new set<string>();
            if(buyerId != 'undefined' && buyerId != null && buyerId != ''){
                for(Document__c doc :  [SELECT Id, Name, Document_Type__c
                                        FROM Document__c 
                                        WHERE Buyer__c = :buyerId])
                {   
                    if(!documentTypes.contains(doc.Document_Type__c)){
                        mapDocIdsToDoc.put(doc.Id,doc);
                        docIds.add(doc.Id);
                        mapDocumentsToContentVersions.put(doc, new contentVersion());
                        documentTypes.add(doc.Document_Type__c);
                    }
                }
            }
            
            if(docIds.size() > 0){
                System.debug('docIds > '+docIds);
                List<Id> docIdList = new List<id>(docIds);
                Set<Id> contentDocIds = new Set<Id>();
                for(ContentDocumentLink cons : [SELECT Id,LinkedEntityId,ContentDocumentId 
                                                FROM ContentDocumentLink 
                                                WHERE LinkedEntityId IN : docIdList]){
                                                    mapContentDocsToDocuments.put(cons.ContentDocumentId,mapDocIdsToDoc.get(cons.LinkedEntityId));
                                                    contentDocIds.add(cons.ContentDocumentId);                                    
                }
                List<Id> conDocId = new List<id>(contentDocIds);
                for(ContentVersion conv : [SELECT Id,Title,ContentDocumentId
                                        FROM ContentVersion 
                                        WHERE ContentDocumentId IN : conDocId]){
                                                mapDocumentsToContentVersions.put(mapContentDocsToDocuments.get(conv.ContentDocumentId),conv);
                }
            }
            
            list<documentWrapper> wrapper = new  list<documentWrapper> ();
            for(document__c docc : mapDocumentsToContentVersions.keyset()){
                documentWrapper wrap = new documentWrapper();
                wrap.document = docc;
                wrap.version = (mapDocumentsToContentVersions.get(docc) != null) ? mapDocumentsToContentVersions.get(docc) : null ;
                wrapper.add(wrap);
            }
            return wrapper;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static List<UploadDocumentWrapper> fetchDocumentMetaData(String buyerType, String buyerDob){
        list<Mandaotry_Documents_Check__mdt > mandateDocumentLst = [SELECT Id, Document_Type__c ,Required__c,Person_Type__c ,Type_of_Customer__c  
                                                                        FROM Mandaotry_Documents_Check__mdt 
                                                                        WHERE Type_of_Customer__c =:buyerType];
        
        List<UploadDocumentWrapper> documentWrapper = new List<UploadDocumentWrapper>();
        for(Mandaotry_Documents_Check__mdt data :mandateDocumentLst){
            UploadDocumentWrapper uploadWrapper = new UploadDocumentWrapper();
            uploadWrapper.docName = data.Document_Type__c;
            uploadWrapper.isRequired =  data.Required__c;
            uploadWrapper.documentType = data.Document_Type__c;
            documentWrapper.add(uploadWrapper);
        }
        return documentWrapper;

    }
    @AuraEnabled
    public static List<UploadDocumentWrapper> fetchMetadataForDocument(String buyerType){
        System.debug('buyerType ==>'+ buyerType);
        list<Mandaotry_Documents_Check__mdt > mandateDocumentLst = [SELECT Id, Document_Type__c ,Required__c,Person_Type__c ,Type_of_Customer__c  
                                                                        FROM Mandaotry_Documents_Check__mdt 
                                                                        WHERE Type_of_Customer__c =:buyerType];
        List<UploadDocumentWrapper> documentWrapper = new List<UploadDocumentWrapper>();
        for(Mandaotry_Documents_Check__mdt data :mandateDocumentLst){
            UploadDocumentWrapper uploadWrapper = new UploadDocumentWrapper();
            uploadWrapper.docName = data.Document_Type__c;
            uploadWrapper.isRequired =  data.Required__c;
            uploadWrapper.documentType = data.Document_Type__c;
            documentWrapper.add(uploadWrapper);
        }
        return documentWrapper;  
    }
    
    @AuraEnabled
    public static List<documentWrapper> getDocumentsWithContentVersions(List<String> buyerIds) {
    List<documentWrapper> documentWrappers = new List<documentWrapper>();
    
        try {
            if (buyerIds == null || buyerIds.isEmpty()) {
                return documentWrappers; // Return an empty list if no buyer IDs are provided
            }

            // Fetch the Document__c records that match Buyer__c field
            List<Document__c> documents = [SELECT Id, Name, Document_Type__c, Buyer__c
                                        FROM Document__c
                                        WHERE Buyer__c IN :buyerIds];

            if (!documents.isEmpty()) {
                Set<Id> documentIds = new Set<Id>();
                Map<Id, Document__c> docIdToDocumentMap = new Map<Id, Document__c>();

                // Collect Document IDs
                for (Document__c doc : documents) {
                    documentIds.add(doc.Id);
                    docIdToDocumentMap.put(doc.Id, doc);
                }

                // Fetch the ContentDocumentLink records for the Document__c IDs
                List<ContentDocumentLink> contentLinks = [SELECT ContentDocumentId, LinkedEntityId
                                                        FROM ContentDocumentLink
                                                        WHERE LinkedEntityId IN :documentIds];

                Set<Id> contentDocumentIds = new Set<Id>();
                Map<Id, Document__c> contentDocIdToDocumentMap = new Map<Id, Document__c>();

                for (ContentDocumentLink link : contentLinks) {
                    contentDocumentIds.add(link.ContentDocumentId);
                    contentDocIdToDocumentMap.put(link.ContentDocumentId, docIdToDocumentMap.get(link.LinkedEntityId));
                }

                // Fetch ContentVersion records for the collected ContentDocument IDs
                List<ContentVersion> contentVersions = [SELECT Id, Title, ContentDocumentId
                                                        FROM ContentVersion
                                                        WHERE ContentDocumentId IN :contentDocumentIds];

                // Build the documentWrapper list
                for (ContentVersion version : contentVersions) {
                    Document__c relatedDoc = contentDocIdToDocumentMap.get(version.ContentDocumentId);
                    if (relatedDoc != null) {
                        documentWrapper wrap = new documentWrapper();
                        wrap.document = relatedDoc;
                        wrap.version = version;
                        documentWrappers.add(wrap);
                    }
                }
            }
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching documents and content versions: ' + e.getMessage());
        }

        return documentWrappers;
    }

    
    public class documentWrapper {
        @auraenabled public document__c document            { get; set; }
        @auraenabled public contentVersion version             { get; set; }
    }
    
    public class BuyerWrapper 
    {
        @auraenabled public String firstName            { get; set; }
        @auraenabled public String middleName           { get; set; }
        @auraenabled public String lastName             { get; set; }
        @auraenabled public String buyerName            { get; set; } 
        @auraenabled public String mobile               { get; set; }
        @auraenabled public String countryCode          { get; set; }
        @auraenabled public String email                { get; set; }
        @auraenabled public Boolean primaryParty        { get; set; }
        @auraenabled public String buyerType            { get; set; } 
        @auraenabled public String company              { get; set; }
        @auraenabled public string companyRegistrationType { get; set; }
        @auraenabled public Decimal ownershipPercentage { get; set; } 
        @auraenabled public Boolean uaeResidence         { get; set; }
        @auraenabled public Boolean passportCheck        { get; set; }
        @auraenabled public String passportNumber       { get; set; }
        @auraenabled public Date passportIssueDate      { get; set; }
        @auraenabled public Date passportExpiryDate     { get; set; }
        @auraenabled public Date emiratesIdExpiryDate   { get; set; }
        @auraenabled public Date visaExpiryDate         { get; set; }
        @auraenabled public String visaNumber           { get; set; }
        @auraEnabled public Date visaIssueDate          { get; set; }
        @auraenabled public String emirateID            { get; set; }
        @auraenabled public String countryOfResidence   { get; set; }
        @auraenabled public String countryOfRegistration   { get; set; }
        @auraenabled public String buyerNation           { get; set; }
        @auraenabled public String leadId               { get; set; }
        @auraenabled public String index                { get; set; }
        @auraenabled public string Id               { get; set; }
        @auraenabled public string companyRegistrationPlace  { get; set; }
        @auraenabled public date companyRegistrationDate { get; set; }
        @auraenabled public string arabicFirstName  { get; set; }
        @auraenabled public string arabicLastName { get; set; }
        @auraenabled public string arabicMiddleName { get; set; }
        @auraenabled public date buyerTradeLicenseExpiryDate  { get; set; }
        @auraenabled public string buyerTradeLicenseNumber { get; set; }
        @auraenabled public string buyerAuthorizedPersonDesignation  { get; set; }
        @auraenabled public string buyerAuthorizedPersonName { get; set; }
        @auraenabled public string buyerRemarks { get; set; }
        @auraenabled public string buyerChanel  { get; set; }
        @auraenabled public string buyerPlatformSource { get; set; }
        @auraenabled public string buyerMedium { get; set; }
        @auraenabled public list<String> requiredDocuments { get; set; }
        @auraenabled public boolean isDisplayDocs  { get; set; }
        @auraenabled public list<Document__c> documentList{ get; set; }
        @auraenabled public list<UploadDocumentWrapper> buyerDocsList { get; set; }
        @auraenabled public date buyerDob{ get; set; }
        @auraenabled public string buyerAddressLine1{ get; set; }
        @auraenabled public string buyerAddressLine2{ get; set; }
        @auraenabled public string buyerArabicAddLine1{ get; set; }
        @auraenabled public string buyerArabicAddLine2{ get; set; }
        @auraenabled public string buyerCity{ get; set; }
        @auraenabled public string buyerArabicCity{ get; set; }
        @auraenabled public string buyerPostalCode{ get; set; }
        @auraenabled public String buyerRelationship{get;set;}
        @auraenabled public String campaign{get;set;}
    }


    public class UploadDocumentWrapper {
        @AuraEnabled public String docName { get; set; }
        @AuraEnabled public Boolean isRequired { get; set; }
        @AuraEnabled public String contentDocumentId { get; set; }
        @AuraEnabled public String documentType { get; set; }
    }
}