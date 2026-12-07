@IsTest
public class LeadTriggerHandlerTest {
    
    @testSetup
    static void setupTestData() {
        // -------------------- Setup Profile and User --------------------
        Profile profile = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        User testUser = new User(
            Alias = 'testusr',
            Email = 'defadsdsultuser@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Test User',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            MobilePhone = '1234567890',
            TimeZoneSidKey = 'America/Los_Angeles',
            Username = 'testuser'+Math.round(Math.random()*10000)+'@test.com',
            ProfileId = profile.Id
        );
        insert testUser;
        
        // -------------------- Setup Queues (Group) and Members --------------------
        System.runAs(testUser) {
            String uniqueSuffix = String.valueOf(DateTime.now().getTime());
            
            Group duplicateQueue = new Group(
                Name = 'Duplicate Queue ' + uniqueSuffix,
                DeveloperName = 'Duplicate_Queue_' + uniqueSuffix,
                Type = 'Queue'
            );
            
            Group rrQueue = new Group(
                Name = 'RR Queue ' + uniqueSuffix,
                DeveloperName = 'RR_Queue_' + uniqueSuffix,
                Type = 'Queue'
            );
            
            insert new List<Group>{duplicateQueue, rrQueue};
                
                insert new List<GroupMember>{
                    new GroupMember(GroupId = duplicateQueue.Id, UserOrGroupId = testUser.Id),
                        new GroupMember(GroupId = rrQueue.Id, UserOrGroupId = testUser.Id)
                        };
                            }
        
        // -------------------- Setup Lead Assignment Rules --------------------
        
        List<Lead_Assignments_Rules__c> rules = new List<Lead_Assignments_Rules__c>();
        for (Integer i = 1; i <= 3; i++) {
            rules.add(new Lead_Assignments_Rules__c(
                Sequence__c = i,
                Active__c = true,
                Record_Type__c = 'Telesales_Leads'
            ));
        }
        insert rules;
        
        // -------------------- Setup Non-setup object: Roster__c --------------------
        insert new Roster__c(
            User__c = testUser.Id,
            Status__c = 'Active',
            Start_Date__c = System.today(),
            Month__c = String.valueOf(System.today().month()),
            Leave_Days__c = ''
        );
    }
    
    @IsTest
    static void testAdditionalCoverage() {
        // --- Test sendLeadsToRR path ---
        RecordType rtTelesales = [SELECT Id FROM RecordType WHERE DeveloperName = 'Telesales_Leads' LIMIT 1];
        RecordType rtPV = [SELECT Id FROM RecordType WHERE DeveloperName = 'PV_Leads' LIMIT 1];
        
        Lead l1 = new Lead(
            
            FirstName = 'Future',
            LastName = 'Lead',
            Company = 'Future Company ',
            Email = 'future.lead@example.com',
            MobilePhone = '55512345',
            Mobile_Country_Code__c = 'Afghanistan: 93',
            RecordTypeId = rtTelesales.Id,
            LeadSource = 'Website',
            Is_Web_to_Lead__c = true,
            Inquiry_Status__c = 'New'
        );
        insert l1;
        
        List<Lead> leads = [SELECT Id, RecordTypeId,TeleSalesLead__c, LeadSource, Is_Web_to_Lead__c FROM Lead WHERE Id = :l1.Id];
        Map<Id, Lead> leadOldMap = new Map<Id, Lead>(leads);
        
        Test.startTest();
        LeadTriggerHandler.sendLeadsToRR(leads, leadOldMap, false);
        Test.stopTest();
        
        // --- Test retainOldOwnerReadAccessFuture directly ---
        LeadTriggerHandler.retainOldOwnerReadAccessFuture(new List<Id>{l1.Id});
        
        
    }
    
    @IsTest
    static void testCallFutureRR() {
        RecordType rt = [SELECT Id FROM RecordType WHERE DeveloperName = 'Telesales_Leads' LIMIT 1];
        
        // Create multiple leads to trigger future method
        List<Lead> leads = new List<Lead>();
        for (Integer i = 1; i <= 5; i++) {
            leads.add(new Lead(
                FirstName = 'Future'+i,
                LastName = 'Lead'+i,
                Company = 'Future Company '+i,
                Email = 'future.lead'+i+'@example.com',
                MobilePhone = '55512345'+i,
                Mobile_Country_Code__c = 'Afghanistan: 93',
                RecordTypeId = rt.Id,
                Inquiry_Status__c = 'New',
                Preferred_Language__c = 'English'
            ));
        }
        insert leads;
        
        List<Id> leadIds = new List<Id>();
        for (Lead ld : leads) leadIds.add(ld.Id);
        
        // Call the future method within Test.startTest/Test.stopTest
        Test.startTest();
        LeadTriggerHandler.callfutureRR(leadIds);
        Test.stopTest();
        
        
    }
    // -------------------- Load Balancing & RR Assignment --------------------
    @IsTest
    static void testPerformLoadBalancedAndRRAssignment() {
        RecordType rt = [SELECT Id FROM RecordType WHERE DeveloperName = 'Telesales_Leads' LIMIT 1];
        
        List<Lead> leads = new List<Lead>();
        for (Integer i = 1; i <= 5; i++) {
            leads.add(new Lead(
                FirstName = 'John'+i,
                LastName = 'Doe'+i,
                Company = 'Test Company '+i,
                Email = 'john.doe'+i+'@example.com',
                MobilePhone = '123456789'+i,
                Mobile_Country_Code__c = 'Afghanistan: 93',
                RecordTypeId = rt.Id,
                Inquiry_Status__c = 'New',
                Preferred_Language__c = 'English',
                LeadSource = 'Advertisement'
            ));
        }
        insert leads;
        
        Map<Id, Lead> leadMap = new Map<Id, Lead>(leads);
        
        Test.startTest();
        LeadTriggerHandler.performLoadBalancedAndRRAssignment(leads, leadMap);
        Test.stopTest();
    }
    
