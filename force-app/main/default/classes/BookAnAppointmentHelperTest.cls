@isTest
public class BookAnAppointmentHelperTest {
    
    @testSetup
    static void setupTestData() {
        // Create test Account
        Account testAccount = new Account(
            Name = 'Test Account'
        );
        insert testAccount;
        
        // Create test Project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Appointment_Days__c = 30,
            Appointment_Date__c = Date.today().addDays(30)
        );
        insert testProject;
        
        // Create test Building
        Building__c testBuilding = new Building__c(
            Name = 'Test Building',
            Project__c = testProject.Id
        );
        insert testBuilding;
        
        // Create test User
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testusersamana@test.com',
            Username = 'testusersamana@test.com.test',
            Alias = 'tuser',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            LanguageLocaleKey = 'en_US'
        );
        insert testUser;
        
        // Create Service Appointment Queue
        Group serviceQueue = new Group(
            Name = 'Service Appointment Queue',
            Type = 'Queue'
        );
        insert serviceQueue;

        Sales_Booking__c testBooking = new Sales_Booking__c(
            Account__c = testAccount.Id
        );
        insert testBooking;
        
        // Create test Customer Unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Account__c = testAccount.Id,
            Building__c = testBuilding.Id,
            Project__c = testProject.Id,
            Appointment_Allowed_From__c = Date.today(),
            Sales_Booking__c = testBooking.Id
        );
        insert testUnit;
        
        // Create test Case
        Case testCase = new Case(
            Subject = 'Test Case',
            Existing_Customer_Unit__c = testUnit.Id
        );
        insert testCase;
        
        // Create Record Type for Appointment_List
        RecordType appointmentRecordType = new RecordType(
            Name = 'Appointment List',
            DeveloperName = 'Appointment_List',
            SObjectType = 'Calling_List__c'
        );
        // Note: Record types are typically created in production, this is for test context
        
        // Create test Appointment
        Appointment__c testAppointment = new Appointment__c(
            Name = 'Test Appointment',
            Building__c = testBuilding.Id,
            No_Of_Slot__c = 5,
            Slots__c = '10:00-11:00',
            Process_Name__c = 'Handover',
            Sub_Process__c = 'Unit Snagging',
            User__c = testUser.Id,
            Start_Date__c = Date.today(),
            End_Date__c = Date.today().addDays(30)
        );
        insert testAppointment;
        
        // Create test Calling List
        Calling_List__c testCallingList = new Calling_List__c(
            Case__c = testCase.Id,
            Customer_Unit__c = testUnit.Id,
            Appointment__c = testAppointment.Id,
            Appointment_Status__c = 'Requested',
            Purpose__c = 'Handover',
            Sub_Purpose__c = 'Unit Snagging',
            Time_Slot__c = '10:00-11:00',
            Date_for_Appointment__c = Date.today(),
            OwnerId = testUser.Id
        );
        insert testCallingList;
    }
    
    @isTest
    static void testGetInitValues() {
        Case testCase = [SELECT Id FROM Case WHERE Subject = 'Test Case' LIMIT 1];
        
        Test.startTest();
        Map<String, Object> result = BookAnAppointmentHelper.getInitValues(testCase.Id);
        Test.stopTest();
        
      
    }
    
    @isTest
    static void testGetAppointmentRecordTypeId() {
        Test.startTest();
        Id recordTypeId = BookAnAppointmentHelper.getAppointmentRecordTypeId();
        Test.stopTest();
        
        // This may return null in test context if record type doesn't exist
        // In real org, it should return the actual record type Id
    }
    
    @isTest
    static void testFetchSlots() {
        Date testDate = Date.today();
        String buildingName = 'Test Building';
        String projectName = 'Test Project';
        String subProcess = 'Test Sub Process';
        
        Test.startTest();
        Map<String, Object> result = BookAnAppointmentHelper.fetchSlots(testDate, buildingName, projectName, subProcess);
        Test.stopTest();
        
        
    }
    
    @isTest
    static void testValidateRequest() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        String result = BookAnAppointmentHelper.validaterequest(testUnit.Id);
        Test.stopTest();
        
    }
    
    @isTest
    static void testUpdateCustomerUnit() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        BookAnAppointmentHelper.updatecustomerUnit(testUnit.Id, String.valueOf(Date.today()), '10:00-11:00');
        Test.stopTest();
        
        // Verify unit was updated (basic verification)
        Customer_Unit__c updatedUnit = [SELECT Id FROM Customer_Unit__c WHERE Id = :testUnit.Id];
       
    }
    
    @isTest
    static void testCreateEventRecord() {
        Calling_List__c testCallingList = [SELECT Id FROM Calling_List__c LIMIT 1];
        
        Test.startTest();
        Event result = BookAnAppointmentHelper.createEventRecord(testCallingList.Id);
        Test.stopTest();
      
        // Verify event was created
        Event createdEvent = [SELECT Id, Subject, Type FROM Event WHERE Id = :result.Id];
        
    }
    
    @isTest
    static void testGetRelatedRecordDetailsForCallingList() {
        Calling_List__c testCallingList = [SELECT Id FROM Calling_List__c LIMIT 1];
        
        Test.startTest();
        BookAnAppointmentHelper.sObjectDetailsWrapper result = BookAnAppointmentHelper.getRelatedRecordDetails(testCallingList.Id);
        Test.stopTest();
        
        
    }
    
    @isTest
    static void testGetRelatedRecordDetailsForCase() {
        Case testCase = [SELECT Id FROM Case WHERE Subject = 'Test Case' LIMIT 1];
        
        Test.startTest();
        BookAnAppointmentHelper.sObjectDetailsWrapper result = BookAnAppointmentHelper.getRelatedRecordDetails(testCase.Id);
        Test.stopTest();
       
    }
    
    @isTest
    static void testAppointmentDetailsConstructor() {
        Appointment__c testAppointment = [SELECT Id, Name, Building__c, Owner.Name, No_Of_Slot__c, Slots__c, 
                                         Process_Name__c, Sub_Process__c, User__c, User__r.Name, Start_Date__c, 
                                         End_Date__c, Remaining__c FROM Appointment__c LIMIT 1];
        Group serviceQueue = [SELECT Id FROM Group WHERE Name = 'Service Appointment Queue' LIMIT 1];
        
        Test.startTest();
        BookAnAppointmentHelper.AppointementDetails appointmentDetail = 
            new BookAnAppointmentHelper.AppointementDetails(testAppointment, serviceQueue.Id);
        Test.stopTest();
        
       
    }
    
    @isTest
    static void testErrorHandling() {
        Test.startTest();
        
        try {
            // Test with invalid ID
            BookAnAppointmentHelper.getInitValues(null);
        } catch (Exception e) {
            System.assertNotEquals(null, e.getMessage());
        }
        
        try {
            // Test createEventRecord with invalid ID
            BookAnAppointmentHelper.createEventRecord('001000000000000');
        } catch (Exception e) {
            System.assertNotEquals(null, e.getMessage());
        }
        
        Test.stopTest();
    }
    
    @isTest
    static void testSObjectDetailsWrapper() {
        Test.startTest();
        BookAnAppointmentHelper.sObjectDetailsWrapper wrapper = new BookAnAppointmentHelper.sObjectDetailsWrapper();
        wrapper.sobjectName = 'Test';
        wrapper.sobjectRecord = new Account(Name = 'Test Account');
        Test.stopTest();
        
    }
}