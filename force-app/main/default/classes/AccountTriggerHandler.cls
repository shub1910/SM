public class AccountTriggerHandler {
    
    @testVisible private static Boolean userBypassFlag;
    
    public static Boolean isBypassEnabled() {
        return System.Label.Bypass_Account_Trigger == 'true' || getCurrentUserBypassFlag();
    }
    
    private static Boolean getCurrentUserBypassFlag() {
        if (userBypassFlag == null) {
            userBypassFlag = [SELECT Bypass_Process__c FROM User WHERE Id = :UserInfo.getUserId()].Bypass_Process__c;
        }
        return userBypassFlag;
    }

    public static void handleAfterInsert(List<Account> newAccounts) {
        CTI_PhoneMaskingHelper.processRecords(newAccounts, null, 'Account');
        CountryTimezoneHelper.updateTimezoneForRecords(newAccounts);
    }
    
    public static void handleAfterUpdate(List<Account> updatedAccounts, Map<Id, Account> oldAccountMap) {
        CTI_PhoneMaskingHelper.processRecords(updatedAccounts, oldAccountMap, 'Account');
        sendSupplierSyncFromAccountToFusion(updatedAccounts, oldAccountMap);
        sendRecordsToUpdateTimezone(updatedAccounts, oldAccountMap);
    }

    public static void sendSupplierSyncFromAccountToFusion(List<Account> updatedAccounts, Map<Id, Account> oldAccountMap) {
        List<Id> accountIdsToSync = new List<Id>();
        
        for(Account acc: updatedAccounts) {
            if(acc.Sync_Customer_to_Oracle__c == true && oldAccountMap.get(acc.Id).Sync_Customer_to_Oracle__c != true) {
                accountIdsToSync.add(acc.Id);
            }
        }

        if(!accountIdsToSync.isEmpty()) {
            SupplierMasterOutbound.sendSupplierSyncFromAccountToFusion(accountIdsToSync);
        }
    }
    
    public static void sendRecordsToUpdateTimezone(List<Account> updatedAccounts, Map<Id, Account> oldAccountMap) {
        List<Account> accountsWithCountryChange = new List<Account>();
        for (Account acc : updatedAccounts) {
            Account oldAcc = oldAccountMap.get(acc.Id);
            if (acc.Country_of_Residence__c != oldAcc.Country_of_Residence__c) {
                accountsWithCountryChange.add(acc);
            }
        }
        if (!accountsWithCountryChange.isEmpty()) {
            CountryTimezoneHelper.updateTimezoneForRecords(accountsWithCountryChange);
        }
    }
        
}