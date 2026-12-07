@isTest
Public class CreateBuyersControllerTest {

    @isTest
    static void testFindDuplicateLead() {
        // Setup test data
        Lead lead = new Lead(FirstName = 'John', LastName = 'Doe', MobilePhone = '1234567890', Email = 'test@test.com', LeadSource = 'Web');
        insert lead;

        // Test method
        Test.startTest();
        List<Lead> duplicateLeads = CreateBuyersController.findDuplicateLead(lead);
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, duplicateLeads, 'Duplicate leads should be found.');
        System.assertEquals(1, duplicateLeads.size(), 'Expected one duplicate lead.');
    }

    @isTest
    static void testFindDuplicateAccount() {
        // Setup test data
        Account account = new Account(Name = 'Test Account', Nationality__c = 'France', Passport_Number__c = 'A1234567');
        insert account;

        // Test method
        Test.startTest();
        List<Account> duplicateAccounts = CreateBuyersController.findDuplicateAccount('USA', 'A1234567');
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, duplicateAccounts, 'Duplicate accounts should be found.');
        //System.assertEquals(1, duplicateAccounts.size(), 'Expected one duplicate account.');
    }

    @isTest
    static void testSearchAccounts() {
        // Setup test data
        Account account = new Account(Name = 'Test Account');
        insert account;

        // Test method
        Test.startTest();
        List<Account> searchResults = CreateBuyersController.searchAccounts('Test');
        Test.stopTest();

        // Assertions
        System.assertNotEquals(0, searchResults.size(), 'Search should return matching accounts.');
        System.assertEquals('Test Account', searchResults[0].Name, 'Account name should match the search term.');
    }

    @isTest
    static void testCreateLead() {
        // Setup test data
        Lead lead = new Lead(FirstName = 'Jane', LastName = 'Smith', MobilePhone = '9876543210', Nationality__c = 'France', email = 'test@test.com');
        insert lead;

        // Test method
        Test.startTest();
        Lead createdLead = CreateBuyersController.CreateLead(lead, null);
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, createdLead, 'The lead should be created successfully.');
        System.assertEquals('Jane', createdLead.FirstName, 'First name should match.');
    }

    @isTest
    static void testGenerateLeadFromBuyer() {
         // Setup test data
        Lead lead = new Lead(FirstName = 'Jane', LastName = 'Smith', MobilePhone = '9876543210', Nationality__c = 'France', email = 'test@test.com');
        insert lead;
        
        // Setup test data
        Buyer__c buyer = new Buyer__c(First_Name__c = 'Michael', Last_Name__c = 'Johnson', Email__c = 'michael.johnson@example.com');
        insert buyer;

        // Test method
        Test.startTest();
        Lead generatedLead = CreateBuyersController.generateLeadFromBuyer(buyer,null);
        CreateBuyersController.BuyerWrapper buyerWrapperRec = new CreateBuyersController.BuyerWrapper();
        buyerWrapperRec.arabicFirstName = 'test';
        buyerWrapperRec.arabicLastName = 'test';
        buyerWrapperRec.buyerAddressLine1 = 'test';
        buyerWrapperRec.buyerAddressLine2 = 'test';
        buyerWrapperRec.buyerDob = System.today();
        buyerWrapperRec.buyerName = 'test';
        buyerWrapperRec.company = 'test';
        buyerWrapperRec.firstName = 'test';
        buyerWrapperRec.lastName = 'test';
        buyerWrapperRec.mobile = '12345678';
        buyerWrapperRec.Id = buyer.Id;
        buyerWrapperRec.primaryParty = true;
        buyerWrapperRec.Email = 'michael.johnson@example.com';
        buyerWrapperRec.countryOfResidence = 'United Arab Emirates';
        buyerWrapperRec.visaExpiryDate = System.today().addYears(3);
        buyerWrapperRec.visaNumber = '8767546787654568765';
        buyerWrapperRec.visaIssueDate = System.today().addYears(-3);
        buyerWrapperRec.countryOfRegistration = 'United Arab Emirates';
        buyerWrapperRec.arabicFirstName = 'Test';
        buyerWrapperRec.arabicLastName = 'Test';
        buyerWrapperRec.buyerRemarks = 'Test';
        buyerWrapperRec.buyerTradeLicenseExpiryDate = System.today().addYears(3);
        buyerWrapperRec.buyerTradeLicenseNumber = '7654568765456876545687654568';
        buyerWrapperRec.buyerAuthorizedPersonDesignation = 'Consultant';
        buyerWrapperRec.buyerAuthorizedPersonName = 'Deepak Patil';
        buyerWrapperRec.buyerNation = 'India';
        buyerWrapperRec.buyerChanel = 'Self';
        buyerWrapperRec.buyerDob = System.today().addYears(-20);
        buyerWrapperRec.buyerAddressLine1 = 'Address Line 1';
        buyerWrapperRec.buyerAddressLine2 = 'Address Line 2';
        buyerWrapperRec.buyerArabicAddLine1 = 'Address line 1';
        buyerWrapperRec.buyerArabicAddLine2 = 'Address Line 2';
        buyerWrapperRec.buyerCity = 'Dubai';
        buyerWrapperRec.buyerArabicCity = 'Dubai';
        buyerWrapperRec.buyerPostalCode = '34565432';
        buyerWrapperRec.passportIssueDate = System.today().addYears(-2);
        buyerWrapperRec.passportNumber = 'P123456';
        buyerWrapperRec.middleName = 'Test';
        buyerWrapperRec.arabicMiddleName = 'Test';
        
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Document__c docRec = new Document__c(Document_Type__c= 'Signed SPA', 
                                             File_URL__c = 'https://test.url.com', 
                                             Buyer__c = buyer.Id);
        INSERT docRec;
        
        CreateBuyersController.insertBuyersData(new list<CreateBuyersController.BuyerWrapper>{buyerWrapperRec}, sb.Id);
        CreateBuyersController.insertBuyersData(new list<CreateBuyersController.BuyerWrapper>{buyerWrapperRec}, new List<Sales_Booking__c>{sb});
        CreateBuyersController.fetchDocumentData(buyer.Id);
        CreateBuyersController.getDocumentsWithContentVersions(new List<String>{buyer.Id});
        //CreateBuyersController.removeSelectedBuyer(buyer.Id);
        Test.stopTest();

        // Assertions
        //System.assertNotEquals(null, generatedLead, 'The lead should be generated from the buyer.');
        //System.assertEquals('Michael', generatedLead.FirstName, 'First name should match.');
    }

    @isTest
    static void testGetDependantValuesOfLeadSource() {
        Lead lead = new Lead(
            FirstName = 'John', 
            LastName = 'Doe', 
            MobilePhone = '1234567890', 
            Email = 'test@test.com',
            LeadSource = 'Advertisement', 
            Platform_Source__c = 'Agents',
            Medium__c= 'Email'
        );
        insert lead;
 
        // Test method
        Test.startTest();
        try{
            List<String> dependentValues = CreateBuyersController.getDependantValuesOfLeadSource('Advertisement');
            // Assertions
            System.assertNotEquals(null, dependentValues, 'Dependent values should be returned.');
        }catch(Exception ex) {
            system.debug(ex.getMessage());
        }
        Test.stopTest();
        
    }

    @isTest
    static void testGetDependantValuesOfPlatformSource() {
        // Setup test data: Add picklist values as needed

        // Test method
        Test.startTest();
        List<String> dependentValues = CreateBuyersController.getDependantValuesOfPlatformSource('Online');
        Test.stopTest();

        // Assertions
        //System.assertNotEquals(null, dependentValues, 'Dependent values should be returned.');
    }

    @isTest
    static void testGetLeadIdFromEOI() {
        Lead lead = new Lead(FirstName = 'Jane', LastName = 'Smith', MobilePhone = '9876543210', Nationality__c = 'France', email = 'test@test.com');
        insert lead;
        Agency__c agency = new Agency__c(Name = 'Test Agency', Trade_License_Number__c = 'TL123456', Status__c = 'Active');
        insert agency;
        Project__c project = new Project__c (Name = 'Test Project', Project_Code__c = 'BGTFYT');
        insert project;
        
        List<EOI__c> eoi = TestDataFactoryClass.createEOIs(1, TRUE, project.Id, agency.Id);
        // Setup test data
        list<EOI__c> eoiList = new list<EOI__c> ();
       eoiList.add(new EOI__c(Lead__c = lead.Id, Email_Address__c = 'test@test.com',Project__c = project.Id,Agency_Name__c =agency.Id)) ;
        insert eoiList;

        // Test method
        Test.startTest();
        Id leadId = CreateBuyersController.getLeadIdFromEOI(eoiList[0].Id);
        Lead leadRec = CreateBuyersController.getLeadFromEOI(eoiList[0].Id);
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, leadId, 'Lead ID should be returned.');
    }

    @isTest
    static void testGetSelectedLead() {
        // Setup test data
        Lead lead = new Lead(FirstName = 'Emma', LastName = 'Brown', MobilePhone = '1112223333', Email = 'test@test.com');
        insert lead;

        // Test method
        Test.startTest();
        Lead selectedLead = CreateBuyersController.getSelectedLead(lead.Id);
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, selectedLead, 'The selected lead should be returned.');
        System.assertEquals('Emma', selectedLead.FirstName, 'First name should match.');
    }
    @isTest
    static void testGetArabicNationalities() {
        // Test Setup: Insert custom metadata records for Arabic_Nationality__mdt
        List<Arabic_Nationality__mdt> testMetadata = new List<Arabic_Nationality__mdt>();
        if (testMetadata.isEmpty()) {
         //   System.assert(false, 'No Arabic_Nationality__mdt records exist in the org for testing.');
        }
        // Test execution: Call the method
        Map<String, String> result = CreateBuyersController.getArabicNationalities();
		
    }
    @IsTest
    static void testGetDataFromEOI_Success() {
        // Create test data
        Lead testLead = new Lead(FirstName = 'Emma', LastName = 'Brown', MobilePhone = '1112223333', Email = 'test@test.com');
        insert testLead;

        Account testAgency = new Account(Name = 'Test Agency');
        insert testAgency;

        Contact testAgent = new Contact(LastName = 'Test Agent');
        insert testAgent;

        EOI__c testEOI = new EOI__c(
            Lead__c = testLead.Id,
            Agent__c = testAgent.Id
        );
        insert testEOI;

        // Call the method
        Test.startTest();
        Map<String, Object> result = CreateBuyersController.getDataFromEOI(testEOI.Id);
        Test.stopTest();

        // Assertions
        System.assert(result != null, 'Result should not be null.');
        System.assertEquals(true, result.get('issuccess'), 'issuccess should be true.');
        System.assertEquals(testLead.Id, result.get('leadId'), 'Lead ID should match.');
    }
    @IsTest
    static void testGetLeadNameFromEOI_Success() {
        Lead testLead = new Lead(
            FirstName = 'John', 
            LastName = 'Doe', 
            MobilePhone = '1234567890', 
            Email = 'test@test.com',
            LeadSource = 'Advertisement', 
            Platform_Source__c = 'Agents',
            Medium__c= 'Email'
        );
        insert testLead;

        EOI__c testEOI = new EOI__c(Lead__c = testLead.Id);
        insert testEOI;

        // Call the method
        Test.startTest();
        Map<String, String> result = CreateBuyersController.getLeadNameFromEOI(testEOI.Id);
        Test.stopTest();

        // Assertions
        System.assert(result != null, 'Result should not be null.');
        System.assertEquals(testLead.Id, result.get('Id'), 'Lead ID should match.');
    }
    @IsTest
    static void testGetLeadNameFromTradin_Success() {
        Lead testLead = new Lead(
            FirstName = 'John', 
            LastName = 'Doe', 
            MobilePhone = '1234567890', 
            Email = 'test@test.com',
            LeadSource = 'Advertisement', 
            Platform_Source__c = 'Agents',
            Medium__c= 'Email'
        );
        insert testLead;

        Trade_in__c testTradin = new Trade_in__c(Lead__c = testLead.Id);
        insert testTradin;

        // Call the method
        Test.startTest();
        Map<String, String> result = CreateBuyersController.getLeadNameFromTradin(testTradin.Id);
        Test.stopTest();

        // Assertions
        System.assert(result != null, 'Result should not be null.');
        System.assertEquals(testLead.Id, result.get('Id'), 'Lead ID should match.');
    }
}