/**
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 * Class Name      : EmailCaseCustomerResolver
 * Author          : pruthvi
 * Created Date    : Jan 26, 2026
 * Last Modified By: pruthvi
 * Last Modified On: Jan 26, 2026
 * Description     : Resolves Account, Sales Booking, and Customer Unit for Email-to-Case. Falls back to Dummy records when no registered customer is found.
 *  Bitrix-23950
 * Change History  :
 *  Date          │   Author     │   Change
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 *  Jan 26, 2026  │ pruthvi   │ Initial version
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 */
public class EmailCaseCustomerResolver {
    private static final String TEMPLATE_REGISTERED   = 'Registered Customer Reply';
    private static final String TEMPLATE_UNREGISTERED = 'Unregistered Customer Reply';

    public static void resolve(List<Case> newCases) {

        if (newCases == null || newCases.isEmpty()) {
            return;
        }

       
        List<Case> emailCases = new List<Case>();
        Set<String> senderEmails = new Set<String>();

        for (Case c : newCases) {
            if (
                c.Origin == 'Email' &&
                String.isNotBlank(c.SuppliedEmail)
            ) {
                emailCases.add(c);
                senderEmails.add(c.SuppliedEmail.toLowerCase());
            }
        }

        if (emailCases.isEmpty()) {
            return;
        }

    
        Map<String, SObject> dummyData = loadDummyData();
        Account dummyAccount       = (Account) dummyData.get('ACCOUNT');
        Sales_Booking__c dummySB   = (Sales_Booking__c) dummyData.get('BOOKING');
        Customer_Unit__c dummyCU   = (Customer_Unit__c) dummyData.get('UNIT');

   
        Map<String, Account> emailToAccount = new Map<String, Account>();

        for (Account acc : [
            SELECT Id, Email_Address__c, PersonEmail
            FROM Account
            WHERE Email_Address__c IN :senderEmails
            OR PersonEmail IN :senderEmails
        ]) {
            if (acc.Email_Address__c != null) {
                emailToAccount.put(acc.Email_Address__c.toLowerCase(), acc);
            }
            else if (string.isNotBlank(acc.PersonEmail)){
                emailToAccount.put(acc.PersonEmail.toLowerCase(), acc);
            }
        }

    
        Set<Id> accountIds = new Set<Id>();
        for (Account acc : emailToAccount.values()) {
            accountIds.add(acc.Id);
        }

 
        Map<Id, Sales_Booking__c> accountToLatestBooking = new Map<Id, Sales_Booking__c>();

        if (!accountIds.isEmpty()) {
            for (Sales_Booking__c sb : [
                SELECT Id, Account__c, CreatedDate
                FROM Sales_Booking__c
                WHERE Account__c IN :accountIds
                ORDER BY CreatedDate DESC
            ]) {
                if (!accountToLatestBooking.containsKey(sb.Account__c)) {
                    accountToLatestBooking.put(sb.Account__c, sb);
                }
            }
        }

   
        Map<Id, Customer_Unit__c> bookingToLatestUnit = new Map<Id, Customer_Unit__c>();

        if (!accountToLatestBooking.isEmpty()) {
            for (Customer_Unit__c cu : [
                SELECT Id, Sales_Booking__c, CreatedDate
                FROM Customer_Unit__c
                WHERE Sales_Booking__c IN :accountToLatestBooking.values()
                AND Unit_Active__c = 'Yes'
                ORDER BY CreatedDate DESC
            ]) {
                if (!bookingToLatestUnit.containsKey(cu.Sales_Booking__c)) {
                    bookingToLatestUnit.put(cu.Sales_Booking__c, cu);
                }
            }
        }
        Map<Id, Customer_Unit__c> accountToLatestCU = new Map<Id, Customer_Unit__c>();

        for (Customer_Unit__c cu : [
            SELECT Id, Account__c, CreatedDate
            FROM Customer_Unit__c
            WHERE Account__c IN :accountIds
            AND Unit_Active__c = 'Yes'
            ORDER BY CreatedDate DESC
        ]) {
            if (!accountToLatestCU.containsKey(cu.Account__c)) {
                accountToLatestCU.put(cu.Account__c, cu);
            }
        }


 
        List<Case> casesToUpdate = new List<Case>();

        for (Case c : emailCases) {

            String emailKey = c.SuppliedEmail.toLowerCase();

            Account acc;
            Sales_Booking__c sb;
            Customer_Unit__c cu;
            Boolean isDummy = false;
            if (emailToAccount.containsKey(emailKey)) {
         
                acc = emailToAccount.get(emailKey);
                sb  = accountToLatestBooking.get(acc.Id);
                cu = null;
                if (sb != null && bookingToLatestUnit.containsKey(sb.Id)) {
                    cu = bookingToLatestUnit.get(sb.Id);
                } else if (accountToLatestCU.containsKey(acc.Id)) {
                    cu = accountToLatestCU.get(acc.Id);
                }

            } else {

                acc = dummyAccount;
                sb  = dummySB;
                cu  = dummyCU;
                isDummy = true; 
            }

            if (acc == null) {
                continue; 
            }

            Case upd = new Case(Id = c.Id);
            Boolean changed = false;

            if (c.AccountId == null) {
                upd.AccountId = acc.Id;
                changed = true;
            }

            if (sb != null && c.New_Sales_Booking__c == null) {
                upd.New_Sales_Booking__c = sb.Id;
                changed = true;
            }

            if (cu != null && c.Existing_Customer_Unit__c  == null) {
                upd.Existing_Customer_Unit__c  = cu.Id;
                changed = true;
            }

            if (changed || isDummy || c.Email_Template_Used__c == null) {

                 if (isDummy) {
                        upd.Is_Dummy__c = true;
                        upd.Email_Template_Used__c = TEMPLATE_UNREGISTERED;
                    } else {
                        upd.Is_Dummy__c = false;
                        upd.Email_Template_Used__c = TEMPLATE_REGISTERED;
                    }

                    casesToUpdate.add(upd);
                }

        }

        if (!casesToUpdate.isEmpty()) {
            update casesToUpdate;
        }
    }

    private static Map<String, SObject> loadDummyData() {

        Map<String, SObject> result = new Map<String, SObject>();

        try {
            Account dummyAcc = [
                SELECT Id
                FROM Account
                WHERE Name = 'Valued Client'
                LIMIT 1
            ];

            Sales_Booking__c dummySB = [
                SELECT Id
                FROM Sales_Booking__c
                WHERE Dummy__c = true
                AND Account__c = :dummyAcc.Id
                LIMIT 1
            ];

            Customer_Unit__c dummyCU = [
                SELECT Id
                FROM Customer_Unit__c
                WHERE Sales_Booking__c = :dummySB.Id
                LIMIT 1
            ];

            result.put('ACCOUNT', dummyAcc);
            result.put('BOOKING', dummySB);
            result.put('UNIT', dummyCU);

        } catch (Exception e) {
        }

        return result;
    }
}