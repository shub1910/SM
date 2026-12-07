/*        
Test Class - EOITriggerHandlerTest --EOIControllerTest

*/
@isTest
public class EOIControllerTest {
/* Test Class for EOIController */

 @TestSetup
    static void makeData() {
         Profile sysAdminProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        
        User adminUser = new User (FirstName = 'Admin', LastName = 'Test', Email = 'admin@testorg.com', Username = 'adminuser' + DateTime.now().getTime() + '@testorg.com', EmailEncodingKey = 'UTF-8',
            Alias = 'atest', TimeZoneSidKey = 'America/Los_Angeles', LocaleSidKey = 'en_US', LanguageLocaleKey = 'en_US', ProfileId = sysAdminProfile.Id, IsActive = true );
        INSERT adminUser;
        
        Operating_Units__c operUni =new Operating_Units__c(Name = 'Test Operating Unit');
        INSERT operUni;

        Project__c project = new Project__c ( Name = 'Test Project', Operating_Unit__c = operUni.Id, Unit_Type_wise_Token_Amount__c = 5000, Project_Code__c = '000');
        INSERT project;
        
        
        Agency__c agency = new Agency__c (User__c =adminUser.Id, Name = 'Test Agency', Agency_Number__c = 'TEST123',
            Email__c = 'test@agency.com', Phone_Number__c = '1234567890', Passport_Number__c = 'PASS123');
        INSERT agency;
        system.debug('agency'+agency.Id);
        
        EOI__c eoi = new EOI__c (Project__c = project.Id, Agency_Name__c = agency.Id, First_Name__c = 'Test',
            Last_Name__c = 'User', Email_Address__c = 'test@test.com', Mobile__c = '1234567890',
            Country_Code__c = 'United Arab Emirates: 971', Buyer_Type__c = 'Individual', Country__c = 'United Arab Emirates',
            Country_of_Residence__c = 'United Arab Emirates', //K1
            Cities__c = 'Dubai', First_Applicant_Address__c = 'Test Address', Passport_No__c = 'TEST123',
            Status__c = 'Pending Verification', Unit_Preferences__c = 'Retail', Deposit_Amount__c = 30000,
            Mode_of_Payment__c = 'Cash'
        );
        insert eoi;
    }

    @isTest
    static void testConstructor() {
        EOI__c eoi = [SELECT Id, Agency_Name__r.Id,Project__r.Id FROM EOI__c LIMIT 1];
        Agency__c agency = [Select id from Agency__c Where Name = 'Test Agency' limit 1];
        Project__c project =[Select id from Project__c limit 1];
        
        PageReference pageRef = Page.EOI_Page;
        Test.setCurrentPage(pageRef);

        Map<String, Object> eoiData = new Map<String, Object> {'Agency_Name__c' => agency.Id, 'First_Name__c' => 'Test', 'Project__c'=> project.Id, 'Last_Name__c' => 'User' };
        
        ApexPages.currentPage().getParameters().put('eoiData', JSON.serialize(eoiData));
        Test.startTest();
            ApexPages.StandardController sc = new ApexPages.StandardController(eoi);
            EOIController controller = new EOIController(sc);
        Test.stopTest();
        System.assertNotEquals(null, controller.projectName, 'Project name should be set');
    }
    
    @isTest
    static void testGetCountries() {
        Test.startTest();
        List<String> countries = EOIController.getCountries();
        Test.stopTest();
        System.assertNotEquals(0, countries.size(), 'Should return list of countries');
    }
    
    @isTest
    static void testUpdateEOI() {
        EOI__c eoi = [SELECT Id FROM EOI__c LIMIT 1];
        
        Test.startTest();
        	
            Boolean updateResult = EOIController.updateEOI(eoi.Id, false);
            System.assertEquals(true, updateResult, 'Update should be successful');
            Boolean deleteResult = EOIController.updateEOI(eoi.Id, true);
            System.assertEquals(true, deleteResult, 'Delete should be successful');
        Test.stopTest();
        
        List<EOI__c> deletedEOI = [SELECT Id FROM EOI__c WHERE Id = :eoi.Id];
        System.assertEquals(0, deletedEOI.size(), 'EOI should be deleted');
    }
    
