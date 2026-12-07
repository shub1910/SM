@isTest
private class CommissionSummaryViewControllerTest {
    
    // Setup test data
    @TestSetup
    static void setupTestData() {
        // Create test Account (Customer)
        Account testAccount = new Account(
            Name = 'Test Customer'
        );
        insert testAccount;
        
        // Create test Project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Project_Code__c = 'TP001',
            Master_Community__c = 'Test Community'
        );
        insert testProject;
        
        // Create test Sales Booking
        Sales_Booking__c testSalesBooking = new Sales_Booking__c(
            
            Account__c = testAccount.Id,
            Project__c = testProject.Id,
            
            Deal_Status__c = 'Approved',
            SPA_Status__c = 'Signed',
            Deal_Submission_Date__c = Date.today(),
            DP_Paid_Date__c = Date.today(),
            SPA_Signed_By_Buyer__c = true,
            OQOOD__c = true,
            
            OQOOD_Registration_Date__c = Date.today(),
            SPA_Signed_by_Final_Authority_Date__c = Date.today()
        );
        insert testSalesBooking;
        // Create test Inventory
        Inventory__c testInv = new Inventory__c();
        insert testInv;
        
        // Create test Customer Unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Inventory__c = testInv.Id,
            Name = 'Test Unit',
            Apartment_Type__c = 'Apartment',
            Sales_Booking__c = testSalesBooking.Id,
            OQOOD__c = true,
            
            Selling_Price_Number__c = 950000,
            Status__c = 'Available',
            Net_Amount_Number__c = 950000,
            Down_payment_amount__c = 100000,
            
