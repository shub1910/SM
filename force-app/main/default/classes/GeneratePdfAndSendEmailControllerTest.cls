@isTest
public class GeneratePdfAndSendEmailControllerTest {
    public class SalesOfferWrapper {
        public String firstName { get; set; }
        public String lastName { get; set; }
        public String customerEmail { get; set; }
        public String mobileCountryCode { get; set; }
        public String mobile { get; set; }
        public List<InventoryWrapper> Inventory { get; set; }
    }
    public class InventoryWrapper {
        public Id itemId { get; set; }
        public Id projectId { get; set; }
        public Id selectedPaymentPlanId { get; set; }
        public Decimal price { get; set; }
        public List<PaymentScheduleItemWrapper> paymentLines { get; set; }
    }
    public class PaymentScheduleItemWrapper {
        public String installmentName { get; set; }
        public String percent { get; set; }
        public Id milestoneName { get; set; }
    }
	@TestSetup
    static void setupTestData() {
        // Create test Project
        Project__c project = new Project__c(
            Name = 'Test Project',
            Project_Code__c = 'TEST001'
        );
        insert project;
        
        // Create test Building
        Building__c building = new Building__c(
            Name = 'Test Building',
            Building_Code__c = 'B001',
            Project__c = project.Id
        );
        insert building;
        
        // Create test Inventory
        Inventory__c inventory = new Inventory__c(
            Unit_Code__c = 'U001',
            Building__c = building.Id,
            Project__c = project.Id,
            Unit_Type__c = 'Residential',
            Usage_Type__c = 'Residential'
        );
        insert inventory;
        
        // Create Payment Plan
        Payment_Plan__c paymentPlan = new Payment_Plan__c(
            Name = 'Test Payment Plan',
            Project__c = project.Id
        );
        insert paymentPlan;
        
        // Create Payment Milestone
        Payment_Milestones__c milestone = new Payment_Milestones__c(
            Milestone_Event__c = 'Due On'
        );
        insert milestone;
        
        // Create Payment Schedule
        Payment_Schedule__c schedule = new Payment_Schedule__c(
            Payment_Plan__c = paymentPlan.Id,
            Payment_Milestone__c = milestone.Id,
            Percent__c = 10,
            Installment__c = 'DP',
            Date__c = Date.today()
        );
        insert schedule;
    }
    @isTest
    static void testDirectlyCreateSO() {
        // Test directlyCreateSO method
        Boolean result = GeneratePdfAndSendEmailController.directlyCreateSO();
        System.assertNotEquals(null, result, 'Result should not be null');
    }
    @isTest
    static void testGetPickListValues() {
        // Test getPickListValues method
        List<String> picklistValues = GeneratePdfAndSendEmailController.getPickListValues();
        System.assertNotEquals(null, picklistValues, 'Picklist values should not be null');
    }
     @isTest
    static void testCreateSalesOfferRecords() {
        // Get test data
        Project__c project = [SELECT Id FROM Project__c LIMIT 1];
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];
        Payment_Plan__c paymentPlan = [SELECT Id FROM Payment_Plan__c LIMIT 1];
        
        // Create test wrapper data
        SalesOfferWrapper wrapper = new SalesOfferWrapper();
        wrapper.firstName = 'Test';
        wrapper.lastName = 'User';
        wrapper.customerEmail = 'test@test.com';
    //    wrapper.mobileCountryCode = '+1';
        wrapper.mobile = '1234567890';
        
        // Create inventory list
        InventoryWrapper inv = new InventoryWrapper();
        inv.itemId = inventory.Id;
        inv.projectId = project.Id;
        inv.selectedPaymentPlanId = paymentPlan.Id;
        inv.price = 100000;
        
        // Create payment schedule items
        PaymentScheduleItemWrapper psi = new PaymentScheduleItemWrapper();
        psi.installmentName = 'DP';
        psi.percent = '10';
        psi.milestoneName = [SELECT Id FROM Payment_Milestones__c LIMIT 1].Id;
        
        inv.paymentLines = new List<PaymentScheduleItemWrapper>{psi};
        wrapper.Inventory = new List<InventoryWrapper>{inv};
        
        Test.startTest();
        Id soId = GeneratePdfAndSendEmailController.createSalesOfferRecords(JSON.serialize(wrapper));
        Test.stopTest();
        
        System.assertNotEquals(null, soId, 'Sales Offer ID should not be null');
        
        // Verify Sales Offer creation
        Sales_Offer__c so = [SELECT Id, Customer_Email__c FROM Sales_Offer__c WHERE Id = :soId];
        System.assertEquals('test@test.com', so.Customer_Email__c, 'Customer email should match');
    }
    @isTest
    static void testCreateSalesOfferRecordsWithoutLead() {
        // Get test data
        Project__c project = [SELECT Id FROM Project__c LIMIT 1];
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];
        Payment_Plan__c paymentPlan = [SELECT Id FROM Payment_Plan__c LIMIT 1];
        
        // Create test wrapper data
        SalesOfferWrapper wrapper = new SalesOfferWrapper();
        wrapper.firstName = 'Test';
        wrapper.lastName = 'User';
        wrapper.customerEmail = 'test@test.com';
        wrapper.mobileCountryCode = '+1';
        wrapper.mobile = '1234567890';
        
        // Create inventory list
        InventoryWrapper inv = new InventoryWrapper();
        inv.itemId = inventory.Id;
        inv.projectId = project.Id;
        inv.selectedPaymentPlanId = paymentPlan.Id;
        inv.price = 100000;
        
        wrapper.Inventory = new List<InventoryWrapper>{inv};
        
        Test.startTest();
        List<Id> soIds = GeneratePdfAndSendEmailController.createSalesOfferRecordsWithoutLead(JSON.serialize(wrapper));
        Test.stopTest();
        
        System.assertNotEquals(null, soIds, 'Sales Offer IDs should not be null');
        System.assertEquals(1, soIds.size(), 'Should have created one Sales Offer');
    }
    
    @isTest
    static void testGetSORecordsForSelectedInventories() {
        // Create test Sales Offer
        Project__c project = [SELECT Id FROM Project__c LIMIT 1];
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];
        
        Sales_Offer__c so = new Sales_Offer__c(
            Customer_Email__c = 'test@test.com',
            Customer_Name__c = 'Test User',
            Inventory__c = inventory.Id,
            Project__c = project.Id
        );
        insert so;
        
        // Create test Document
        ContentVersion cv = new ContentVersion(
            Title = 'TestSO',
            PathOnClient = 'TestSO.pdf',
            VersionData = Blob.valueOf('Test Content'),
            IsMajorVersion = true
        );
        insert cv;
        
        // Get Content Document Id
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        
        // Create ContentDocumentLink
        ContentDocumentLink cdl = new ContentDocumentLink(
            ContentDocumentId = conDocId,
            LinkedEntityId = so.Id,
            ShareType = 'V'
        );
        insert cdl;
        
        Test.startTest();
        List<GeneratePdfAndSendEmailController.soPreviewWrapper> result = 
            GeneratePdfAndSendEmailController.getSORecordsForSelectedInventories(new List<Id>{so.Id});
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Result should not be null');
        if(result != null && !result.isEmpty()) {
            //System.assertEquals(true, result[0].isDocUploaded, 'Document should be marked as uploaded');
            //System.assertEquals('Success', result[0].docStatus, 'Status should be Success');
        }
    }
}