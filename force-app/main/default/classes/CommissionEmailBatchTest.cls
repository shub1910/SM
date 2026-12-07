@isTest
public class CommissionEmailBatchTest {

    @isTest
    static void testFullBatchExecution() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User salesManager = new User(
            FirstName = 'Sales',
            LastName = 'Manager',
            Email = 'sales.manager@test.com',
            Username = 'sales.manager.' + DateTime.now().getTime() + '@test.com',
            Alias = 'sman',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert salesManager;

        User headOfSales = new User(
            FirstName = 'Head',
            LastName = 'Sales',
            Email = 'head.sales@test.com',
            Username = 'head.sales.' + DateTime.now().getTime() + '@test.com',
            Alias = 'hsal',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert headOfSales;

        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;

        Sales_Booking__c booking = new Sales_Booking__c(
            Sales_Manager__c = salesManager.Id,
            Head_of_Sales__c = headOfSales.Id,
            Project__c = proj.Id
        );
        insert booking;

        Customer_Unit__c unit = new Customer_Unit__c(
            Name = 'Test Unit',
            Project__c = proj.Id,
            Sales_Booking__c = booking.Id
        );
        insert unit;

        Agency__c agency = new Agency__c(
            Name = 'Test Agency',
            Company_Email__c = 'agency@test.com',
            Company_Alternate_Email_1__c = 'altagency@test.com'
        );
        insert agency;

        Commission_Detail__c commission = new Commission_Detail__c(
            Status__c = 'Paid',
            Paid_Date__c = Date.today(),
            Is_Email_Sent__c = false,
            Commission_Category__c = 'External Commission',
            Customer_Unit__c = unit.Id,
            Sales_Booking__c = booking.Id,
            Agency__c = agency.Id,
            Broker_Commission_Percent__c = 20,
            VAT_Percentage__c = '5',
            Selling_Price__c = 200
        );
        insert commission;

        Test.startTest();
        Database.executeBatch(new CommissionEmailBatch(), 1);
        Test.stopTest();

    }
}