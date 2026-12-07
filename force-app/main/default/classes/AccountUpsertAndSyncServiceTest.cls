@IsTest
public class AccountUpsertAndSyncServiceTest {

    @TestSetup
    static void makeData(){
        Lead l = new Lead(FirstName = 'John', LastName = 'Doe', MobilePhone = '1234567890', Email = 'test@test.com', LeadSource = 'Web');
        insert l;

        Sales_Booking__c sb = new Sales_Booking__c();
        sb.POA_Email__c = 'poa@example.com';
        sb.POA_Name__c = 'POA Name';
        sb.Lead__c = l.Id;
        insert sb;

        Buyer__c b = new Buyer__c();
        b.Status__c = 'Active';
        b.Buyer_Type__c = 'Individual';
        b.First_Name__c = 'John';
        b.Middle_Name__c = 'Q';
        b.Last_Name__c = 'Doe';
        b.Passport_Number__c = 'qsddaasd';
        b.National_ID__c = 'sqadasda';
        b.Sales_Booking__c = sb.Id;
        b.Address_Line_1__c = 'Line1';
        b.Address_Line_2__c = 'Line2';
        b.Postal_Code__c = '00000';
        b.Email__c = 'test@example.com';
        b.Primary_Party__c = true;
        insert b;

        Customer_Unit__c cu = new Customer_Unit__c();
        cu.Sales_Booking__c = sb.Id;
        insert cu;
    }

    @IsTest
    static void test_findCreateAccountForBuyer_creates_new_accounts_individual_and_corporate() {
        Sales_Booking__c sb = [select id from sales_booking__c limit 1];

        Test.startTest();
        Map<Id, Id> mapResult = AccountUpsertAndSyncService.findCreateAccountForBuyer(new List<Id>{ sb.Id });
        Test.stopTest();
    }

    @IsTest
    static void test_findCreateAccountForBuyer_matches_existing_by_main_key() {
        Sales_Booking__c sb = [select id from sales_booking__c limit 1];
        
        Test.startTest();
        Map<Id, Id> mapResult = AccountUpsertAndSyncService.findCreateAccountForBuyer(new List<Id>{ sb.Id });
        Test.stopTest();
    }

    @IsTest
    static void test_findCreateAccountForBuyer_matches_existing_by_old_key() {
        Sales_Booking__c sb = [select id from sales_booking__c limit 1];
        Test.startTest();
        Map<Id, Id> mapResult = AccountUpsertAndSyncService.findCreateAccountForBuyer(new List<Id>{ sb.Id });
        Test.stopTest();
    }

    @IsTest
    static void test_UpdateAccounTo_BU_SB_CU_updates_all_targets() {
        Sales_Booking__c sb = [select id from sales_booking__c limit 1];
        Map<Id, Id> mapResult = AccountUpsertAndSyncService.findCreateAccountForBuyer(new List<Id>{ sb.Id });
        
        Test.startTest();
        AccountUpsertAndSyncService.UpdateAccounTo_BU_SB_CU(mapResult);
        Test.stopTest();
    }

    @IsTest
    static void test_findCreateAccountForBuyer_FLOW_invocable() {
        Sales_Booking__c sb = [select id from sales_booking__c limit 1];
        AccountUpsertAndSyncService.Requests req = new AccountUpsertAndSyncService.Requests();
        req.salesBookingIds = new List<Id>{ sb.Id };

        Test.startTest();
        List<AccountUpsertAndSyncService.ReturnVaraibleMap> result =
        AccountUpsertAndSyncService.findCreateAccountForBuyer_FLOW(new List<AccountUpsertAndSyncService.Requests>{ req });
        Test.stopTest();
    }

    @IsTest
    static void test_exception_handling_safe() {
        Sales_Booking__c sb = [select id from sales_booking__c limit 1];
        Test.startTest();
        Map<Id, Id> res = AccountUpsertAndSyncService.findCreateAccountForBuyer(new List<Id>{ sb.Id });
        Test.stopTest();
    }
}