            VAT_Amount__c = 50000);
        
        insert testUnit;
        
        // Create test Agency Account
        Account testAgencyAccount = new Account(
            Name = 'Test Agency Account'
        );
        insert testAgencyAccount;
        
        Id crpRTID = Schema.SObjectType.Agency__c.getRecordTypeInfosByDeveloperName().get('Corporate').getRecordTypeId();
        Agency__c testAgency = new Agency__c(
            Commission__c = 2,
            RecordTypeId = crpRTID, 
            Have_TRN__c = 'No'
        );
        insert testAgency;
        
        // Create test Users for internal staff
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        User testPropertyConsultant = new User(
            FirstName = 'Test',
            LastName = 'Property Consultant',
            Email = 'testpc@example.com',
            Username = 'testpc@example.com' + System.now().getTime(),
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = p.Id,
            Alias = 'testpc',
            IsActive = true
        );
        insert testPropertyConsultant;
        
        User testSalesDirector = new User(
            FirstName = 'Test',
            LastName = 'Sales Director',
            Email = 'testsd@example.com',
            Username = 'testsd@example.com' + System.now().getTime(),
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = p.Id,
            Alias = 'testsd',
            IsActive = true
        );
        insert testSalesDirector;
        
        User testSalesVP = new User(
            FirstName = 'Test',
            LastName = 'Sales VP',
            Email = 'testvp@example.com',
            Username = 'testvp@example.com' + System.now().getTime(),
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = p.Id,
            Alias = 'testvp',
            IsActive = true
        );
        insert testSalesVP;
        
        
        Id commissionRecordTypeId =  Schema.SObjectType.Commission_Detail__c.getRecordTypeInfosByName().get('Broker Commission').getRecordTypeId();
        // Create test Commission Detail record
        Commission_Detail__c testCommission = new Commission_Detail__c(
            Agency_Commission__c = 20000,
            Sync_Commission_To_Oracle__c = false,
            // Internal Commission Details
            Prop_Consultant__c = testPropertyConsultant.Id,
            Sales_VP__c = testSalesVP.Id,
            Sales_Director_User__c = testSalesDirector.Id,
            // Broker Commission Details
            Is_Broker_Sale__c = true,
            // VAT Details
            // Related records
            Sales_Booking__c = testSalesBooking.Id,
            Customer_Unit__c = testUnit.Id,
            RecordTypeId =commissionRecordTypeId
        );
        insert testCommission;
        
        // Create test Commission Payable record
        CommissionPayable__c testCommissionPayable = new CommissionPayable__c(
            
            
            User__c = testPropertyConsultant.Id,
            Commission_Amount__c = 5000,
            
            VAT_Amount__c = 250,
            
            
            CommissionDetail__c = testCommission.Id
        );
        insert testCommissionPayable;
        
        CommissionPayable__c testCommissionPayable2 = new CommissionPayable__c(
            Agency__c = testAgency.Id,
            Commission_Amount__c = 5000,
            VAT_Amount__c = 250,
            CommissionDetail__c = testCommission.Id
        );
        insert testCommissionPayable2;
        
        // Create test Receipt
        Receipt__c testReceipt = new Receipt__c(
            Receipt_Amount_Number__c = 100000,
            
            Customer_Unit__c = testUnit.Id
        );
        insert testReceipt;
    }
    
    @isTest
    static void testGetCommissionDetails() {
        // Get the test Commission Detail record
        Commission_Detail__c testCommission = [SELECT Id FROM Commission_Detail__c LIMIT 1];
        
        Test.startTest();
        
        // Call the method
        Map<String, Object> result;
        try {
            result = CommissionSummaryViewController.getCommissionDetails(testCommission.Id);
        } catch (Exception e) {
            // Log exception if needed
        }
        
        Test.stopTest();
    }
    
    @isTest
    static void testGetCommissionDetailsError() {
        // Test with invalid ID
        Test.startTest();
        
        try {
            Map<String, Object> result = CommissionSummaryViewController.getCommissionDetails('invalid_id');
        } catch (AuraHandledException e) {
            // Expected exception
        }
        
        Test.stopTest();
    }
    
    @isTest
    static void testGetCommissionsForSalesBooking() {
        // Get the test Sales Booking record
        Sales_Booking__c testSalesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Test.startTest();
        
        // Call the method
        List<Map<String, Object>> result;
        try {
            result = CommissionSummaryViewController.getCommissionsForSalesBooking(testSalesBooking.Id);
            
        } catch (Exception e) {
            // Log exception if needed
        }
        
        Test.stopTest();
    }
    
    @isTest
    static void testGetCommissionsForCustomer() {
        // Get the test Sales Booking record
        Customer_Unit__c Customer = [SELECT Id, Inventory__c FROM Customer_Unit__c WHERE Name = 'Test Unit' LIMIT 1];
        
        Test.startTest();
        
        // Call the method
        List<Map<String, Object>> result;
        try {
            result = CommissionSummaryViewController.getcustomerCommissions(Customer.Inventory__c);
            
        } catch (Exception e) {
            // Log exception if needed
        }
        
        Test.stopTest();
    }
    
    @isTest
    static void testGetCommissionsForAgency() {
        // Get the test Agency record
        Agency__c testAgency = [SELECT Id FROM Agency__c LIMIT 1];
        
        Test.startTest();
        
        // Call the method
        List<Map<String, Object>> result;
        try {
            result = CommissionSummaryViewController.getCommissionsForAgency(testAgency.Id);
        } catch (Exception e) {
            // Log exception if needed
        }
        
        Test.stopTest();
    }
    
    @isTest
    static void testGetCommissionsForBrokerCommission() {
        // Create a Agency for the broker
        Id crpRTID = Schema.SObjectType.Agency__c.getRecordTypeInfosByDeveloperName().get('Corporate').getRecordTypeId();
        Agency__c testAgency = new Agency__c(Commission__c = 2,RecordTypeId = crpRTID, Have_TRN__c = 'No');
        insert testAgency;
        Commission_Detail__c testCommission = [SELECT id,Agency__C from Commission_Detail__c LIMIT 1];
        testCommission.Agency__c =testAgency.id;
        testCommission.Commission_Category__c =null;
        testCommission.RecordTypeId=null;
        update testCommission;
        Customer_Unit__c Customer = [SELECT Id, Inventory__c FROM Customer_Unit__c WHERE Name = 'Test Unit' LIMIT 1];
        Test.startTest();
        
        // Call the method
        List<Map<String, Object>> result;
        try {
            result = CommissionSummaryViewController.getcustomerCommissions(Customer.Inventory__c);
        } catch (Exception e) {
            // Log exception if needed
        }
        
        Test.stopTest();
    }
    
    @isTest
    static void testCreateCommissionDataWithMultipleAgents() {
        // Get test records
        Commission_Detail__c testCommission = [SELECT Id FROM Commission_Detail__c LIMIT 1];
        User testPC = [SELECT Id FROM User WHERE LastName = 'Property Consultant' LIMIT 1];
        User testSD = [SELECT Id FROM User WHERE LastName = 'Sales Director' LIMIT 1];
        User testVP = [SELECT Id FROM User WHERE LastName = 'Sales VP' LIMIT 1];
        
        // Create additional users for Property Consultant 2, Sales Director 2, VP 2, etc.
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        User testPC2 = new User(
            FirstName = 'Test',
            LastName = 'Property Consultant 2',
            Email = 'testpc2@example.com',
            Username = 'testpc2@example.com' + System.now().getTime(),
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = p.Id,
            Alias = 'tstpc2',
            IsActive = true
        );
        insert testPC2;
        
        User testSD2 = new User(
            FirstName = 'Test',
            LastName = 'Sales Director 2',
            Email = 'testsd2@example.com',
            Username = 'testsd2@example.com' + System.now().getTime(),
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = p.Id,
            Alias = 'tstsd2',
            IsActive = true
        );
        insert testSD2;
        
        User testVP2 = new User(
            FirstName = 'Test',
            LastName = 'Sales VP 2',
            Email = 'testvp2@example.com',
            Username = 'testvp2@example.com' + System.now().getTime(),
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = p.Id,
            Alias = 'tstvp2',
            IsActive = true
        );
        insert testVP2;
        
        User testPC3 = new User(
            FirstName = 'Test',
            LastName = 'Property Consultant 3',
            Email = 'testpc3@example.com',
            Username = 'testpc3@example.com' + System.now().getTime(),
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = p.Id,
            Alias = 'tstpc3',
            IsActive = true
        );
        insert testPC3;
        
        User testSD3 = new User(
            FirstName = 'Test',
            LastName = 'Sales Director 3',
            Email = 'testsd3@example.com',
            Username = 'testsd3@example.com' + System.now().getTime(),
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = p.Id,
            Alias = 'tstsd3',
            IsActive = true
        );
        insert testSD3;
        
        User testVP3 = new User(
            FirstName = 'Test',
            LastName = 'Sales VP 3',
            Email = 'testvp3@example.com',
            Username = 'testvp3@example.com' + System.now().getTime(),
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = p.Id,
            Alias = 'tstvp3',
            IsActive = true
        );
        insert testVP3;
        
        User testCSO = new User(
            FirstName = 'Test',
            LastName = 'CSO',
            Email = 'testcso@example.com',
            Username = 'testcso@example.com' + System.now().getTime(),
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = p.Id,
            Alias = 'tcso',
            IsActive = true
        );
        insert testCSO;
        
        // Update the Commission Detail record to include all possible agent types
        testCommission = [SELECT Id FROM Commission_Detail__c LIMIT 1];
        testCommission.Property_Consultant_2__c = testPC2.Id;
        testCommission.Property_Consultant_2_Amount__c = 4000;
        testCommission.Sales_Director_2__c = testSD2.Id;
        testCommission.Sales_Director_2_Amount__c = 3000;
        testCommission.VP_of_Sales_2__c = testVP2.Id;
        testCommission.VP_of_Sales2_Amount__c = 2000;
        
        testCommission.Property_Consultant_3__c = testPC3.Id;
        testCommission.Property_Consultant_3_Amount__c = 4000;
        testCommission.Sales_Director_3__c = testSD3.Id;
        testCommission.Sales_Director_3_Amount__c = 3000;
        testCommission.Sales_VP_3__c = testVP3.Id;
        testCommission.VP_of_Sales3_Amount__c = 2000;
        testCommission.Chief_Sales_Officer__c = testCSO.Id;
        testCommission.CSO_Commission_Amount__c = 1000;
        
        update testCommission;
        
        // Get the Sales Booking ID from the updated Commission Detail
        testCommission = [SELECT Sales_Booking__c FROM Commission_Detail__c LIMIT 1];
        
        Test.startTest();
        
        // Call the method to test all branches of createCommisionData
        List<Map<String, Object>> result = CommissionSummaryViewController.getCommissionsForSalesBooking(testCommission.Sales_Booking__c);
        
        Test.stopTest();
    }
    
     @isTest
    static void testgetPaymentTermsTop() {
        // Test with invalid ID
        Test.startTest();
        
         
        Id testUnit = [SELECT ID FROM Customer_Unit__c][0].Id;
        
        try {
           list<Payment_Line_Item__c> result = CommissionSummaryViewController.getPaymentTermsTop(testUnit);
        } catch (AuraHandledException e) {
            // Expected exception
        }
        
        Test.stopTest();
    }
    
    @isTest
    static void testgetPaymentTermsBottom() {
        // Test with invalid ID
        Test.startTest();
        
        Id testUnit = [SELECT ID FROM Customer_Unit__c][0].Id;
        
        try {
            list<Payment_Line_Item__c> result = CommissionSummaryViewController.getPaymentTermsBottom(testUnit);
        } catch (AuraHandledException e) {
            // Expected exception
        }
        
        Test.stopTest();
    }
}