    // -------------------- Create Sales Lead from TeleSales --------------------
    @IsTest
    static void testCreateSalesLeadFromTeleSales() {
        RecordType telesalesRT = [SELECT Id FROM RecordType WHERE DeveloperName = 'Telesales_Leads' LIMIT 1];
        RecordType rersRec = [SELECT Id FROM RecordType WHERE DeveloperName = 'Person_Lead' LIMIT 1];
        
        
        List<Lead> leads = new List<Lead>();
        List<Lead> leads2 = new List<Lead>();
        
        for (Integer i = 1; i <= 5; i++) {
            leads.add(new Lead(
                FirstName = 'Alice'+i,
                LastName = 'Smith'+i,
                Company = (i == 1) ? null : 'Company X',
                Email = 'juohn.doe'+i+'@example.com',
                MobilePhone = '123458789'+i,
                Mobile_Country_Code__c = 'Afghanistan: 93',
                LeadSource = 'Phone',
                Preferred_Language__c = 'French',
                Priority__c = 'P1',
                RecordTypeId = telesalesRT.Id
            ));
        }
        insert leads;
        
        for (Integer i = 1; i <= 6; i++) {
            leads2.add(new Lead(
                FirstName = 'Alice'+i,
                LastName = 'Smith'+i,
                Company = 'Company X',
                Email = 'juohn.doe'+i+'@example.com',
                MobilePhone = '123458789'+i,
                Mobile_Country_Code__c = 'Afghanistan: 93',
                LeadSource = 'Phone',
                Preferred_Language__c = 'French',
                Priority__c = 'P1',
                RecordTypeId = (i == 1) ? telesalesRT.Id : rersRec.Id,
                is_web_to_lead__c = true
                
            ));
        }
        insert leads2;
        
        
        Map<Id, Lead> oldLeadMap = new Map<Id, Lead>();
        for (Lead ld : leads) oldLeadMap.put(ld.Id, ld);
        
        for (Lead ld : leads) {
            ld.Status = 'Qualified';
            ld.Inquiry_Sub_Status__c = 'Discount Details';
        }
        
        LeadTriggerHandler.isTriggerActive = false;
        LeadTriggerHandler.bypassTrigger = false;
        
        Test.startTest();
        update leads;
        LeadTriggerHandler.createSalesLeadFromTeleSales(leads, oldLeadMap);
        LeadTriggerHandler.performLoadBalancedAndRRAssignment(leads, oldLeadMap);
        
        Test.stopTest();
    }
    
    // -------------------- Retain Old Owner Read Access --------------------
    @IsTest
    static void testRetainOldOwnerReadAccess() {
        RecordType pvRT = [SELECT Id FROM RecordType WHERE DeveloperName = 'PV_Leads' LIMIT 1];
        RecordType tsRT = [SELECT Id FROM RecordType WHERE DeveloperName = 'Telesales_Leads' LIMIT 1];
        
        List<Lead> leads = new List<Lead>();
        for (Integer i = 1; i <= 5; i++) {
            leads.add(new Lead(
                FirstName = 'Bob'+i,
                LastName = 'Brown'+i,
                Company = 'Company Y',
                Mobile_Country_Code__c = 'Afghanistan: 93',
                MobilePhone = '123456789'+i,
                RecordTypeId = pvRT.Id,
                Email = 'bob'+i+'@example.com',
                Status = 'New',
                Initiated_By_PV__c = UserInfo.getUserId()
            ));
        }
        insert leads;
        
        for (Lead ld : leads) {
            ld.RecordTypeId = tsRT.Id;
            ld.Status = 'Qualified';
        }
        update leads;
        
        Map<Id, Lead> oldMap = new Map<Id, Lead>(leads);
        
        Test.startTest();
        LeadTriggerHandler.retainOldOwnerReadAccess(leads, oldMap);
        Test.stopTest();
    }
    
