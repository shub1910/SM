/**********************************************************************************************************
* Class Name: AccountUpsertAndSyncService
* Description : Common Class for finding/creating accounts for Buyers and syncing with SalesBooking and Customer Units
* Test Class : AccountUpsertAndSyncServiceTest
*************************************************************************************************************/
public without sharing class AccountUpsertAndSyncService {

    /*********************************************************************************
    * Method Name: findCreateAccountForBuyer_FLOW
    * Description : Invocable method to be used in Flow or Apex to find/create accounts for buyers
    *********************************************************************************/
    @InvocableMethod(label='Find/Create Accounts' description='Find or Create Accounts for the Buyers')
    public static List<ReturnVaraibleMap> findCreateAccountForBuyer_FLOW(List<Requests> requestList) {
        List<ReturnVaraibleMap> returnParamsList = new List<ReturnVaraibleMap>();

        if (!requestList.isEmpty()) {
            List<Id> inputSalesBooking = requestList[0].salesBookingIds;
            if (!inputSalesBooking.isEmpty()) {
                // Step 1: Find or create accounts for buyers of the given sales bookings
                Map<Id, Id> buyerIdVsAccountIdMap = findCreateAccountForBuyer(inputSalesBooking);

                // Step 2: Prepare return structure for Flow
                for (Id buyerId : buyerIdVsAccountIdMap.keySet()) {
                    ReturnVaraibleMap returnParams = new ReturnVaraibleMap();
                    returnParams.key = buyerId;
                    returnParams.value = buyerIdVsAccountIdMap.get(buyerId);
                    returnParamsList.add(returnParams);
                }
            }
        }

        return returnParamsList;
    }

    /*********************************************************************************
    * Method Name: findCreateAccountForBuyer
    * Description : Finds existing accounts or creates new accounts for the given buyers.
                    Collect buyers for given sales bookings.Generate unique keys and old keys for buyers.
                    Query existing accounts with these keys. Map buyers to accounts if already present.
                    Return a map of Buyer Id → Account Id.
    *********************************************************************************/
    public static Map<Id, Id> findCreateAccountForBuyer(List<Id> salesBookingIdsList) {
       
        Set<Id> salesBookingIds = new Set<Id>(salesBookingIdsList);

        Map<Id, Id> buyerIdToAccountIdMap = new Map<Id, Id>();
        Map<String, Account> existingAccountMap = new Map<String, Account>();
        List<Account> accountsToInsert = new List<Account>();

        Id businessAccountRTId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Business_Account').getRecordTypeId();
        Id personAccountRTId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId();

        try {
            // Step 0: Query active buyers for the given sales bookings
            List<Buyer__c> buyerList = [SELECT Id, First_Name__c,Company__c, Last_Name__c,Middle_Name__c,Trade_License_Number__c, UAE_Residence__c,First_Name_Arabic__c, Arabic_Last_Name__c, Buyer_Type__c, Address_Line_1__c, Address_Line_1_Arabic__c, Address_Line_2__c, Address_Line_2_Arabic__c,
                                        AllCities__c, Postal_Code__c, Country_of_Residence__c, Arabic_Country_of_Residence__c, City__c, City_Arabic__c, Emirates_ID__c, Emirates_ID_Expiry_Date__c, Nationality__c,
                                        Passport_Number__c, Passport_Expiry_Date__c, Passport_Issue_Date__c, Passport_Issue_Place__c, Mobile__c, Country_Code__c, Email__c, Sales_Booking__c, Name,National_ID__c,
                                        Sales_Booking__r.POA_Email__c, Sales_Booking__r.POA_Name__c, Sales_Booking__r.Lead__c, Sales_Booking__r.Lead__r.LeadSource,Country_of_Registration__c,Trade_License_Expiry_Date__c 
                                        FROM Buyer__c WHERE Sales_Booking__c IN :salesBookingIds AND Status__c = 'Active'];
            // Step 1: Organize buyers by their criteria key (Emirates ID or Nationality_Passport combination)
            Map<String, List<Buyer__c>> buyersByKeyMap = new Map<String, List<Buyer__c>>();
            Map<String, List<Buyer__c>> oldKeysBuyerMap = new Map<String, List<Buyer__c>>();

            // Setup keys for buyers to map with accounts
            setupkeys(buyersByKeyMap,oldKeysBuyerMap,buyerList);


            List<Account> existingAccounts = [SELECT Id, Account_Unique_Key__c, RecordTypeId, RecordType.DeveloperName, Trade_License_Number__c, Mobile_Number__c, Mobile_Country_Code__c, Email_Address__c, First_Name__c, Last_Name__c, Country_of_Residence__c, Nationality__c,Passport_Number__c, Passport_Expiry_Date__c
                                             FROM Account WHERE Account_Unique_Key__c IN :buyersByKeyMap.keySet() OR Account_Unique_Key__c IN :oldKeysBuyerMap.keySet()];
    
            for (Account acc : existingAccounts) {
                existingAccountMap.put(acc.Account_Unique_Key__c, acc);
            }
            Set<String> processedKeys = new Set<String>();
            // Step 2: Match buyers to existing accounts
            //       * First, try matching with main keys
            for (String key : buyersByKeyMap.keySet()) {
                if (String.isEmpty(key)) continue;
                if (existingAccountMap.containsKey(key)) {
                    for (Buyer__c buyer : buyersByKeyMap.get(key)) {
                        buyerIdToAccountIdMap.put(buyer.Id, existingAccountMap.get(key).Id);
                        processedKeys.add(key);
                    }
                }
            }

            //      * Second, try matching with old keys
            for (String key : oldKeysBuyerMap.keySet()) {
                if (String.isEmpty(key)) continue;
                if (existingAccountMap.containsKey(key)) {
                    for (Buyer__c buyer : oldKeysBuyerMap.get(key)) {
                        buyerIdToAccountIdMap.put(buyer.Id, existingAccountMap.get(key).Id);
                        processedKeys.add(getBuyerOrAccountKey(buyer));
                    }
                }
            }

            // Step 3: Create accounts for unmatched buyers
            for (String key : buyersByKeyMap.keySet()) {
                if (!existingAccountMap.containsKey(key) && !processedKeys.contains(key)) {
                    for (Buyer__c buyer : buyersByKeyMap.get(key)) {
                        if (processedKeys.contains(key)) continue;
                        Account acc = new Account();
                        acc.Status__c = 'Active';
                        acc.Arabic_First_Name__c = buyer.First_Name_Arabic__c;
                        acc.Arabic_Last_Name__c = buyer.Arabic_Last_Name__c;

                        if (buyer.Buyer_Type__c == 'Corporate') {
                            acc.RecordTypeId = businessAccountRTId;
                            acc.First_Name__c = buyer.First_Name__c;
                            acc.Last_Name__c = buyer.Last_Name__c;
                            acc.Name = buyer.Company__c;
                            acc.Trade_License_Number__c = buyer.Trade_License_Number__c;

                        } else {
                            acc.RecordTypeId = personAccountRTId;
                            acc.First_Name__c = buyer.First_Name__c;
                            acc.Last_Name__c = buyer.Last_Name__c;
                            acc.FirstName = buyer.First_Name__c;
                            acc.MiddleName = buyer.Middle_Name__c;
                            acc.LastName = buyer.Last_Name__c;
                        }
                        acc.UAE_Residence__c = buyer.UAE_Residence__c;
                        acc.BillingCountry = buyer.Country_of_Residence__c;
                        acc.BillingCity = acc.City__c = buyer.AllCities__c;
                        acc.Postal_Code__c = buyer.Postal_Code__c;
                        acc.Address_Line_1__c = buyer.Address_Line_1__c;
                        acc.Arabic_Address_Line_1__c = buyer.Address_Line_1_Arabic__c;
                        acc.Address_Line_2__c = buyer.Address_Line_2__c;
                        acc.Arabic_Address_Line_2__c = buyer.Address_Line_2_Arabic__c;
                        acc.Country_of_Residence__c = buyer.Country_of_Residence__c;
                        acc.Arabic_Country__c = buyer.Arabic_Country_of_Residence__c;
                        acc.Arabic_City__c = buyer.City_Arabic__c;
                        acc.Country__c = buyer.Country_of_Residence__c;
                        acc.EID_Expiry_Date__c = buyer.Emirates_ID_Expiry_Date__c;
                        acc.EID_Number__c = buyer.Emirates_ID__c;
                        acc.National_ID__c = buyer.National_ID__c;
                        acc.Passport_Expiry_Date__c = buyer.Passport_Expiry_Date__c;
                        acc.Passport_Issue_Date__c = buyer.Passport_Issue_Date__c;
                        acc.Passport_Issue_Place__c = buyer.Passport_Issue_Place__c;
                        acc.Passport_Number__c = buyer.Passport_Number__c;
                        acc.Mobile_Country_Code__c = buyer.Country_Code__c;
                        acc.Mobile_Number__c = buyer.Mobile__c;
                        acc.Nationality__c = buyer.Nationality__c;
                        acc.Email_Address__c = buyer.Email__c;
                        acc.POA_Email__c = buyer.Sales_Booking__r.POA_Email__c;
                        acc.POA_Name__c = buyer.Sales_Booking__r.POA_Name__c;
                        acc.AccountSource = buyer.Sales_Booking__r.Lead__c != null ? buyer.Sales_Booking__r.Lead__r.LeadSource : null;
                        acc.Country_of_Registration__c = buyer.Country_of_Registration__c;
                        acc.Trade_License_Expiry_Date__c = buyer.Trade_License_Expiry_Date__c;
                        // if (acc.UUID_External_ID__c == null) {
            			// 	acc.UUID_External_ID__c = UUID.randomUUID().toString();
    					// }
                        // acc.source__c = 'Anacity';
                        accountsToInsert.add(acc);
                        processedKeys.add(key);
                    }
                }
            }
            // Step 4: Insert new accounts
            Database.SaveResult[] srList = Database.insert(accountsToInsert, false);

            // Step 5: Map newly created accounts to buyers
            for (Account acc : accountsToInsert) {
                String key = getBuyerOrAccountKey(acc);
                if (buyersByKeyMap.containsKey(key)) {
                    for (Buyer__c b : buyersByKeyMap.get(key)) {
                        buyerIdToAccountIdMap.put(b.Id, acc.Id);
                    }
                }
            }
            return buyerIdToAccountIdMap;
        } catch (Exception ex) {
            String error = 'Error in AccountUpsertAndSyncService.findCreateAccountForBuyer == '+ ex.getMessage() + ' == ON LINE == ' + ex.getLineNumber();
            System.debug(LoggingLevel.DEBUG, error);
            throw new AuraHandledException(error);
        }
    }

    

    /*********************************************************************************
    * Method Name: UpdateAccounTo_BU_SB_CU
    * Description : Updates the Buyer, SalesBooking, and Customer Unit with mapped accounts
    *********************************************************************************/
    public static void UpdateAccounTo_BU_SB_CU (Map<Id, Id> BuyerIdVsAccountIdMap) {
        try {
            List<Buyer__c> buyerToUpdate = new List<Buyer__c>();
            Map<Id, Id> salesBookingToAccountMap = new Map<Id, Id>();
            Set<Id> salesBookingIdSet = new Set<Id>();
            List<Customer_Unit__c> customerUnitToUpdate = new List<Customer_Unit__c>();

            // Step 1: Update Buyer records with account mapping
            for (Buyer__c eachBuyer : [SELECT Id, Sales_Booking__c, Primary_Party__c FROM Buyer__c WHERE Id IN :BuyerIdVsAccountIdMap.keySet()]) {
                eachBuyer.Account__c = BuyerIdVsAccountIdMap.get(eachBuyer.Id);
                buyerToUpdate.add(eachBuyer);

                // Step 2: Prepare SalesBooking mapping only for Primary Party buyers
                if (eachBuyer.Primary_Party__c == TRUE && eachBuyer.Sales_Booking__c != null) {
                    if (!salesBookingToAccountMap.containsKey(eachBuyer.Sales_Booking__c)) {
                        salesBookingToAccountMap.put(eachBuyer.Sales_Booking__c, BuyerIdVsAccountIdMap.get(eachBuyer.Id));
                        salesBookingIdSet.add(eachBuyer.Sales_Booking__c);
                    }
                }
            }

            if (!buyerToUpdate.isEmpty()) update buyerToUpdate;

            // Step 3: Update SalesBooking records
            List<Sales_Booking__c> salesBookingToUpdate = new List<Sales_Booking__c>();
            for (Id sbId : salesBookingToAccountMap.keySet()) {
                salesBookingToUpdate.add(new Sales_Booking__c(
                    Id = sbId,
                    Account__c = salesBookingToAccountMap.get(sbId)
                ));
            }
            if (!salesBookingToUpdate.isEmpty()) update salesBookingToUpdate;

            // Step 4: Update Customer Units based on SalesBooking account
            if (!salesBookingIdSet.isEmpty()) {
                for (Customer_Unit__c eachCU : [SELECT Id, Sales_Booking__c, Account__c, Sales_Booking__r.Account__c FROM Customer_Unit__c WHERE Sales_Booking__c IN :salesBookingIdSet]) {
                    eachCU.Account__c = eachCU.Sales_Booking__r.Account__c;
                    customerUnitToUpdate.add(eachCU);
                }
            }
            if (!customerUnitToUpdate.isEmpty()) update customerUnitToUpdate;

        } catch (Exception ex) {
            String error = 'Error in AccountUpsertAndSyncService.UpdateAccounTo_BU_SB_CU == ' + ex.getMessage() + ' == ON LINE == ' + ex.getLineNumber();
            System.debug(LoggingLevel.DEBUG, error);
            throw new AuraHandledException(error);
        }
    }


    private static void setupkeys(Map<String, List<Buyer__c>> buyersByKeyMap, Map<String, List<Buyer__c>> oldKeysBuyerMap, List<Buyer__c> buyerList) {

        for (Buyer__c buyer : buyerList) {
            // Main key
            String key = getBuyerOrAccountKey(buyer);
            if (String.isEmpty(key)) continue;
        
            if (!buyersByKeyMap.containsKey(key)) {
                buyersByKeyMap.put(key, new List<Buyer__c>());
            }
            buyersByKeyMap.get(key).add(buyer);

            // Old key
            String oldKey = getBuyerOldKey(buyer);
            if (String.isEmpty(oldKey)) continue;

            if (!oldKeysBuyerMap.containsKey(oldKey)) {
                oldKeysBuyerMap.put(oldKey, new List<Buyer__c>());
            }

            oldKeysBuyerMap.get(oldKey).add(buyer);
        }
    }

    /*********************************************************************************
    * Method Name: getBuyerOrAccountKey
    * Description : Returns a unique key for buyer/account to match or create accounts
    *********************************************************************************/
    private static String getBuyerOrAccountKey(SObject record) {
        if (record instanceof Buyer__c) {
            Buyer__c buyer = (Buyer__c) record;
            if(buyer.Buyer_Type__c == 'Corporate' && !String.isEmpty(buyer.Trade_License_Number__c)) {
                return buyer.Trade_License_Number__c;
            }

            return ((buyer.Country_of_Residence__c == 'United Arab Emirates' || buyer.Nationality__c == 'United Arab Emirates') && !String.isEmpty(buyer.National_ID__c))
                    ? buyer.National_ID__c
                    : buyer.Nationality__c + '_' + buyer.Passport_Number__c;
        } else if (record instanceof Account) {
            
            Id businessAccountRTId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Business_Account').getRecordTypeId();
            Account acc = (Account) record;
            if(acc.RecordTypeId != null && acc.RecordTypeId == businessAccountRTId && !String.isEmpty(acc.Trade_License_Number__c)) {
                return acc.Trade_License_Number__c;
            }
            return ((acc.Country_of_Residence__c == 'United Arab Emirates' || acc.Nationality__c == 'United Arab Emirates') && !String.isEmpty(acc.National_ID__c)) ? acc.National_ID__c : acc.Nationality__c + '_' + acc.Passport_Number__c;
        }
        return null;
    }

    private static String getBuyerOldKey(Buyer__c buyer) {
        if (buyer == null) return null;
        if (!String.isBlank(buyer.Nationality__c) && !String.isBlank(buyer.Passport_Number__c)) {
            return buyer.Nationality__c + '_' + buyer.Passport_Number__c;
        }
        return null;
    }

    /****************************************************Wrapper Class And Variables********************************************************/
    public class Requests {
        @InvocableVariable(label='Sales Booking records Ids' description='Sales Booking records Ids' required = true)
        public List<Id> salesBookingIds;
    }

    public class ReturnVaraibleMap {
        @InvocableVariable(label='Key')
        public String key;

        @InvocableVariable(label='Value')
        public String value;
    }
}