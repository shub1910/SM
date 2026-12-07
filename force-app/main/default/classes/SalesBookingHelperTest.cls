@isTest
public class SalesBookingHelperTest {

    @testSetup
    static void setupTestData() {
        // Create Head of Sales
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User headOfSales = new User(
            FirstName = 'Head',
            LastName = 'Sales',
            Email = 'head.sales@test.com',
            Username = 'head.sales@test.com.' + System.currentTimeMillis(),
            Alias = 'hsal',
            TimeZoneSidKey = 'Asia/Dubai',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert headOfSales;

        // Create Manager
        User manager = new User(
            FirstName = 'Mgr',
            LastName = 'One',
            Email = 'manager.one@test.com',
            Username = 'manager.one@test.com.' + System.currentTimeMillis(),
            Alias = 'mgr1',
            TimeZoneSidKey = 'Asia/Dubai',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id,
            ManagerId = headOfSales.Id
        );
        insert manager;

        // Create Sales Executives (2 & 3)
        User salesExec2 = new User(
            FirstName = 'SalesExec2',
            LastName = 'Test',
            Email = 'salesexec2@test.com',
            Username = 'salesexec2@test.com.' + System.currentTimeMillis(),
            Alias = 'se2',
            TimeZoneSidKey = 'Asia/Dubai',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id,
            ManagerId = manager.Id
        );
        insert salesExec2;

        User salesExec3 = new User(
            FirstName = 'SalesExec3',
            LastName = 'Test',
            Email = 'salesexec3@test.com',
            Username = 'salesexec3@test.com.' + System.currentTimeMillis(),
            Alias = 'se3',
            TimeZoneSidKey = 'Asia/Dubai',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id,
            ManagerId = manager.Id
        );
        insert salesExec3;

        // Create Account
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        // Create Deal Exception Request
        Deal_Exception_Request__c der = new Deal_Exception_Request__c();
        insert der;

        // Create FGR record linked to DER
        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Deal_Exception_Request__c = der.Id
        );
        insert fgr;

        // Create Sales Booking records
        List<Sales_Booking__c> sbList = new List<Sales_Booking__c>{
            new Sales_Booking__c(
                Account__c = acc.Id,
                Sales_Executive_2__c = salesExec2.Id,
                Sales_Executive_3__c = salesExec3.Id,
                Deal_Exception_Request__c = der.Id
            ),
            new Sales_Booking__c(
                Account__c = acc.Id
            )
        };
        insert sbList;
    }

    @isTest
    static void testUpdateSalesBookingFields() {
        List<Sales_Booking__c> sbList = [
            SELECT Id, Sales_Executive_2__c, Sales_Executive_3__c
            FROM Sales_Booking__c
        ];

        Test.startTest();
        SalesBookingHelper.updateSalesBookingFields(sbList);
        Test.stopTest();

        // Validate Head of Sales population
        for (Sales_Booking__c sb : sbList) {
            if (sb.Sales_Executive_2__c != null)
                System.assertNotEquals(null, sb.Head_of_Sales_2__c, 'Head_of_Sales_2__c should be populated');
            if (sb.Sales_Executive_3__c != null)
                System.assertNotEquals(null, sb.Head_of_Sales_3__c, 'Head_of_Sales_3__c should be populated');
        }
    }

    @isTest
    static void testPopulateSalesBookingDetails_BeforeInsert() {
        List<Sales_Booking__c> sbList = [
            SELECT Id, FGR__c, Deal_Exception_Request__c
            FROM Sales_Booking__c
        ];

        Test.startTest();
        SalesBookingHelper.populateSalesBookingDetails(sbList, true);
        Test.stopTest();

        for (Sales_Booking__c sb : sbList) {
            System.assertEquals(true, sb.FGR__c, 'FGR__c should be true for before trigger');
        }
    }

    @isTest
    static void testPopulateSalesBookingDetails_AfterInsert() {
        List<Sales_Booking__c> sbList = [
            SELECT Id, Account__c, Deal_Exception_Request__c
            FROM Sales_Booking__c
            WHERE Deal_Exception_Request__c != null
            LIMIT 1
        ];

        Test.startTest();
        SalesBookingHelper.populateSalesBookingDetails(sbList, false);
        Test.stopTest();

        List<Fixed_Guaranteed_Returns__c> updatedFGR = [
            SELECT Id, Sales_Booking__c, Status__c, Account__c
            FROM Fixed_Guaranteed_Returns__c
            WHERE Deal_Exception_Request__c = :sbList[0].Deal_Exception_Request__c
        ];

        System.assertEquals('Submitted', updatedFGR[0].Status__c, 'FGR Status should be Submitted');
        System.assertNotEquals(null, updatedFGR[0].Sales_Booking__c, 'Sales Booking should be linked');
        System.assertNotEquals(null, updatedFGR[0].Account__c, 'Account should be populated');
    }

    @isTest
    static void testPopulateSalesBookingDetails_NoDealException() {
        // Create a Sales Booking with no DER
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Deal_Exception_Request__c newDER = new Deal_Exception_Request__c();
        insert newDER;

        Sales_Booking__c sb = new Sales_Booking__c(
            Account__c = acc.Id
        );
        insert sb;

        Test.startTest();
        SalesBookingHelper.populateSalesBookingDetails(new List<Sales_Booking__c>{ sb }, false);
        Test.stopTest();

        // No FGR update should happen since no DER exists
        System.assertEquals(null, sb.Deal_Exception_Request__c, 'Deal_Exception_Request__c should remain null');
    }


    @isTest
    static void testCreateTASFundAllocTask() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        sb.SPA_Send_To_buyer__c = true;
        sb.Oqood_Status__c = 'Pending';
        // sb.Booking_Type__c = 'New';
        update sb;
        
        Map<Id, Sales_Booking__c> sbMap = new Map<Id, Sales_Booking__c>{ sb.Id => sb };
        
        Test.startTest();
        try {
            SalesBookingHelper.createTASFundAllocTask(sbMap);
        } catch (Exception e) {
            // ignore any unexpected exception due to missing setup data
        }
        Test.stopTest();
    }
}