    // -------------------- Default Values & Initiated PV --------------------
    @IsTest
    static void testSetDefaultValuesAndInitiatedPV() {
        RecordType rt = [SELECT Id FROM RecordType WHERE DeveloperName = 'Telesales_Leads' LIMIT 1];
        
        List<Lead> leads = new List<Lead>();
        for (Integer i = 1; i <= 5; i++) {
            leads.add(new Lead(
                FirstName = 'Charlie'+i,
                LastName = 'White'+i,
                Mobile_Country_Code__c = 'Afghanistan: 93',
                Email = 'charlie'+i+'@example.com',
                MobilePhone = '123456780'+i,
                Company = 'Company Z',
                RecordTypeId = rt.Id
            ));
        }
        insert leads;
        
        Map<Id, Lead> oldMap = new Map<Id, Lead>(leads);
        
        Test.startTest();
        LeadTriggerHandler.setDefaultValues(leads);
        LeadTriggerHandler.setInitiatedPV(leads);
        LeadTriggerHandler.setDefaultValuesBeforeUpdate(leads, oldMap);
        Test.stopTest();
    }
    
    @IsTest
    static void testSetDefaultValuesBeforeUpdate_AllBranches() {
        
        RecordType rt1 = [SELECT Id FROM RecordType WHERE DeveloperName = 'Telesales_Leads' LIMIT 1];
        RecordType rt2 = [SELECT Id FROM RecordType WHERE DeveloperName = 'Person_Lead' LIMIT 1];
        
        Profile p = [SELECT Id FROM Profile LIMIT 1];
        
        User userWithCategory = new User(
            Alias = 'cat1',
            Email = 'cat1@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'CatUser',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'Asia/Kolkata',
            Username = 'cat1'+System.currentTimeMillis()+'@test.com',
            ProfileId = p.Id,
            Catogory__c = 'Direct Sales'
        );
        
        User userWithoutCategory = new User(
            Alias = 'cat2',
            Email = 'cat2@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'NoCatUser',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'Asia/Kolkata',
            Username = 'cat2'+System.currentTimeMillis()+'@test.com',
            ProfileId = p.Id
        );
        
        insert new List<User>{userWithCategory, userWithoutCategory};
            List<Lead> leads = new List<Lead>();
        
        for(Integer i = 0; i < 3; i++) {
            leads.add(new Lead(
                FirstName = 'Test'+i,
                LastName = 'Lead'+i,
                Company = 'Test Co',
                RecordTypeId = rt1.Id,
                Mobile_Country_Code__c = 'India: 91',
                MobilePhone = '8877667766',
                Email = 'test@gmail.com'
            ));
        }
        
        insert leads;
        
        Map<Id, Lead> oldMap = new Map<Id, Lead>(
            [SELECT Id, OwnerId, RecordTypeId FROM Lead WHERE Id IN :leads]
        );
        leads[0].OwnerId = userWithCategory.Id;
        leads[0].RecordTypeId = rt2.Id;
        leads[1].OwnerId = userWithoutCategory.Id;
        List<Lead> updatedList = new List<Lead>();
        updatedList.addAll(leads);
        
        Test.startTest();
        LeadTriggerHandler.setDefaultValuesBeforeUpdate(updatedList, oldMap);
        Test.stopTest();
        System.assertEquals(null, leads[1].Sales_Category__c);
        
    }
    @IsTest
    static void testSetInitiatedPV_FullCoverage() {
        
        Profile pvProfile;
        List<Profile> profiles = [SELECT Id, Name FROM Profile WHERE Name = 'Promotion Venue' LIMIT 1];
        
        if(!profiles.isEmpty()) {
            pvProfile = profiles[0];
        } else {
            pvProfile = [SELECT Id, Name FROM Profile LIMIT 1];
        }
        
        User u = new User(
            Alias = 'pvusr',
            Email = 'pvuser@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'PV User',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'Asia/Kolkata',
            Username = 'pvuser'+System.currentTimeMillis()+'@test.com',
            ProfileId = pvProfile.Id
        );
        insert u;
    }
    @IsTest
    static void testSetDefaultValues_AllBranches() {
        
        RecordType rt = [SELECT Id FROM RecordType WHERE DeveloperName = 'Telesales_Leads' LIMIT 1];
        
        Profile p = [SELECT Id FROM Profile LIMIT 1];
        
        User userWithCategory = new User(
            Alias = 'cat1',
            Email = 'cat1@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'CatUser',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'Asia/Kolkata',
            Username = 'cat1'+System.currentTimeMillis()+'@test.com',
            ProfileId = p.Id,
            Catogory__c = 'Direct Sales'
        );
        
        insert new List<User>{userWithCategory};
            
            System.runAs(userWithCategory) {
                
                Lead l1 = new Lead(
                    FirstName = 'Test',
                    LastName = 'Lead1',
                    Company = 'Test Co',
                    RecordTypeId = rt.Id,
                    Mobile_Country_Code__c = 'India: 91',
                    MobilePhone = '9999999999',
                    Email = 'test1@test.com'
                );
                
                List<Lead> leads = new List<Lead>{l1};
                    
                    Test.startTest();
                LeadTriggerHandler.setDefaultValues(leads);
                Test.stopTest();
                
                System.assertEquals('Direct Sales', leads[0].Sales_Category__c);
                System.assertNotEquals(null, leads[0].Last_Activity_Date_Time__c);
                System.assertNotEquals(null, leads[0].Record_Type__c);
            }
    }
}