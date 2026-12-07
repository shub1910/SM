@isTest
public class AgentOnboardingTriggerHandlerTest {
	@isTest
    static void testAfterInsert(){
        Id recordTypeId = Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByDeveloperName()
            .get('Agency_Registration')
            .getRecordTypeId();
		Id recordType2Id = Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByDeveloperName()
            .get('Bank_Detail_Update')
            .getRecordTypeId();
		Id recordType3Id = Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByDeveloperName()
            .get('Agent_Details_Update')
            .getRecordTypeId();

       // create an Agency_Onboarding__c record
        Agency_Onboarding__c onboardingRecord1 = TestDataFactoryClass.createAgencyOnboardingRecord('Under Approval', 'test@gmail.com', 'signatory2@example.com');
        Agency_Onboarding__c onboardingRecord2 = TestDataFactoryClass.createAgencyOnboardingRecord('Under Approval', 'test@gmail.com', 'signatory2@example.com');
        onboardingRecord2.RecordTypeId = recordType2Id;
        update onboardingRecord2;
        
        Agency_Onboarding__c onboardingRecord3 = TestDataFactoryClass.createAgencyOnboardingRecord('Under Approval', 'test@gmail.com', 'signatory2@example.com');
        onboardingRecord3.RecordTypeId = recordType3Id;
        update onboardingRecord3;
        
        List<Agency_Onboarding__c> onboardingList = new List<Agency_Onboarding__c>{onboardingRecord1, onboardingRecord2, onboardingRecord3};
            
        Test.startTest();
    //    AgentOnboardingTriggerHandler.afterInsert(onboardingList, new Map<Id, Agency_Onboarding__c>());
        Test.stopTest();
        
        List<EmailMessage> emailMessages = [SELECT Id, ToAddress, Subject FROM EmailMessage WHERE Agency_Onboarding__c = :onboardingList[0].Id];
    }
    
		@isTest
    static void testAfterInsertException(){
        Id recordTypeId = Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByDeveloperName()
            .get('Agency_Registration')
            .getRecordTypeId();
		Id recordType2Id = Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByDeveloperName()
            .get('Bank_Detail_Update')
            .getRecordTypeId();
		Id recordType3Id = Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByDeveloperName()
            .get('Agent_Details_Update')
            .getRecordTypeId();

       // create an Agency_Onboarding__c record
        Agency_Onboarding__c onboardingRecord1 = TestDataFactoryClass.createAgencyOnboardingRecord('Under Approval', 'test@gmail.com', 'signatory2@example.com');
        Agency_Onboarding__c onboardingRecord2 = TestDataFactoryClass.createAgencyOnboardingRecord('Under Approval', '', 'signatory2@example.com');
        onboardingRecord2.RecordTypeId = recordType2Id;
        update onboardingRecord2;
        
        Agency_Onboarding__c onboardingRecord3 = TestDataFactoryClass.createAgencyOnboardingRecord('Under Approval', '', 'signatory2@example.com');
        onboardingRecord3.RecordTypeId = recordType3Id;
        update onboardingRecord3;
        
        List<Agency_Onboarding__c> onboardingList = new List<Agency_Onboarding__c>{onboardingRecord1, onboardingRecord2, onboardingRecord3};
            
        Test.startTest();
    //    AgentOnboardingTriggerHandler.afterInsert(onboardingList, new Map<Id, Agency_Onboarding__c>());
        Test.stopTest();
        
        List<EmailMessage> emailMessages = [SELECT Id, ToAddress, Subject FROM EmailMessage WHERE Agency_Onboarding__c = :onboardingList[0].Id];
    }
    
    @isTest
    static void testAfterUpdateApprovedStatus(){
        
        Agency_Onboarding__c onboardingRecord = TestDataFactoryClass.createAgencyOnboardingRecord('Approved', 'test2@example.com', 'signatory2@example.com');
        
       	Map<Id, Agency_Onboarding__c> oldMap = new Map<Id, Agency_Onboarding__c>();
        oldMap.put(onboardingRecord.Id, onboardingRecord);
        system.debug('oldMap '+ oldMap);
        
        onboardingRecord.Status__c = 'Approved';
        oldMap.put(onboardingRecord.Id, onboardingRecord);
        Test.startTest();
        AgentOnboardingTriggerHandler.afterUpdate(new List<Agency_Onboarding__c>{onboardingRecord}, oldMap);
        Test.stopTest();
        List<EmailMessage> emailMessages = [SELECT Id, ToAddress, Subject FROM EmailMessage WHERE Agency_Onboarding__c = :onboardingRecord.Id];
    }
/*
    @isTest
    static void testSendOtpMail(){
        Agency__c agency = new Agency__c(Trade_License_Number__c = 'TRADE123', Status__c = 'Active');
        insert agency;
        String otp = AgentOnboardingTriggerHandler.sendOtpMail('TRADE123', 'otp@example.com', 'Active');
        
        Test.startTest();
        List<EmailMessage> emailMessages = [SELECT Id, ToAddress, Subject, HtmlBody FROM EmailMessage WHERE ToAddress = 'otp@example.com'];
        Test.stopTest();
    }
*/
  @isTest
    static void testSendReqSubmittedEmail(){
        Agency_Onboarding__c onboardingRecord = TestDataFactoryClass.createAgencyOnboardingRecord('Approved', 'test2@example.com', 'signatory2@example.com');
        
        Test.startTest();
        AgentOnboardingTriggerHandler.sendReqSubmittedEmail(onboardingRecord.Id);
        Test.stopTest();
        
        Agency_Onboarding__c updatedOnboarding = [SELECT Id, Status__c FROM Agency_Onboarding__c WHERE Id = :onboardingRecord.Id];
    }
    
    @isTest
    static void testSendApprovedEmail(){
        Id recordTypeId = Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByDeveloperName()
            .get('Agency_Registration')
            .getRecordTypeId();
		Id recordType2Id = Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByDeveloperName()
            .get('Bank_Detail_Update')
            .getRecordTypeId();
		Id recordType3Id = Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByDeveloperName()
            .get('Agent_Details_Update')
            .getRecordTypeId();
        
         // Create Agency record
        Agency__c agency = new Agency__c(
            Name = 'Test Agency',
            Trade_License_Number__c = 'TL123456',
            Bank_Name__c = 'Test Bank',
            Bank_Account_Number__c = '1234567890',
            Company_Email__c = 'test@test.com',
            Company_Phone__c = '1234567890',
            Status__c = 'Active',
            Passport_Number__c = '5648548489'
        );
        insert agency;
        
        List<Agency_Onboarding__c> records = new List<Agency_Onboarding__c>{
            new Agency_Onboarding__c(
                Agency_Name__c = 'Test Agency 1',
                Status__c = 'Under Approval',
                Email__c = 'test1@example.com',
                Signatory_Email__c = 'signatory1@example.com',
                RecordTypeId = recordTypeId
            ),
            new Agency_Onboarding__c(
                Agency_Name__c = 'Test Agency 2',
                Status__c = 'Under Approval',
                Email__c = 'test2@example.com',
                RecordTypeId = recordType2Id
            )
        };
        insert records;
        Test.startTest();
        AgentOnboardingTriggerHandler.sendOtpMail('TL123456', 'test@test.com', '');
       	AgentOnboardingTriggerHandler.sendApprovedEmail(records);
        Test.stopTest();
    }
}