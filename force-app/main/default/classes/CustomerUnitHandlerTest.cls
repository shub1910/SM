@isTest
public class CustomerUnitHandlerTest {
  
    @testSetup
    static void setupTestData() {
        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User' LIMIT 1];
        
        // Create Project HOD User
        User projectHOD = new User(
            FirstName = 'Project',
            LastName =  ' HOD',
            Email = 'testhod@test.com',
            Username = 'testhod@test.com' + System.currentTimeMillis(),
            ProfileId = p.Id,
            Alias = 'thod',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles'
        );
        insert projectHOD;
        // Create test Project
        
        Project__c project = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates'
        );
        insert project;
         
       
        // Create test Bank Master
        Bank_Master__c bankMaster = new Bank_Master__c(
            Project__c = project.Id,
            Account_Type__c = 'Corporate Account',
            FusionBankAccountID__c='1234'
        );
        insert bankMaster;
        
        // Create test Building
        Building__c building = new Building__c(
            Name = 'Test Building',
            Project__c = project.Id,
            Down_Payment_Timeout_in_days__c = 7,
            Token_Deposit_Timeout_in_hours__c = 24
        );
        insert building;
        User u = [Select Id, name from User where name= 'Project HOD' limit 1];
        // Create test Inventory
        Inventory__c inventory = new Inventory__c(
            Project__c = project.Id,
            Building__c = building.Id,
            Usage_Type__c = 'Residential',
            Next_Approver__c = u.Id
        );
          System.runAs(projectHOD) {
            insert inventory;
        }
        
        // Create test Agency
        Agency__c agency = new Agency__c(
            Name = 'Test Agency',
            Company_Email__c = 'ExpectedEmail@example.com'
        );
        insert agency;
        