    @isTest
    static void testInsertEOI() {
        Project__c project = [SELECT Id FROM Project__c LIMIT 1];
        EOI__c newEOI = new EOI__c (Project__c = project.Id, First_Name__c = 'New', Last_Name__c = 'User', Email_Address__c = 'new@test.com',
            Mobile__c = '9876543210', Country_Code__c = 'United Arab Emirates: 971', Buyer_Type__c = 'Individual', Country__c = 'United Arab Emirates',
            Country_of_Residence__c = 'United Arab Emirates', //K1
            Cities__c = 'Dubai', First_Applicant_Address__c = 'New Address', Passport_No__c = 'NEW123');
        List<Unit_Preference__c> unitPrefs = new List<Unit_Preference__c> { new Unit_Preference__c (Unit_Preference__c = '1 BR', No_Of_Units__c = 2) };
        List<Mode_Of_Payment__c> mopList = new List<Mode_of_payment__c> ();
        Test.startTest();
            EOIController.EOICreateReturnWrapper returnValue = new EOIController.EOICreateReturnWrapper();
            returnValue = EOIController.insertEOI(newEOI,unitPrefs,mopList);
        Test.stopTest();
        
        System.assertNotEquals(null, returnValue.eoiRecordId, 'EOI should be inserted successfully');
        
        EOI__c insertedEOI = [SELECT Id, Account__c, Lead__c FROM EOI__c WHERE Id = :returnValue.eoiRecordId];
        System.assertNotEquals(null, insertedEOI.Account__c, 'Account should be created and linked');
        System.assertNotEquals(null, insertedEOI.Lead__c, 'Lead should be created and linked');
    }
    
    @isTest
    static void testGetEOIDocuments() {
        EOI__c eoi = [SELECT Id FROM EOI__c LIMIT 1];
        // Create a test ContentVersion
        ContentVersion cv = new ContentVersion (Title = 'Test EOI Document', PathOnClient = 'test.pdf', VersionData = Blob.valueOf('Test Content'), IsMajorVersion = true);
        INSERT cv;
	
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        ContentDocumentLink cdl = new ContentDocumentLink (ContentDocumentId = conDocId, LinkedEntityId = eoi.Id, ShareType = 'V');
        INSERT cdl;
        
        ContentVersion cv1 = new ContentVersion (Title = 'Test EOI Document', PathOnClient = 'test.pdf', VersionData = Blob.valueOf('Test Content'), IsMajorVersion = true);
        INSERT cv1;
		Id conDocId2 = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv1.Id].ContentDocumentId;
		
        String eoiId = eoi.Id;
		ContentManagerController.updateDocumentType(conDocId2, 'Generated SPA', eoiId, 'Test Document');
        
