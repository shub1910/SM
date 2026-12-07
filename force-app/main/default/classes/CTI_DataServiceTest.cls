@isTest
private class CTI_DataServiceTest {
    
    @TestSetup
    static void setupTestData() {
        // Create Account
        Account testAccount = new Account(
            Name = 'Test Account',
            Email_Address__c = 'test@email.com',
            Mobile_Number__c = '1234567890',
            Mobile_Country_Code__c = 'United Arab Emirates: 971'
        );
        insert testAccount;
        
        // Create Project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Country__c = 'Saudi Arabia'
        );
        insert testProject;
        
        // Create Sales Booking
        Sales_Booking__c sb = new Sales_Booking__c(Project__c = testProject.Id);
        insert sb;
        
        // Create Customer Unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Sales_Booking__c = sb.Id,
            Project__c = testProject.Id,
            Account__c = testAccount.Id,
            Handover__c = 'No',
            Snags_Completed__c = true,
            Reminder1_Notice_Date__c = System.today()
        );
        insert testUnit;
        
        // Create Buyer
        Buyer__c buyer = new Buyer__c(
            Platform_Source__c = 'Bangalore Event', 
            Medium__c = 'Walk-in', 
            Sales_Booking__c = sb.Id,
            Status__c = 'Active', 
            Email__c = 'buyer1@yopmail.com'
        );
        insert buyer;
        
        // Create Calling List
        Calling_List__c callingList = new Calling_List__c(
            Account__c = testAccount.Id,
            Customer_Unit__c = testUnit.Id,
            Customer_Mobile__c = '1234567890'
        );
        insert callingList;
        
        // Create Receipts
        List<Receipt__c> receipts = new List<Receipt__c>();
        for (Integer i = 1; i <= 5; i++) {
            receipts.add(new Receipt__c(
                Customer_Unit__c = testUnit.Id,
                Sales_Booking__c = sb.Id,
                Is_Receipt_Reversed__c = false,
                Receipt_Date__c = Date.today(),
                Receipt_Amount_Number__c = 100.00 * i,
                Mode_of_Payment__c = 'Credit Card',
                Oracle_Receipt_Status__c = 'CLEARED',
                Approval_Status__c = 'Approved'
            ));
        }
        insert receipts;
    }
    
    @isTest
    static void testFetchSOAData() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        CTI_DataService.CTI_ResponseWrapper response = CTI_DataService.fetchSOAData(testUnit.Id, null);
        Test.stopTest();
        
        System.assert(response != null, 'Response should not be null');
    }
    
    @isTest
    static void testFetchReceiptsDataSuccess() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        CTI_DataService.CTI_ResponseWrapper response = CTI_DataService.fetchReceiptsData(testUnit.Id, null);
        Test.stopTest();
        
        System.assertEquals(200, response.status_code);
        System.assertEquals('Receipt processed and emailed successfully', response.status_message);
    }
    
    @isTest
    static void testFetchReceiptsDataNoReceipts() {
        Account testAccount = new Account(Name = 'Test Account 2', Email_Address__c = 'test2@email.com');
        insert testAccount;
        
        Project__c testProject = [SELECT Id FROM Project__c LIMIT 1];
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Customer_Unit__c newUnit = new Customer_Unit__c(
            Name = 'New Test Unit',
            Sales_Booking__c = sb.Id,
            Project__c = testProject.Id,
            Account__c = testAccount.Id,
            Handover__c = 'No'
        );
        insert newUnit;
        
        Test.startTest();
        CTI_DataService.CTI_ResponseWrapper response = CTI_DataService.fetchReceiptsData(newUnit.Id, null);
        Test.stopTest();
        
        System.assertEquals(404, response.status_code);
        System.assertEquals('No receipts found', response.status_message);
    }
    
    @isTest
    static void testGetMostRecentReceipt() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        Receipt__c receipt = CTI_DataService.getMostRecentReceipt(testUnit.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, receipt);
    }
    
    @isTest
    static void testGetMostRecentReceiptNoResults() {
        Account testAccount = new Account(Name = 'Test Account 3');
        insert testAccount;
        
        Project__c testProject = [SELECT Id FROM Project__c LIMIT 1];
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Customer_Unit__c newUnit = new Customer_Unit__c(
            Name = 'Test Unit No Receipts',
            Sales_Booking__c = sb.Id,
            Project__c = testProject.Id,
            Account__c = testAccount.Id,
            Handover__c = 'No'
        );
        insert newUnit;
        
        Test.startTest();
        Receipt__c receipt = CTI_DataService.getMostRecentReceipt(newUnit.Id);
        Test.stopTest();
        
        System.assertEquals(null, receipt);
    }
    
    @isTest
    static void testSendCampaignEmail() {
        Calling_List__c callingList = [SELECT Id, Account__r.Email_Address__c FROM Calling_List__c LIMIT 1];
        
        List<EmailTemplate> templates = [SELECT Id, DeveloperName FROM EmailTemplate WHERE DeveloperName = 'Robo_Campaign_Template' LIMIT 1];
        
        Test.startTest();
        CTI_DataService.CTI_ResponseWrapper response = CTI_DataService.sendCampaignEmail(callingList.Id);
        Test.stopTest();
        
        System.assert(response != null);
    }
    
    @isTest
    static void testSendWhatsAppMessage() {
        Calling_List__c callingList = [SELECT Id FROM Calling_List__c LIMIT 1];
        
        List<WhatsApp_Template_Configuration__mdt> templates = [SELECT Id, DeveloperName 
                                                                FROM WhatsApp_Template_Configuration__mdt 
                                                                WHERE Is_Active__c = true 
                                                                LIMIT 1];
        
        String templateName = templates.isEmpty() ? 'Test_Template' : templates[0].DeveloperName;
        
        Test.startTest();
        CTI_DataService.CTI_ResponseWrapper response = CTI_DataService.sendWhatsAppMessage(callingList.Id, templateName);
        Test.stopTest();
        
        System.assert(response != null);
    }
    
    @isTest
    static void testResponseWrapper() {
        Test.startTest();
        CTI_DataService.CTI_ResponseWrapper wrapper = new CTI_DataService.CTI_ResponseWrapper(200, 'Success');
        Test.stopTest();
        
        System.assertEquals(200, wrapper.status_code);
        System.assertEquals('Success', wrapper.status_message);
    }
}