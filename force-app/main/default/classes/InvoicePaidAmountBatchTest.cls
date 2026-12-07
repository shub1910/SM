@IsTest
private class InvoicePaidAmountBatchTest {
    
    /**
     * @TestSetup
     * Creates baseline data for tests using minimal required fields
     */
    @TestSetup
    static void setupData() {
        // Create basic test data directly to avoid issues with factory methods
        Account acc = new Account();
        acc.Name = 'Test Account';
        insert acc;
        
        // Create Project
        Project__c proj = new Project__c(
            Name = 'Test Project',
            Project_Code__c = 'TEST001',
            Master_Developer__c = 'Test Developer',
            Country__c = 'United Arab Emirates'
        );
        insert proj;

        // Create Lead directly
        Lead ld = new Lead();
        ld.LastName = 'Test';
        ld.Status = 'New';
        ld.Email = 'test@test.com';
        ld.MobilePhone = '12345678';
        ld.OwnerId = UserInfo.getUserId();
        insert ld;
        
        // Create Sales Booking
        Sales_Booking__c sb = new Sales_Booking__c();
        sb.Last_Name__c = 'Test';
        sb.Lead__c = ld.Id;
        sb.Account__c = acc.Id;
        sb.Project__c = proj.Id;
        sb.Mobile__c = '1234567890';
        sb.Not_To_Create_CD__c = false;
        sb.Commission_Created__c = false;
        sb.Deal_Submission_Date__c = Date.today().addDays(1);
        insert sb;

        // Create Customer Units using factory method (avoiding writeable fields)
        Customer_Unit__c unitWithInvoices = new Customer_Unit__c(
            Name = 'Unit With Invoices',
            Account__c = acc.Id,
            Project__c = proj.Id,
            Sales_Booking__c = sb.Id
        );
        Customer_Unit__c unitWithoutInvoices = new Customer_Unit__c(
            Name = 'Unit Without Invoices',
            Account__c = acc.Id,
            Project__c = proj.Id,
            Sales_Booking__c = sb.Id
        );
        insert new List<Customer_Unit__c>{ unitWithInvoices, unitWithoutInvoices };

        // Create Invoice__c records with minimal required fields
        Invoice__c invoice1 = new Invoice__c(
            Customer_Unit__c = unitWithInvoices.Id,
            Sales_Booking__c = sb.Id
        );
        
        Invoice__c invoice2 = new Invoice__c(
            Customer_Unit__c = unitWithInvoices.Id,
            Sales_Booking__c = sb.Id
        );
        
        insert new List<Invoice__c>{ invoice1, invoice2 };
    }

    /**
     * Test that the batch executes without errors
     */
    @IsTest
    static void testBatchExecution() {
        Test.startTest();
        Database.executeBatch(new InvoicePaidAmountBatch(), 10);
        Test.stopTest();
    }

    /**
     * Test that the schedulable interface works
     */
    @IsTest
    static void testSchedulableExecution() {
        Test.startTest();
        new InvoicePaidAmountBatch().execute((SchedulableContext) null);
        Test.stopTest();
    }
}