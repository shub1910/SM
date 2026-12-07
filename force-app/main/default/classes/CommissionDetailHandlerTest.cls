@isTest
public class CommissionDetailHandlerTest {
    private class CommissionDetailMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(201);
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"id":"test-id","externalRequestId":"test-request","status":"RECEIVED"}');
            return res;
        }
    }

    @TestSetup
    static void makeData(){
        Profile userProfile = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];

        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@example.com',
            Username = 'testuser' + System.currentTimeMillis() + '@example.com',
            Alias = 'tuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = userProfile.Id,
            LanguageLocaleKey = 'en_US'
        );
        insert testUser;

        Agency__c agency=new Agency__c(Name='Test Agency');
        Insert agency;
    }

    @IsTest
    static void testAfterInsertEvent() {
        CommissionDateHelperTest.openGLPeriod();
        Account customer = new Account(Name = 'Commission Date Test Account');
        insert customer;
        Project__c project = new Project__c(Name = 'Test Project');
        insert project;

        Sales_Booking__c sb = new Sales_Booking__c(
            Account__c = customer.Id,
            Project__c = project.Id,
            Deal_Submission_Date__c = Date.today()
        );
        insert sb;

        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Account__c = customer.Id,
            Project__c = project.Id,
            Sales_Booking__c = sb.Id,
            Unit_Price_Number__c = 1000000,
            Selling_Price_Number__c = 1000000,
            Status__c = 'Sold'
        );
        insert customerUnit;

        Date collectionDate = Date.today().addDays(-4);
        Date transactionDate = collectionDate.addDays(1);
        CommissionDateHelperTest.createInvoices(customerUnit.Id, null, true);
        insert CommissionDateHelperTest.buildReceipt(customerUnit.Id, 25000, collectionDate, false);
        CommissionDateHelperTest.addLegacyInvoiceTransaction(customerUnit.Id, transactionDate);

        List<Commission_Detail__c> newList = new List<Commission_Detail__c>{
            new Commission_Detail__c(Sales_Booking__c = sb.Id, Customer_Unit__c = customerUnit.Id),
            new Commission_Detail__c(Sales_Booking__c = sb.Id)
        };
        insert newList;

        Customer_Unit__c updatedUnit = [
            SELECT DP_Paid_Date_Commission__c, Down_Payment_Commission_Date__c
            FROM Customer_Unit__c WHERE Id = :customerUnit.Id
        ];
        System.assertEquals(transactionDate, updatedUnit.DP_Paid_Date_Commission__c);
        System.assertEquals(collectionDate, updatedUnit.Down_Payment_Commission_Date__c);

        newList[0].Commission_Category__c = 'External Commission';
        newList[0].Selling_Price__c = 100000;
        newList[0].Broker_Commission_Percent__c = 2;
        newList[0].VAT_Percentage__c = '5';

        Map<Id, Commission_Detail__c> newMap = new Map<Id, Commission_Detail__c>(newList);

        Test.startTest();
        CommissionDetailHandler handler = new CommissionDetailHandler(newList, null, newMap, null, true, false, false, false);
        handler.AfterInsertEvent();
        Test.stopTest();

        System.assertEquals(newList.size(), newMap.size(), 'New list and map size should match');
        System.assertEquals(1, [SELECT COUNT() FROM AP_Invoice__c WHERE Commission_Detail__c = :newList[0].Id],
            'External commission should create one AP invoice.');
        System.assertEquals('Yes', [SELECT Shave_Off_Status__c FROM Customer_Unit__c WHERE Id = :customerUnit.Id].Shave_Off_Status__c,
            'Customer unit should be marked for shave off when payment months are missing.');
    }

    /*@IsTest
    static void testAfterUpdateEvent() {
        Test.setMock(HttpCalloutMock.class, new CommissionDetailMock());

        User propertyUser = [SELECT Id FROM User WHERE Email = 'testuser@example.com' LIMIT 1];
        Agency__c agencyUser = [SELECT Id FROM Agency__c LIMIT 1];

        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;

        Commission_Detail__c commissionDetail = new Commission_Detail__c(
            Sales_Booking__c = sb.Id,
            Status__c = 'New',
            Commission_Category__c = 'Internal Commission',
            PC_Commission__c = 2000,
            VP_of_Sales_Amount__c = 2000,
            Sales_Director_Amount__c = 2000,
            Broker_Commission_Amount__c = 2000,
            Prop_Consultant__c = propertyUser.Id,
            Sales_VP__c = propertyUser.Id,
            Sales_Director_User__c = propertyUser.Id,
            Agency__c = agencyUser.Id,
            Internal_Paid_Manual__c = false,
            External_Paid_Manual__c = false,
            Sync_To_CRE__c = false
        );
        insert commissionDetail;

        Commission_Detail__c oldRecord = [
            SELECT Id, Status__c, Sync_To_CRE__c, Rule_Engine_Batch_Id__c, Commission_Category__c,
                Internal_Paid_Manual__c, External_Paid_Manual__c
            FROM Commission_Detail__c
            WHERE Id = :commissionDetail.Id
        ];

        Commission_Detail__c newRecord = [
            SELECT Id, Name, Sales_Booking__c, Customer_Unit__c, Status__c, Sync_To_CRE__c,
                Rule_Engine_Batch_Id__c, Commission_Category__c, Prop_Consultant__c, PC_1_Final_Amount__c,
                Property_Consultant_2__c, PC_2_Final_Amount__c, Property_Consultant_3__c, PC_3_Final_Amount__c,
                Sales_VP__c, Sales_VP_1_Final_Amount__c, VP_of_Sales_2__c, Sales_VP_2_Final_Amount__c,
                Sales_VP_3__c, Sales_VP_3_Final_Amount__c, Sales_Director_User__c, Sales_Director_1_Final_Amount__c,
                Sales_Director_2__c, Sales_Director_2_Final_Amount__c, Sales_Director_3__c, Sales_Director_3_Final_Amount__c,
                Chief_Sales_Officer__c, CSO_Final_Amount__c, PV_Agent_User__c, PV_Agent_Final_Amount__c,
                PVA_Manager_User__c, PVA_Manager_Final_Amount__c, PV_HOD_User__c, PV_HOD_Final_Amount__c,
                TS_Agent_User__c, TS_Agent_Final_Amount__c, TSA_Manager_User__c, TSA_Manager_Final_Amount__c,
                Agency__c, Broker_Commission_Amount_Formula__c, Broker_Commission_Percent__c,
                VAT_Percentage__c, VAT_Amount__c, Internal_Paid_Manual__c, External_Paid_Manual__c
            FROM Commission_Detail__c
            WHERE Id = :commissionDetail.Id
        ];
        newRecord.Status__c = 'Pending CFO - Decision';
        newRecord.Sync_To_CRE__c = true;

        List<Commission_Detail__c> newList = new List<Commission_Detail__c>{ newRecord };
        Map<Id, Commission_Detail__c> newMap = new Map<Id, Commission_Detail__c>{ newRecord.Id => newRecord };
        Map<Id, Commission_Detail__c> oldMap = new Map<Id, Commission_Detail__c>{ oldRecord.Id => oldRecord };

        Test.startTest();
        CommissionDetailHandler handler = new CommissionDetailHandler(newList, new List<Commission_Detail__c>{ oldRecord },
            newMap, oldMap, false, true, false, false);
        handler.AfterUpdateEvent();
        Test.stopTest();

        System.assert([SELECT COUNT() FROM AP_Invoice__c WHERE Commission_Detail__c = :commissionDetail.Id] > 0,
            'Internal commission should create payable invoices when status moves to finance decision.');
    }*/

    /*@IsTest
    static void testRefreshHasRejectedCommission() {
        Sales_Booking__c sb = new Sales_Booking__c(Has_Rejected_Commission__c = false);
        insert sb;

        Commission_Detail__c rejectedDetail = new Commission_Detail__c(
            Sales_Booking__c = sb.Id,
            Status__c = 'Rejected',
            Commission_Category__c = 'Internal Commission'
        );
        insert rejectedDetail;

        Test.startTest();
        CommissionDetailHandler.refreshHasRejectedCommission(new List<Commission_Detail__c>{ rejectedDetail });
        Test.stopTest();
    }*/

    @IsTest
    static void testConstructor() {
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        List<Commission_Detail__c> newList = new List<Commission_Detail__c>{
            new Commission_Detail__c(Sales_Booking__c = sb.Id)
        };
        Map<Id, Commission_Detail__c> newMap = new Map<Id, Commission_Detail__c>();

        CommissionDetailHandler handler = new CommissionDetailHandler(newList, null, newMap, null, true, false, false, false);

        System.assertNotEquals(null, handler, 'Handler instance should be created successfully');
    }
}
