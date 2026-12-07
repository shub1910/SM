@IsTest
public class LeadCreationControllerTest {

    @TestSetup
    public static void setupData() {
        User testUser = [SELECT Id FROM User WHERE IsActive = true LIMIT 1];

        Schema.RecordTypeInfo personLeadRT = Schema.SObjectType.Lead.getRecordTypeInfosByName().get('Person Lead');
        Schema.RecordTypeInfo businessLeadRT = Schema.SObjectType.Lead.getRecordTypeInfosByName().get('Business Lead');
        Schema.RecordTypeInfo brokerCorporateRT = Schema.SObjectType.Lead.getRecordTypeInfosByName().get('Broker Corporate');
        Schema.RecordTypeInfo brokerIndividualRT = Schema.SObjectType.Lead.getRecordTypeInfosByName().get('Broker Individual');
        
        insert new Lead(
            LastName = 'Test Lead',
            Email = 'test@example.com',
            MobilePhone = '1234567890',
            Mobile_Country_Code__c = 'Afghanistan: 93',
            Company = 'Test Company'
        );
        
        Lead lead1 = new Lead(
            LastName = 'Test Lead', 
            Email = 'test@example1.com',  
            MobilePhone = '1234567899',  
            Company = 'Test Company1'
        );
        insert lead1;
        
        Account testAccount = new Account();
        testAccount.Name = 'Single Unit Account';
        insert testAccount;
        
        Sales_Booking__c sb = New Sales_Booking__c();
        sb.Lead__c = lead1.id; 
        insert sb;
        
        Customer_Unit__c cu = New Customer_Unit__c();
        cu.Account__c = testAccount.Id;
        cu.Sales_Booking__c = sb.Id;
        insert cu;
        
        Calling_List__c cl = New Calling_List__c();
        cl.Account__c = testAccount.Id;
        cl.Customer_Unit__c = cu.Id;
        cl.Routed__c = false;
        insert cl;
        
        insert new Group(Name = 'Lead Queue', Type = 'Queue');
    }

    @IsTest
    static void testGetLoggedInUserProfile(){
        try {
            Test.startTest();
            LeadCreationController.getLoggedInUserProfile();
            Test.stopTest();
        } catch (Exception e) {
            System.debug(e.getMessage());
        }
    }

    @IsTest
    static void testGetPersonLeadRecordTypeId(){
        try {
            Test.startTest();
            LeadCreationController.getPersonLeadRecordTypeId();
            Test.stopTest();
        } catch (Exception e) {
            System.debug(e.getMessage());
        }
    }

    @IsTest
    static void testGetLeadById(){
        try{
            Lead l = new Lead(LastName='Test', Company='ABC');
            insert l;

            Test.startTest();
            LeadCreationController.getLeadById(l.Id);
            Test.stopTest();
        }catch(Exception e){
            System.debug(e.getMessage());
        }
    }

    @IsTest
    static void testGetConstant(){
        try{
            Test.startTest();
            LeadCreationController.getConstant('LeadUpdation');
            Test.stopTest();
        }catch(Exception e){
            System.debug(e.getMessage());
        }
    }

    @IsTest
    static void testGetConstantAndValidate(){
        try{
            Lead l = new Lead(LastName='Test', Company='ABC');
            insert l;

            Test.startTest();
            LeadCreationController.getConstantAndValidate('LeadUpdation', l.Id);
            Test.stopTest();
        }catch(Exception e){
            System.debug(e.getMessage());
        }
    }

    @IsTest
    static void testGetSOQL(){
        try{
            Test.startTest();
            LeadCreationController.getSOQL('Lead', 'Id != null');
            Test.stopTest();
        }catch(Exception e){
            System.debug(e.getMessage());
        }
    }

    @IsTest
    static void testGetBusinessLeadRecordTypeId(){
        Test.startTest();
        LeadCreationController.getBusinessLeadRecordTypeId();
        Test.stopTest();
    }

    @IsTest
    static void testGetBrokerCorporateRecordTypeId(){
        Test.startTest();
        LeadCreationController.getBrokerCorporateRecordTypeId();
        Test.stopTest();
    }

    @IsTest
    static void testGetBrokerIndividualRecordTypeId(){
        Test.startTest();
        LeadCreationController.getBrokerIndividualRecordTypeId();
        Test.stopTest();
    }

    @IsTest
    static void testFindDuplicateLeads(){
        try {
            Test.startTest();
            LeadCreationController.findDuplicateLeads('test@example.com', '1', '1234567890');
            Test.stopTest();
        } catch (Exception e) {
            System.debug(e.getMessage());
        }
    }

