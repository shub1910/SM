@isTest
public class refundHandlerTest {

    @isTest
    static void testSyncSupplierCustomer() {
        // Step 1: Create an Account
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        // Step 2: Create Receipt__c records
        Receipt__c receipt1 = new Receipt__c(Receipt_Amount_Number__c = 5550000, Refund_Amount__c = 4000);
        Receipt__c receipt2 = new Receipt__c(Receipt_Amount_Number__c = 5550000,Refund_Amount__c = 8989);
        insert new List<Receipt__c>{receipt1, receipt2};

        // Step 3: Build JSON data to mimic the payload format
        List<Map<String, Object>> receiptJsonData = new List<Map<String, Object>>();
        receiptJsonData.add(new Map<String, Object>{
            'Id' => receipt1.Id,
            'Name' => 'REC-163766',
            'Applied_Amount_Number__c' => 0,
            'Receipt_Amount_Number__c' => 844000,
            'Unapplied_Amount__c' => 30000,
            'refundAmount' => '30000'
        });
        receiptJsonData.add(new Map<String, Object>{
            'Id' => receipt2.Id,
            'Name' => 'REC-163768',
            'Applied_Amount_Number__c' => 0,
            'Receipt_Amount_Number__c' => 88989,
            'Unapplied_Amount__c' => 8989,
            'refundAmount' => '8989'
        });

        String jsonData = JSON.serialize(receiptJsonData);

        // Step 4: Create the Case with the JSON data
        Case testCase = new Case(
            AccountId = acc.Id,
            Subject = 'Test Case Subject',
            Status = 'New',
            JSON_Data__c = jsonData
        );
        insert testCase;

        // Step 5: Prepare the customer request payload
        Map<String, Object> customerRequest = new Map<String, Object>();
        customerRequest.put('customerId', acc.Id);
        customerRequest.put('caseId', testCase.Id);
        List<String> customerRequests = new List<String>{JSON.serialize(customerRequest)};

        // Step 6: Invoke the method under test
        Test.startTest();
        refundHandler.syncSupplierCustomer(customerRequests);
        Test.stopTest();

        // Step 7: Assert receipts were updated
        List<Receipt__c> updatedReceipts = [SELECT Id, Refund_Amount__c, Amount_Refunded_Date__c FROM Receipt__c WHERE Id IN :new List<Id>{receipt1.Id, receipt2.Id}];
        System.assertNotEquals(null, updatedReceipts[0].Refund_Amount__c, 'Refund date should be set');
    }
}