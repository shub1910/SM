// Created by suresh

@isTest
private class SalesBookingPDFControllerTest {

    private static String getAnyNationalityValue() {
        Schema.SObjectField fld = Schema.SObjectType.Account.fields.getMap().get('Nationality__c');
        if (fld == null) {
            return 'India'; 
        }
        Schema.DescribeFieldResult dfr = fld.getDescribe();
        List<Schema.PicklistEntry> entries = dfr.getPicklistValues();
        if (entries != null && !entries.isEmpty()) {
            return entries[0].getValue();
        } 
        return 'India';
    }

    @isTest
    static void testControllerLoadsFgrAndBuyer() {
        Account acc = new Account(
            Name = 'Test Account',
            Nationality__c = getAnyNationalityValue(),
            Passport_Number__c = 'P1234567'
        );
        insert acc;

        Operating_Units__c bu = new Operating_Units__c(
            Name = 'Test Business Unit'
        );
        insert bu;

        Project__c proj = new Project__c(
            Name = 'Test Project',
            Master_Community__c = 'Test Community',
            Operating_Unit__c = bu.Id
        );
        insert proj;

        Sales_Booking__c sb = new Sales_Booking__c(
            List_of_Units__c = 'Unit-101,Unit-102',
            Project__c = proj.Id
        );
        insert sb;

        Buyer__c buyer = new Buyer__c(
            Sales_Booking__c = sb.Id,
            Buyer_Type__c = 'Individual',
            Account__c = acc.Id
        );
        insert buyer;

        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Agreement_Start_Date__c = Date.today().addDays(1),
            Sales_Booking__c = sb.Id
        );
        insert fgr;

        
        PageReference pr = new PageReference('/apex/FakePageForTest');
        pr.getParameters().put('id', fgr.Id);
        Test.setCurrentPage(pr);

        Test.startTest();
            SalesBookingPDFController controller = new SalesBookingPDFController();
        Test.stopTest();

    }

    @isTest
    static void testControllerWhenNoBuyers() {
        Operating_Units__c bu2 = new Operating_Units__c(Name = 'BU-NoBuyer');
        insert bu2;

        Project__c proj2 = new Project__c(
            Name = 'Project-NoBuyer',
            Master_Community__c = 'MC-2',
            Operating_Unit__c = bu2.Id
        );
        insert proj2;

        Sales_Booking__c sb2 = new Sales_Booking__c(
            Project__c = proj2.Id
        );
        insert sb2;

        Fixed_Guaranteed_Returns__c fgr2 = new Fixed_Guaranteed_Returns__c(
            Agreement_Start_Date__c = Date.today(),
            Sales_Booking__c = sb2.Id
        );
        insert fgr2;

        PageReference pr = new PageReference('/apex/FakePageForTest2');
        pr.getParameters().put('id', fgr2.Id);
        Test.setCurrentPage(pr);

        Test.startTest();
            SalesBookingPDFController controller2 = new SalesBookingPDFController();
        Test.stopTest();
    }


    /*******************************************************************
     * test class for — FGRAgreementController TEST
     * Added by Pruthvi
     *******************************************************************/
        @isTest
    static void testFGRAgreementController() {

        Operating_Units__c ou = new Operating_Units__c(Name = 'OU Test');
        insert ou;

        
        Project__c proj = new Project__c(
            Name = 'Project Test',
            Operating_Unit__c = ou.Id
        );
        insert proj;

        
        Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = proj.Id
        );
        insert sb;

        
        Buyer__c buyer = new Buyer__c(
            Sales_Booking__c = sb.Id,
            Buyer_Type__c = 'Individual',
            Nationality__c = 'India',
            Passport_Number__c = 'A12345'
        );
        insert buyer;

        
        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Agreement_Start_Date__c = Date.today(),
            Sales_Booking__c = sb.Id
        );
        insert fgr;

        ApexPages.StandardController sc = new ApexPages.StandardController(fgr);

        Test.startTest();
            FGRAgreementController controller = new FGRAgreementController(sc);
        Test.stopTest();



    }
}