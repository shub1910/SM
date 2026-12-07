@isTest
public class dctTriggerTest {
    @isTest
    static void testDeleteRecord(){
        Data_Change_Tracker__c dct = new Data_Change_Tracker__c(
            Object_Name__c = 'Account',
            Old_Value__c = 'Delete'
        );
        insert dct;

        Test.startTest();
        try {
            delete dct;
        } catch (Exception e) {
            
        }
        Test.stopTest();
    }
}