    @IsTest
    static void testNotToTriggerAutoAssignmentRule(){
        Test.startTest();
        LeadCreationController.notToTriggerAutoAssignmentRule();
        Test.stopTest();
    }

    @IsTest
    static void testGetLoggedInUsersRoleName(){
        Test.startTest();
        LeadCreationController.getLoggedInUsersRoleName();
        Test.stopTest();
    }

    @IsTest
    static void testCheckDuplicateLeadByPhone(){
        Test.startTest();
        LeadCreationController.checkDuplicateLeadByPhone('1234567890');
        Test.stopTest();
    }

    @IsTest
    static void testInsertLeadRecordsForGuestUser(){
        try {
            Lead testLead = new Lead(LastName = 'Guest Lead', Company = 'Test Company');
            Test.startTest();
            LeadCreationController.insertLeadRecordsForGuestUser(testLead, 'Sales Person');
            Test.stopTest();
        } catch (Exception e) {
            System.debug(e.getMessage());
        }
    }

    @IsTest
    static void testInsertLeadRecords(){
        try {
            Lead testLead = new Lead(LastName = 'Lead Test', Company = 'Test Company');
            Test.startTest();
            LeadCreationController.insertLeadRecords(testLead);
            Test.stopTest();
        } catch (Exception e) {
            System.debug(e.getMessage());
        }
    }

    // ===== EXTRA COVERAGE METHODS =====

    @IsTest
    static void testAdditional_UserRoles(){
        try {
            Profile p = [SELECT Id FROM Profile LIMIT 1];

            UserRole r1 = new UserRole(Name = 'Receptionist Role');
            insert r1;

            UserRole r2 = new UserRole(Name = 'Property Consultant Role');
            insert r2;

            User u1 = new User(
                Alias = 'rec',
                Email='rec@test.com',
                EmailEncodingKey='UTF-8',
                LastName='Rec',
                LanguageLocaleKey='en_US',
                LocaleSidKey='en_US',
                ProfileId = p.Id,
                TimeZoneSidKey='Asia/Dubai',
                Username='rec'+System.currentTimeMillis()+'@test.com',
                UserRoleId = r1.Id
            );

            User u2 = new User(
                Alias = 'con',
                Email='con@test.com',
                EmailEncodingKey='UTF-8',
                LastName='Con',
                LanguageLocaleKey='en_US',
                LocaleSidKey='en_US',
                ProfileId = p.Id,
                TimeZoneSidKey='Asia/Dubai',
                Username='con'+System.currentTimeMillis()+'@test.com',
                UserRoleId = r2.Id
            );

            insert new List<User>{u1,u2};

            System.runAs(u1){
                LeadCreationController.getLoggedInUsersRoleName();
            }

            System.runAs(u2){
                LeadCreationController.getLoggedInUsersRoleName();
                LeadCreationController.notToTriggerAutoAssignmentRule();
            }

        } catch(Exception e){
            System.debug(e.getMessage());
        }
    }

    @IsTest
    static void testAdditional_NegativeCases(){
        try {
            Test.startTest();

            LeadCreationController.findDuplicateLeads('no@test.com','91','0000000000');
            LeadCreationController.checkDuplicateLeadByPhone('0000000000');
            LeadCreationController.getLeadById(null);
            LeadCreationController.getConstant(null);
            LeadCreationController.getConstantAndValidate('LeadUpdation', null);

            Test.stopTest();

        } catch(Exception e){
            System.debug(e.getMessage());
        }
    }

    @IsTest
    static void testAdditional_InsertCoverage(){
        try {
            Test.startTest();

            LeadCreationController.insertLeadRecords(
                new Lead(LastName='Extra1', Company='C1')
            );

            LeadCreationController.insertLeadRecordsForGuestUser(
                new Lead(LastName='Extra2', Company='C2'),
                'SP'
            );

            Test.stopTest();

        } catch(Exception e){
            System.debug(e.getMessage());
        }
    }
    @IsTest
    static void testUpdateCallingListWithLead() {
            Calling_List__c cl = [SELECT Id, Lead__c FROM Calling_List__c LIMIT 1];
            
            Lead ld = [SELECT Id FROM Lead WHERE Email = 'test@example.com' LIMIT 1];
            
            Test.startTest();
            LeadCreationController.updateCallingListWithLead(cl.Id, ld.Id);
            Test.stopTest();
            
            Calling_List__c updatedCL = [SELECT Id, Lead__c FROM Calling_List__c WHERE Id = :cl.Id];
            
            System.assertEquals(ld.Id, updatedCL.Lead__c,'Calling List should be updated with Lead Id' );
    }
}