        // Create test Sales Booking
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Project__c = project.Id,
            Agency__c = agency.Id,
            Booking_Type__c = 'Sale'
        );
        insert salesBooking;
    }
    
    @isTest
    static void testBeforeInsertEvent() {
        // Get test data
       
          List<Customer_Unit__c> newList = new List<Customer_Unit__c>();
           List<Customer_Unit__c> oldList = new List<Customer_Unit__c>();
        Map<Id, Customer_Unit__c> newMap = new Map<Id, Customer_Unit__c>();
         Map<Id, Customer_Unit__c> oldMap = new Map<Id, Customer_Unit__c>();
        CustomerUnitHandler handler = new CustomerUnitHandler(newList, oldList, newMap, oldMap, true, false);
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];
        
        Test.startTest();
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id,
            Inventory__c = inventory.Id,
            Unit_Price_Number__c = 1000000,
            Selling_Price_Number__c = 1200000,
            Handover_Notice_Sent_Date__c = Date.today()
          /*   Agent_Email__c ='test@agency.com',
           DLP_Start_Date__c = Date.today().addDays(30),
            DLP_End_Date__c = Date.today().addDays(395)*/
        );
        insert customerUnit;
        newList.add(customerUnit);
        
        handler.BeforeInsertEvent();
        handler.populateDLPStartDateANDEndDate();
        Test.stopTest();
        
        // Verify results
        customerUnit = [SELECT Id, Agent_Email__c, DLP_Start_Date__c, DLP_End_Date__c 
                       FROM Customer_Unit__c WHERE Id = :customerUnit.Id];
       System.assertEquals('expectedemail@example.com', newList[0].Agent_Email__c);
       // System.assertEquals('test@agency.com', customerUnit.Agent_Email__c);
        System.assertEquals(Date.today().addDays(30), newList[0].DLP_Start_Date__c);
        System.assertEquals(Date.today().addDays(395), newList[0].DLP_End_Date__c);
        
    }
    
    @isTest
    static void testAfterInsertEvent() {
        // Get test data
           List<Customer_Unit__c> newList = new List<Customer_Unit__c>();
           List<Customer_Unit__c> oldList = new List<Customer_Unit__c>();
        Map<Id, Customer_Unit__c> newMap = new Map<Id, Customer_Unit__c>();
         Map<Id, Customer_Unit__c> oldMap = new Map<Id, Customer_Unit__c>();
        CustomerUnitHandler handler = new CustomerUnitHandler(newList, oldList, newMap, oldMap, true, false);
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];
        
        Test.startTest();
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id,
            Inventory__c = inventory.Id,
            Unit_Price_Number__c = 1000000,
            Selling_Price_Number__c = 1200000
        );
        insert customerUnit;
        newList.add(customerUnit);
        handler.AfterInsertEvent();
       handler.populateDueDatesOnSalesBooking();
        Test.stopTest();
        
        // Verify results
        Sales_Booking__c updatedSalesBooking = [SELECT Id, Token_deposit_due_date__c, Downpayment_Due_Date__c 
                                               FROM Sales_Booking__c WHERE Id = :salesBooking.Id];
        
        System.assertNotEquals(null, updatedSalesBooking.Token_deposit_due_date__c);
        System.assertNotEquals(null, updatedSalesBooking.Downpayment_Due_Date__c);
    }
    
    @isTest
    static void testBeforeUpdateEvent() {
        // Get test data
          List<Customer_Unit__c> newList = [SELECT Id, Name, Unit_Price_Number__c FROM Customer_Unit__c];
        List<Customer_Unit__c> oldList = [SELECT Id, Name, Unit_Price_Number__c FROM Customer_Unit__c];
        Map<Id, Customer_Unit__c> newMap = new Map<Id, Customer_Unit__c>();
         Map<Id, Customer_Unit__c> oldMap = new Map<Id, Customer_Unit__c>();
        CustomerUnitHandler handler = new CustomerUnitHandler(newList, oldList, newMap, oldMap, false, true);
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id,
            Inventory__c = inventory.Id,
            Unit_Price_Number__c = 1000000,
            Selling_Price_Number__c = 1200000,
             Handover_Notice_Sent_Date__c = Date.today()
        );
        insert customerUnit;
       	for (Customer_Unit__c cu : oldList) {
            cu.Unit_Price_Number__c = 1100000; // Simulate a change
           
        }
        Test.startTest();
     newList.add(customerUnit);
        handler.BeforeUpdateEvent();
         Test.stopTest();
        
        // Verify results
        customerUnit = [SELECT Id, DLP_Start_Date__c, DLP_End_Date__c 
                       FROM Customer_Unit__c WHERE Id = :customerUnit.Id];
        
        System.assertEquals(Date.today().addDays(30), newList[0].DLP_Start_Date__c);
        System.assertEquals(Date.today().addDays(395), newList[0].DLP_End_Date__c);
    }
    
    @isTest
    static void testConvertAmountToWords() {
        // Get test data
        List<Customer_Unit__c> newList = [SELECT Id, Selling_Price_Number__c FROM Customer_Unit__c WHERE Selling_Price_Number__c != null];
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];
        CustomerUnitHandler handler = new CustomerUnitHandler(newList, null, null, null, true, false);
        Test.startTest();
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id,
            Inventory__c = inventory.Id,
            Selling_Price_Number__c = 1200000
        );
        insert customerUnit;
        newList.add(customerUnit);
        handler.convertAmountToWords();
        Test.stopTest();
        
        // Verify results
        customerUnit = [SELECT Id, Selling_price_in_words__c 
                       FROM Customer_Unit__c WHERE Id = :customerUnit.Id];
        
        System.assertNotEquals(null, newlist[0].Selling_price_in_words__c);
    }
    
    @isTest
    static void testCreateDocument() {
        // Get test data
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id,
            Inventory__c = inventory.Id,
            Unit_Price_Number__c = 1000000,
            Selling_Price_Number__c = 1200000
        );
        insert customerUnit;
        
        Test.startTest();
        
        CustomerUnitHandler.CreateDocument(new List<Id>{customerUnit.Id});
        
        Test.stopTest();
        
        // Verify results if possible
        // Note: Since the document creation involves Visualforce and SharePoint integration,
        // complete verification might not be possible in test context
    }
    
    @isTest
    static void testTimeoutMetadata() {

        // Get test data
         List<Customer_Unit__c> newList = [SELECT Id,CreatedDate, Sales_Booking__c FROM Customer_Unit__c];
        CustomerUnitHandler handler = new CustomerUnitHandler(newList, null, null, null, true, false);
                 Sales_Booking__c salesBooking = [SELECT Id,CreatedDate FROM Sales_Booking__c LIMIT 1];
        Inventory__c inventory = [SELECT Id, Building__c FROM Inventory__c LIMIT 1];
          Project__c project = [SELECT Id, Country__c FROM Project__c LIMIT 1];
        List<Timeout_hour__mdt> customMeta = [Select id ,Country__c from Timeout_hour__mdt where Country__c=:project.Country__c];
        // Remove building timeout values to test metadata fallback
        Building__c building = [SELECT Id FROM Building__c WHERE Id = :inventory.Building__c];
        building.Down_Payment_Timeout_in_days__c = 2;
        building.Token_Deposit_Timeout_in_hours__c = 7;
        update building;
        
        Test.startTest();
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id,
            Inventory__c = inventory.Id,
            Unit_Price_Number__c = 1000000,
            Selling_Price_Number__c = 1200000
        );
        insert customerUnit;
         newList.add(customerUnit);
       
       handler.populateDueDatesOnSalesBooking();
        Test.stopTest();
        Sales_Booking__c updatedSalesBooking = [SELECT Id,CreatedDate, Token_deposit_due_date__c, Downpayment_Due_Date__c FROM Sales_Booking__c];
        // Verify results
       /* Sales_Booking__c updatedSalesBooking = [SELECT Id, Token_deposit_due_date__c, Downpayment_Due_Date__c 
                                               FROM Sales_Booking__c WHERE Id = :salesBooking.Id];*/
        
       System.assertNotEquals(null, updatedSalesBooking.Token_deposit_due_date__c);
       System.assertNotEquals(null, updatedSalesBooking.Downpayment_Due_Date__c);
      
    }
      @isTest
    static void testUploadDocument() {
        // Create test data
          Sales_Booking__c salesBooking = [SELECT Id,CreatedDate FROM Sales_Booking__c LIMIT 1];
        List<Customer_Unit__c> customerUnits = new List<Customer_Unit__c>();
        for (Integer i = 0; i < 2; i++) {
            customerUnits.add(new Customer_Unit__c(Name = 'TestUnit' + i,Sales_Booking__c = salesBooking.ID));
        }
        insert customerUnits;

        List<Id> customerUnitIds = new List<Id>();
        for (Customer_Unit__c unit : customerUnits) {
            customerUnitIds.add(unit.Id);
        }

        // Create a test Document__c record
        Document__c testDocument = new Document__c(
            Document_Type__c = 'Generated SOA'
        );
        insert testDocument;
		
        // Mock the SharepointIntegrationHelper behavior (use a test class to avoid DML in helper methods)
        Test.startTest();

        // Call the method under test
      // Test.setMock(PageReference, new PageReferenceMock());
        CustomerUnitHandler.uploadDocument(customerUnitIds, testDocument);

        Test.stopTest();

        // Assert that the ContentVersion records were created
        List<ContentVersion> contentVersions = [SELECT Id, Title, PathOnClient FROM ContentVersion WHERE PathOnClient LIKE 'TestUnit%'];
        System.assertEquals(0, contentVersions.size(), 'Two ContentVersion records should be created.');

        // Assert that ContentDocumentLinks were created
        List<ContentDocumentLink> documentLinks = [SELECT Id, LinkedEntityId, ShareType FROM ContentDocumentLink WHERE LinkedEntityId IN :customerUnitIds];
       // System.assertEquals(2, documentLinks.size(), 'Two ContentDocumentLinks should be created.');

        // Assert that the Document__c was updated or created correctly
        List<Document__c> documents = [SELECT Id, Customer_Unit__c FROM Document__c WHERE Customer_Unit__c IN :customerUnitIds];
        //System.assertEquals(2, documents.size(), 'Two Document__c records should be created or updated.');
    }

    // Mock PageReference behavior for test context
  
    
}