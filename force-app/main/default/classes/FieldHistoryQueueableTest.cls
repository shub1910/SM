@IsTest
private class FieldHistoryQueueableTest {

    @IsTest
    static void testQueueableWithRecords() {
        List<Data_Change_Tracker__c> historyList = new List<Data_Change_Tracker__c>();
        historyList.add(new Data_Change_Tracker__c(
            Field_Name__c   = 'Inventory Status',
            Field_Api__c    = 'Inventory_Status__c',
            Object_Name__c  = 'Inventory__c',
            Record_Id__c    = null,
            Old_Value__c    = 'Bulk Booking',
            New_Value__c    = 'Standard',
            Changed_By__c   = UserInfo.getUserId(),
            Changed_Date__c = System.now()
        ));

        
        Test.startTest();
        System.enqueueJob(new FieldHistoryQueueable(historyList));
        Test.stopTest();
        
        List<Data_Change_Tracker__c> insertedRecords = [SELECT Id, Field_Name__c, Old_Value__c, New_Value__c 
                                                        FROM Data_Change_Tracker__c];
        System.assertEquals(1, insertedRecords.size(), 'One record should be inserted');
        System.assertEquals('Bulk Booking', insertedRecords[0].Old_Value__c);
        System.assertEquals('Standard', insertedRecords[0].New_Value__c);
        System.assertEquals('Inventory Status', insertedRecords[0].Field_Name__c);
    }

    @IsTest
    static void testQueueableWithEmptyList() {
        Test.startTest();
        System.enqueueJob(new FieldHistoryQueueable(new List<Data_Change_Tracker__c>()));
        Test.stopTest();

        List<Data_Change_Tracker__c> insertedRecords = [SELECT Id FROM Data_Change_Tracker__c];
        System.assertEquals(0, insertedRecords.size(), 'No records should be inserted');
    }
}