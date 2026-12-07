@isTest
public class LeadDuplicateCheckTest {

    
      @IsTest
    static void testFindDuplicateLead_WithDuplicate(){
      
            
          Profile p = [SELECT Id FROM Profile WHERE Name='Standard User' LIMIT 1];
        User directUser = new User(
            FirstName='Direct',
            LastName='SalesUser',
            Alias='dsuser',
            Email='directsalesuser@test.com',
            Username='directsalesuser@test.com.'+System.currentTimeMillis(),
            TimeZoneSidKey='America/Los_Angeles',
            LocaleSidKey='en_US',
            EmailEncodingKey='UTF-8',
            LanguageLocaleKey='en_US',
            ProfileId=p.Id,
            Catogory__c = 'Direct Sales'
        );
        insert directUser;

        System.runAs(directUser) {
         RecordType rt= [Select Id from RecordType where DeveloperName = 'Telesales_Leads'];
        Lead lead1 = TestDataFactoryClass.createLead('John', 'New', 'test1@test.com', '12345678');
        Lead lead2 = TestDataFactoryClass.createLead('Jane', 'New', 'test@test.com', '12345678');
        lead1.RecordTypeId =rt.ID;
        lead2.RecordTypeId= rt.Id;
        
     update new List<Lead> { lead1, lead2 };
        Test.startTest();
        List<Lead> leads = [SELECT Id, MobilePhone, Email,TeleSalesLead__c,RecordTypeId, Mobile_Country_Code__c, Duplicate_Lead__c, Existing_Lead__c, OwnerId,Sales_Category__c FROM Lead WHERE Id IN :new List<Id> {lead1.Id, lead2.Id}];
        LeadDuplicateCheck.findDuplicateLead(leads);
        Test.stopTest();
        
      //  System.assertEquals(true, leads[1].Duplicate_Lead__c, 'Duplicate lead should be marked');
        }
    }
    
    
       @IsTest
    static void testFindDuplicateLead_WithDuplicateIndirect(){
      
            
          Profile p = [SELECT Id FROM Profile WHERE Name='Standard User' LIMIT 1];
        User directUser = new User(
            FirstName='Direct',
            LastName='SalesUser',
            Alias='dsuser',
            Email='directsalesuser@test.com',
            Username='directsalesuser@test.com.'+System.currentTimeMillis(),
            TimeZoneSidKey='America/Los_Angeles',
            LocaleSidKey='en_US',
            EmailEncodingKey='UTF-8',
            LanguageLocaleKey='en_US',
            ProfileId=p.Id,
            Catogory__c = 'Indirect Sales'
        );
        insert directUser;

        System.runAs(directUser) {
         RecordType rt= [Select Id from RecordType where DeveloperName = 'Telesales_Leads'];
        Lead lead1 = TestDataFactoryClass.createLead('John', 'New', 'test1@test.com', '12345678');
        Lead lead2 = TestDataFactoryClass.createLead('Jane', 'New', 'test@test.com', '12345678');
        lead1.RecordTypeId =rt.ID;
        lead2.RecordTypeId= rt.Id;
        
     update new List<Lead> { lead1, lead2 };
        Test.startTest();
        List<Lead> leads = [SELECT Id, MobilePhone, Email,TeleSalesLead__c,RecordTypeId, Mobile_Country_Code__c, Duplicate_Lead__c, Existing_Lead__c, OwnerId,Sales_Category__c FROM Lead WHERE Id IN :new List<Id> {lead1.Id, lead2.Id}];
        LeadDuplicateCheck.findDuplicateLead(leads);
        Test.stopTest();
        
      //  System.assertEquals(true, leads[1].Duplicate_Lead__c, 'Duplicate lead should be marked');
        }
    }
}