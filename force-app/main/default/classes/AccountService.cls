public without sharing class AccountService {

    public static List<DuplicateAccountWrapper> checkForDuplicates(Set<String> phoneMobileSet){
        Map<Id, Account> existingAccountMap = fetchExistingAccounts(phoneMobileSet);
        
        DuplicateAccountWrapper duplicatePhone = new DuplicateAccountWrapper();
        duplicatePhone.attributeType = 'Mobile';
        Map<String, List<Account>> matchedMobileRelatedAccounts = new Map<String, List<Account>>();
        for(Account acc : existingAccountMap.values()){
            if(acc.Mobile_Number__c != null){
                if(matchedMobileRelatedAccounts.containsKey(acc.Mobile_Number__c)){
                    matchedMobileRelatedAccounts.get(acc.Mobile_Number__c).add(acc);
                }else{
                    matchedMobileRelatedAccounts.put(acc.Mobile_Number__c, new List<Account> {acc});
                }
                duplicatePhone.matchedAccountsMap = matchedMobileRelatedAccounts;
            }
        }
        List<DuplicateAccountWrapper> duplicateWrapperList = new List<DuplicateAccountWrapper>();
        duplicateWrapperList.add(duplicatePhone);
        return duplicateWrapperList;
    }
    
    public static Map<Id, Account> fetchExistingAccounts(Set<String> phoneMobileSet){
        Map<Id, Account> existingAccountMap = new Map<Id, Account>([SELECT Id, FirstName,LastName,Name,Mobile_Country_Code__c,Nationality__c,
                                                                    Passport_Number__c, Passport_Expiry_Date__c, 
                                                                    type,Sync_Customer_to_Oracle__c, Country__c, City__c, EID_Number__c, EID_Expiry_Date__c, 
                                                                    Postal_Code__c,Mobile_Number__c, Email_Address__c 
                                                                    FROM Account 
                                                                    WHERE Mobile_Number__c IN: phoneMobileSet
                                                                    ]);
        
        return existingAccountMap;
    }
    
    public class DuplicateAccountWrapper{
        public String attributeType; //Email or MobileNumber
        public Map<String,List<Account>> matchedAccountsMap; 
    }
}