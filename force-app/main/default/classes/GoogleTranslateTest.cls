@IsTest
public class GoogleTranslateTest {

    @IsTest
    static void testGetRecordAndFieldMap() {

        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Translation_Config__c tc = new Translation_Config__c(
            Source_Field__c = 'Name',
            Target_Field__c = 'Description',
            Target_Object__c = 'Account',
            Active__c = true
        );
        insert tc;

        GoogleTranslate.getRecordAndFieldMap(acc.Id, 'Account');
    }

    @IsTest
    static void testGetTranslationApiAESKey() {

        try {
            GoogleTranslate.getTranslationApiAESKey();
        } catch (Exception e) {
        }
    }
}