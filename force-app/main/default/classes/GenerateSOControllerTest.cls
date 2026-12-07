@isTest
public class GenerateSOControllerTest {
    
    @isTest
    static void testGenerateSOController_withValidSalesOfferId() {
        // Step 1: Create Project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Google_Location_Map__c = 'https://maps.google.com'
        );
        insert testProject;

        // Step 2: Create Inventory
        Inventory__c testInventory = new Inventory__c(
            Project__c = testProject.Id,
            Unit_Name__c = 'Unit 101',
            Gross_Area__c = 1000,
           // Unit_Type__c = 'Type A',
            Unit_Price_Number__c = 500000,
            Unit_Plan_Sample__c = 'Sample Plan',
            Unit_Plan_URL__c = 'http://example.com/plan'
           // Unit_Plan_Image__c = 'http://example.com/img.png'
        );
        insert testInventory;

        // Step 3: Create Sales Offer
        Sales_Offer__c so = new Sales_Offer__c(
            Project__c = testProject.Id,
            Selling_Price__c = 475000,
           // Discount_Per__c = 5,
            Registration_fee__c = 2000
           // Remaining_Installmet_Per__c = 10,
           // Remaining_no_of_Payments__c = 2,
            //Remaining_Payment_Amount__c = 200000
        );
        insert so;

        // Step 4: Create Payment Plan
        Selected_Payment_Plan__c plan = new Selected_Payment_Plan__c(
            Sales_Offer__c = so.Id
        );
        insert plan;

        // Step 5: Create Payment Line Items
        Payment_Line_Item__c dpItem = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = plan.Id,
            Installment__c = 'DP',
            Payment_Date__c = Date.today(),
            Percent__c = 10,
            Due_Amount_Number__c = 47500
         //   Payment_Milestone__c = 'Booking',
           // Payment_Milestone_Name__c = 'Booking Fee'
        );
        insert dpItem;

        Payment_Line_Item__c otherItem = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = plan.Id,
            Installment__c = 'Installment 1',
            Payment_Date__c = Date.today().addDays(30),
            Percent__c = 20,
            Due_Amount_Number__c = 95000
            //Payment_Milestone__c = 'Installment 1',
            //Payment_Milestone_Name__c = 'First Installment'
        );
        insert otherItem;

        // Set correct page parameter expected by the controller
        ApexPages.currentPage().getParameters().put('setSalesOffersId', so.Id);
        ApexPages.currentPage().getParameters().put('curr', 'USD');
        
        // Execute controller
        Test.startTest();
        ApexPages.StandardController stdController = new ApexPages.StandardController(so);
        GenerateSOController controller = new GenerateSOController(stdController);

        Test.stopTest();
    }

    @isTest
    static void testGenerateSOController_withInvalidSalesOfferId() {
        Test.startTest();
        ApexPages.currentPage().getParameters().put('setSalesOffersId', ''); // blank

        Sales_Offer__c dummySO = new Sales_Offer__c();
        ApexPages.StandardController stdController = new ApexPages.StandardController(dummySO);
        GenerateSOController controller = new GenerateSOController(stdController);

        System.assertEquals(null, controller.so, 'Sales Offer should be null for invalid ID');
        Test.stopTest();
    }
}