        Test.startTest();
            String versionId = EOIController.getEOIDocuments(eoi.Id);
        Test.stopTest();
        System.assertNotEquals(null, versionId, 'Should return content version ID');
    }
    
    @isTest
    static void testGetAgencyByName() {
        Agency__c agency = [SELECT Name FROM Agency__c LIMIT 1];
        
        Test.startTest();
            List<Agency__c> agencies = EOIController.getAgencyByName(agency.Name);
        Test.stopTest();
        
        System.assertEquals(1, agencies.size(), 'Should return one agency');
    }
    
    @isTest
    static void testGetProjectByName() {
        Project__c project = [SELECT Name FROM Project__c LIMIT 1];
        
        Test.startTest();
            List<Project__c> projects = EOIController.getProjectByName(project.Name);
        Test.stopTest();
        
        System.assertEquals(1, projects.size(), 'Should return one project');
    }
    
    @isTest
    static void testGetProjectUnitTokenAmount() {
        Project__c project = [SELECT Id FROM Project__c LIMIT 1];
        
        Test.startTest();
        Project__c result = EOIController.getProjectUnitTokenAmount(project.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Should return project details');
        System.assertEquals(5000, result.Unit_Type_wise_Token_Amount__c, 'Should return correct token amount');
    }
   	
    @isTest
    static void testPickListValueDynamically() {
        Test.startTest();
        List<EOIController.customValueWrapper> picklistValues = EOIController.pickListValueDynamically(
            new EOI__c(), 'Status__c'
        );
        Test.stopTest();
        
        System.assertNotEquals(0, picklistValues.size(), 'Should return picklist values');
    }
	@isTest
    static void testCheckNeedforInfo() {
        // Step 1: Create a user with a profile other than 'Sales Admin' or 'System Administrator'
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User testUser = new User(
            FirstName = 'Test', LastName = 'User', Email = 'testuser@example.com',
            Username = 'testuser' + DateTime.now().getTime() + '@example.com',
            Alias = 'tuser', TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US', LanguageLocaleKey = 'en_US',EmailEncodingKey = 'UTF-8',
            ProfileId = p.Id, IsActive = true
        );
        insert testUser;
    
        // Step 2 & 3: Create old and new EOI records with status changes
        EOI__c oldEOI = new EOI__c(
            OwnerId = testUser.Id,
            Status__c = 'RFI By Sales Admin'
        );
    
        EOI__c newEOI = new EOI__c(
            OwnerId = testUser.Id,
            Status__c = 'Pending Verification'
        );
    
        Map<Id, EOI__c> oldMap = new Map<Id, EOI__c>{  oldEOI.Id => oldEOI };
        List<EOI__c> newList = new List<EOI__c>{ newEOI };
    
        Boolean errorThrown = false;
    
        System.runAs(testUser) {
            try {
                EOITriggerHandler.checkNeedforInfo(newList, oldMap);
            } catch (Exception e) {
                errorThrown = true;
                System.assert(e.getMessage().contains('You are not allowed to update'), 'Expected error message');
            }
        }
    
        //System.assert(errorThrown, 'Expected addError to throw exception');
    }
    public static User createUserWithProfile(String profileName, String aliasPrefix) {
		Profile prof = [SELECT Id FROM Profile WHERE Name = :profileName LIMIT 1];
		User u = new User(
		FirstName = profileName.split(' ')[0],
            LastName = 'User',
            Email = aliasPrefix + DateTime.now().getTime() + '@testorg.com',
            Username = aliasPrefix + DateTime.now().getTime() + '@testorg.com',
            Alias = aliasPrefix,
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            LanguageLocaleKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = prof.Id,
            IsActive = true		
		);
		insert u;
        return u;
	}
	@isTest
    static void testWithDifferentProfiles() {
		User salesAdmin = createUserWithProfile('Sales Admin HOD', 'sadmin');
		User salesVP = createUserWithProfile('Sales VP', 'svp');
		salesVP.ManagerId = salesAdmin.Id;
		update salesVP;
        User propertyConsultant = createUserWithProfile('Property Consultant', 'pconsult');	
		propertyConsultant.ManagerId = salesVP.Id;
		update propertyConsultant;
		
		salesAdmin = [SELECT Id, ManagerId, Manager.Profile.Name, Manager.Manager.Profile.Name FROM User WHERE Id = :salesAdmin.Id];
		salesVP = [SELECT Id, ManagerId, Manager.Profile.Name, Manager.Manager.Profile.Name FROM User WHERE Id = :salesVP.Id];
		propertyConsultant = [SELECT Id, ManagerId, Manager.Profile.Name, Manager.Manager.Profile.Name FROM User WHERE Id = :propertyConsultant.Id];
		
		System.runAs(salesAdmin) {
            EOITriggerHandler.UserWrapper uw = EOITriggerHandler.getManagers(salesAdmin);
    	}
		System.runAs(salesVP) {
            EOITriggerHandler.UserWrapper uw = EOITriggerHandler.getManagers(salesVP);
    	}
		System.runAs(propertyConsultant) {
            EOITriggerHandler.UserWrapper uw = EOITriggerHandler.getManagers(propertyConsultant);
    	}
		
	}
}