@IsTest
public class SendNeedMoreInfoControllerTest {
    
    @IsTest
    private static void testCreateNeedMoreInfoTask() {
        
        Agency_Onboarding__c onboarding = new Agency_Onboarding__c();
        onboarding.Agency_Name__c = 'Test';
        onboarding.Email__c = 'testagency@gmail.com';
        
        insert onboarding;
        
        Test.startTest();
        SendNeedMoreInfoController.createNeedMoreInfoTask(onboarding.Id, 'Trade License', 'Upload');
        Test.stopTest();
    }

}