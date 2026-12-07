public without sharing class FlowApexActionExample {
    
    
    @InvocableMethod(label='Map Account Details' description='Map Account Details')
    public static void matchBuyersWithAccounts(List<Requests> requestList) {
        
        Map<Id, Buyer__c> newAccFromBuyerMap = new Map<Id, Buyer__c>();
        List<Id> inputSalesBooking = requestList[0].salesBookingIds;
        Map<Id, Buyer__c> buyerMap = new Map <Id, Buyer__c> ();
        
        if(!inputSalesBooking.isEmpty()) {
            
            Set<String> uniqueCriteriaSet = new Set<String>();
            Set<String> emailIdsset = new Set<String> ();
            Set<String> mobileNumbers = new Set<String> ();
            Set<String> countryCodes = new Set<String> ();
            Map<String, String> buyerWithSalesBooking = new Map<String, String> ();
            Map<String, String> criteriaWithBuyerId = new Map<String, String> ();
            
            List<Buyer__c> buyerList = [SELECT Id, Address_Line_1__c, Address_Line_2_Arabic__c, Address_Line_2__c, Alternate_Mobile_Number__c, Arabic_Company_Name__c, Arabic_Country_of_Residence__c,Arabic_Nationality__c, Address_Line_1_Arabic__c,AllCities__c,
                                        Arabic_Last_Name__c, Authorized_Person_Designation__c, Authorized_Person_Name__c, Buyer_Type__c, City_Arabic__c, City__c,
                                        Company_Registration_Date__c, Company_Registration_Place__c, Company__c, Country_Code__c, Country_of_Registration__c, Country_of_Residence__c,
                                        Date_of_Birth__c, Email__c, Emirates_ID_Expiry_Date__c, Emirates_ID__c, First_Name_Arabic__c, First_Name__c, Last_Name__c, Mobile__c, Nationality__c,
                                        Ownership_Percentage__c, Passport_Expiry_Date__c, Passport_Issue_Date__c, Passport_Issue_Place__c, Passport_Number__c, Postal_Code__c, Primary_Party__c,
                                        Sales_Booking__c, Trade_License_Expiry_Date__c, Trade_License_Number__c, Name, Sales_Booking__r.POA_Email__c, Sales_Booking__r.POA_Name__c,Sales_Booking__r.Lead__c,Sales_Booking__r.Lead__r.LeadSource FROM Buyer__c WHERE Sales_Booking__c IN :inputSalesBooking AND Status__c = 'Active'];
            
            for (Buyer__c buyer :buyerList) {
                buyerMap.put(buyer.Id, buyer);
                String criteria = buyer.Email__c + '_' + buyer.Country_Code__c + '_' + buyer.Mobile__c;
                emailIdsset.add(buyer.Email__c);
                countryCodes.add(buyer.Country_Code__c);
                mobileNumbers.add(buyer.Mobile__c);
                uniqueCriteriaSet.add(criteria);
                buyerWithSalesBooking.put(buyer.Id, buyer.Sales_Booking__c);
                criteriaWithBuyerId.put(criteria, buyer.Id);
            }
            
            
            Map<String, Account> accountMatchMap = new Map<String, Account>();
            for (Account acct : [SELECT Id, Mobile_Number__c, Mobile_Country_Code__c, Email_Address__c, First_Name__c, 
                Last_Name__c, Country_of_Residence__c, Nationality__c, Passport_Number__c, Passport_Expiry_Date__c FROM Account
                WHERE (Email_Address__c IN :emailIdsset OR (Mobile_Number__c IN :mobileNumbers AND Mobile_Country_Code__c IN :countryCodes))]) {
                String accountCriteria = acct.Email_Address__c + '_' + acct.Mobile_Country_Code__c + '_' + acct.Mobile_Number__c;
                if (uniqueCriteriaSet.contains(accountCriteria)) {
                    accountMatchMap.put(accountCriteria, acct);
                }
            }
            
            List<Account> accountToInsert = new List<Account> ();
            List<Sales_Booking__c> sbToUpdate = new List<Sales_Booking__c> ();
            List<Buyer__c> buyerToUpdate = new List<Buyer__c> ();
            Set<String> toUpdateSBIds = new Set<String> ();
            List<Relationship__c> relationList = new List<Relationship__c> ();
            
            for (Buyer__c buyer : buyerList) {
                String buyerCriteria = buyer.Email__c + '_' + buyer.Country_Code__c + '_' + buyer.Mobile__c;
                if (accountMatchMap.containsKey(buyerCriteria)) {
                    String accountId = accountMatchMap.get(buyerCriteria).Id;
                    if(buyer.Primary_Party__c == TRUE) {
                        Sales_Booking__c sb = new Sales_Booking__c ();
                        sb.Account__c = accountId;
                        sb.Id = buyer.Sales_Booking__c;
                        sb.KYC_completed_Date__c = System.now();
                        sb.KYC_Done__c = true;
                        sb.Deal_Status__c = 'Verified';
                        sbToUpdate.add(sb);
                        toUpdateSBIds.add(sb.Id);
                    }
                    Buyer__c updateBuyer = new Buyer__c ();
                    updateBuyer.Account__c = accountId;
                    updateBuyer.Id = buyer.Id;
                    buyerToUpdate.add(updateBuyer);
                    
                    
                    Relationship__c relation = new Relationship__c();
                    relation.First_Name__c =accountMatchMap.get(buyerCriteria).First_Name__c;
                    relation.Last_Name__c = accountMatchMap.get(buyerCriteria).Last_Name__c;
                    relation.Country_of_Residence__c = accountMatchMap.get(buyerCriteria).Country_of_Residence__c;
                    relation.Country_Code__c = buyer.Country_Code__c;
                    relation.Nationality__c = accountMatchMap.get(buyerCriteria).Nationality__c;
                    relation.Passport_Number__c = accountMatchMap.get(buyerCriteria).Passport_Number__c;
                    relation.Passport_Expiry_Date__c = accountMatchMap.get(buyerCriteria).Passport_Expiry_Date__c;
                    relation.Buyer__c = buyer.Id;
                    relation.Sales_Booking_Id__c = buyer.Sales_Booking__c;
                    relation.Sales_Booking__c = buyer.Sales_Booking__c;
                    relation.Account__c = accountMatchMap.get(buyerCriteria).Id;
                    relation.Email__c = buyer.Email__c;
                    relation.Mobile__c = buyer.Mobile__c;
                    if(buyer.Primary_Party__c){
                        relation.Role__c  = 'Owner';
                    }
                    else{
                        relation.Role__c  = 'Joint Buyer';
                    }
                    relationList.add(relation);
                } else {
                    newAccFromBuyerMap.put(buyer.Id, buyer);
                }
            }
            
            Id businessAcc = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Business_Account').getRecordTypeId();
            Id personAcc = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId();
            
            if(!newAccFromBuyerMap.keySet().isEmpty()) {
                for(String buyerId :newAccFromBuyerMap.keySet()) {
                    Account a = new Account();
                    a.Status__c = 'Active';
                    a.Arabic_First_Name__c = newAccFromBuyerMap.get(buyerId).First_Name_Arabic__c;
                    a.Arabic_Last_Name__c = newAccFromBuyerMap.get(buyerId).Arabic_Last_Name__c;
                    if(newAccFromBuyerMap.get(buyerId).Buyer_Type__c == 'Corporate') {
                        a.RecordTypeId = businessAcc;
                        a.First_Name__c = newAccFromBuyerMap.get(buyerId).First_Name__c;
                        a.Last_Name__c = newAccFromBuyerMap.get(buyerId).Last_Name__c;
                        a.Name = newAccFromBuyerMap.get(buyerId).Name;
                    } else if(newAccFromBuyerMap.get(buyerId).Buyer_Type__c == 'Individual') {
                        a.RecordTypeId = personAcc;
                        a.First_Name__c = newAccFromBuyerMap.get(buyerId).First_Name__c;
                        a.Last_Name__c = newAccFromBuyerMap.get(buyerId).Last_Name__c;
                        a.FirstName = newAccFromBuyerMap.get(buyerId).First_Name__c;
                        a.LastName = newAccFromBuyerMap.get(buyerId).Last_Name__c;
                    }
                    a.BillingCountry = newAccFromBuyerMap.get(buyerId).Country_of_Residence__c;
                    a.BillingCity =  a.City__c = newAccFromBuyerMap.get(buyerId).AllCities__c;
                    a.Postal_Code__c = newAccFromBuyerMap.get(buyerId).Postal_Code__c;

                    //address info
                    a.Address_Line_1__c=newAccFromBuyerMap.get(buyerId).Address_Line_1__c;
                    a.Arabic_Address_Line_1__c=newAccFromBuyerMap.get(buyerId).Address_Line_1_Arabic__c;
                    a.Address_Line_2__c=newAccFromBuyerMap.get(buyerId).Address_Line_2__c;
                    a.Arabic_Address_Line_2__c=newAccFromBuyerMap.get(buyerId).Address_Line_2_Arabic__c;
                    a.Country_of_Residence__c=newAccFromBuyerMap.get(buyerId).Country_of_Residence__c;
                    a.Arabic_Country__c=newAccFromBuyerMap.get(buyerId).Arabic_Country_of_Residence__c;
                    a.Arabic_City__c=newAccFromBuyerMap.get(buyerId).City_Arabic__c;
                   
                    
                    a.Country__c = newAccFromBuyerMap.get(buyerId).Country_of_Residence__c;
                    a.EID_Expiry_Date__c = newAccFromBuyerMap.get(buyerId).Emirates_ID_Expiry_Date__c;
                    a.EID_Number__c = newAccFromBuyerMap.get(buyerId).Emirates_ID__c;
                    //a.EID_Issue_Place__c = newAccFromBuyerMap.get(buyerId).Emirates_ID_Expiry_Date__c;
                    a.Passport_Expiry_Date__c = newAccFromBuyerMap.get(buyerId).Passport_Expiry_Date__c;
                    
                    a.Passport_Issue_Date__c = newAccFromBuyerMap.get(buyerId).Passport_Issue_Date__c;
                    a.Passport_Issue_Place__c = newAccFromBuyerMap.get(buyerId).Passport_Issue_Place__c;
                    a.Passport_Number__c = newAccFromBuyerMap.get(buyerId).Passport_Number__c;
                    a.Mobile_Country_Code__c = newAccFromBuyerMap.get(buyerId).Country_Code__c;
                    a.Mobile_Number__c = newAccFromBuyerMap.get(buyerId).Mobile__c;
                    a.Nationality__c = newAccFromBuyerMap.get(buyerId).Nationality__c;
                    a.Email_Address__c = newAccFromBuyerMap.get(buyerId).Email__c;
                    //added by teja
                    a.POA_Email__c= newAccFromBuyerMap.get(buyerId).Sales_Booking__r.POA_Email__c;
                    a.POA_Name__c= newAccFromBuyerMap.get(buyerId).Sales_Booking__r.POA_Name__c;
                    a.AccountSource= (newAccFromBuyerMap.get(buyerId).Sales_Booking__r.Lead__c != null) ? newAccFromBuyerMap.get(buyerId).Sales_Booking__r.Lead__r.LeadSource : null ;
                  
                    accountToInsert.add(a);
                }
                INSERT accountToInsert;
            }
            System.debug('Inserted Account ==>'+ JSON.serialize(accountToInsert));
            System.debug('Inserted Account ==>'+ JSON.serialize(criteriaWithBuyerId));
            if(!accountToInsert.isEmpty()) {
                for(Account acc :accountToInsert) {
                    String uniqueKeyAcc = acc.Email_Address__c + '_' + acc.Mobile_Country_Code__c + '_' + acc.Mobile_Number__c;
                    
                    if(criteriaWithBuyerId.containsKey(uniqueKeyAcc)) {
                        Buyer__c updateBuyer = new Buyer__c ();
                        String buyerId = criteriaWithBuyerId.get(uniqueKeyAcc);
                        updateBuyer.Account__c = acc.Id;
                        updateBuyer.Id = buyerId;
                        buyerToUpdate.add(updateBuyer);
                        
                        if(buyerMap.get(buyerId).Primary_Party__c == TRUE) {
                            Sales_Booking__c sb = new Sales_Booking__c ();
                            sb.Account__c = acc.Id;
                            sb.Id = buyerMap.get(buyerId).Sales_Booking__c;
                            sb.KYC_Done_Date__c = System.today();
                            sb.KYC_Done__c = true;
                            sb.Deal_Status__c = 'Verified';
                            sbToUpdate.add(sb);
                            toUpdateSBIds.add(sb.Id);
                        }
                        Relationship__c relation = new Relationship__c();
                        relation.First_Name__c =acc.First_Name__c;
                        relation.Last_Name__c = acc.Last_Name__c;
                        relation.Country_of_Residence__c = acc.Country_of_Residence__c;
                        relation.Country_Code__c = buyerMap.get(buyerId).Country_Code__c;
                        relation.Nationality__c = acc.Nationality__c;
                        relation.Passport_Number__c = acc.Passport_Number__c;
                        relation.Passport_Expiry_Date__c = acc.Passport_Expiry_Date__c;
                        relation.Buyer__c = buyerId;
                        relation.Sales_Booking_Id__c = buyerMap.get(buyerId).Sales_Booking__c;
                        relation.Sales_Booking__c = buyerMap.get(buyerId).Sales_Booking__c;
                        relation.Account__c = acc.Id;
                        relation.Email__c = buyerMap.get(buyerId).Email__c;
                        relation.Mobile__c = buyerMap.get(buyerId).Mobile__c;
                        if(buyerMap.get(buyerId).Primary_Party__c){
                            relation.Role__c  = 'Owner';
                        }
                        else{
                            relation.Role__c  = 'Joint Buyer';
                        }
                        relationList.add(relation);
                    }
                }
            }
            if(!relationList.isEmpty()) {
                INSERT relationList;
            }
            
            if(!buyerToUpdate.isEmpty()) {
                UPDATE buyerToUpdate;
            }
            
            if(!sbToUpdate.isEmpty()) {
                UPDATE sbToUpdate;
                updateAccOnCusUnit(toUpdateSBIds);
            }
        }
    }

    
    @future
    public static void updateAccOnCusUnit (Set<String> sbIdsSet) {
        
        List<Customer_Unit__c> CustomerUnit = [SELECT Id, Sales_Booking__c, Sales_Booking__r.Account__c FROM Customer_Unit__c WHERE Sales_Booking__c IN :sbIdsSet];
        for(Customer_Unit__c unit :CustomerUnit) {
            unit.Account__c = unit.Sales_Booking__r.Account__c;
        }
        UPDATE CustomerUnit;
    }
    
    
    public class Requests {
        @InvocableVariable(label='Sales Booking records' description='SalesBookingFromFlow' required = true)
        public List<Id> salesBookingIds;
    }
    
    
}