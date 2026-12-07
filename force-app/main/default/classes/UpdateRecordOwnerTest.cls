@isTest
public class UpdateRecordOwnerTest {

    @isTest
    static void testUpdateOwner() {
        
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User u1 = new User(
            Alias = 'test1',
            Email = 'test1@example.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'User1',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'Asia/Kolkata',
            Username = 'test1' + System.currentTimeMillis() + '@example.com'
        );

        User u2 = new User(
            Alias = 'test2',
            Email = 'test2@example.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'User2',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'Asia/Kolkata',
            Username = 'test2' + System.currentTimeMillis() + '@example.com'
        );

        insert new List<User>{u1, u2};
            
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        UpdateRecordOwner.InputWrapper input = new UpdateRecordOwner.InputWrapper();
        input.recordId = acc.Id;
        input.userId = u2.Id;

        List<UpdateRecordOwner.InputWrapper> inputs = new List<UpdateRecordOwner.InputWrapper>{input};
            
        Test.startTest();
        UpdateRecordOwner.updateOwner(inputs);
        Test.stopTest();
        
        Account updatedAcc = [SELECT Id, OwnerId FROM Account WHERE Id = :acc.Id];

        System.assertEquals(u2.Id, updatedAcc.OwnerId, 'Owner should be updated to new user');
    }
}