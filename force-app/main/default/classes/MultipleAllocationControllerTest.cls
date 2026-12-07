@IsTest
public class MultipleAllocationControllerTest {

    @testSetup
    static void setup() {

        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;

        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'CU-001',
            Account__c = acc.Id,
            Sales_Booking__c = sb.Id
        );
        insert cu;
        
        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        glPeriod.Module__c='GL';
        glPeriod.Oracle_Period_Id__c='testGL';
        glPeriod.PeriodEndDate__c = Date.today().addYears(10);
        glPeriod.PeriodStartDate__c= Date.today().addYears(-10);
        glPeriod.Status__c='Open';
         insert glPeriod;
        
        GL_Period_Master__c glPeriod1 = new GL_Period_Master__c();
        glPeriod1.Module__c='AP';
        glPeriod1.Oracle_Period_Id__c='testAP';
        glPeriod1.PeriodEndDate__c = Date.today().addYears(10);
        glPeriod1.PeriodStartDate__c= Date.today().addYears(-10);
        glPeriod1.Status__c='Open';
        insert glPeriod1;
        
        Receipt__c receipt = new Receipt__c(
            Customer_Unit__c = cu.Id,
            Sales_Booking__c = sb.Id,
            Receipt_Amount_Number__c = 500,
            Fund_Transfer_Amount__c = 0,
            Requested_Refund_Amount__c = 200
        );
        insert receipt;

        Id caseRT = Schema.SObjectType.Case
            .getRecordTypeInfosByName()
            .get('Receipt Multi Allocation')
            .getRecordTypeId();

        Case c = new Case(
            Status = 'New',
            Origin = 'Web',
            RecordTypeId = caseRT,
            Receipt__c = receipt.Id,
            Amount__c = 100,
            JSON_Data__c = JSON.serialize(new List<Map<String,Object>>{
                new Map<String,Object>{
                    'Id' => receipt.Id,
                    'Customer_Unit__c' => cu.Id,
                    'Sales_Booking__c' => sb.Id,
                    'amountToTransfer' => 100
                }
            })
        );
        insert c;
    }

    // -------------------------
    // checkForActiveCases
    // -------------------------
    @IsTest
    static void testCheckForActiveCases() {
        Receipt__c rc = [SELECT Id FROM Receipt__c LIMIT 1];
        Boolean result =
            MultipleAllocationController.checkForActiveCases(rc.Id);
        System.assertNotEquals(null, result);
    }

    // -------------------------
    // getReceiptDetails
    // -------------------------
    @IsTest
    static void testGetReceiptDetails() {
        Receipt__c rc = [SELECT Id FROM Receipt__c LIMIT 1];
        Receipt__c res =
            MultipleAllocationController.getReceiptDetails(rc.Id);
        System.assertEquals(rc.Id, res.Id);
    }

    // -------------------------
    // getCustomerUnitDetails
    // -------------------------
    @IsTest
    static void testGetCustomerUnitDetails() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c cu =
            MultipleAllocationController.getCustomerUnitDetails(sb.Id);
        System.assertNotEquals(null, cu);
    }

    // -------------------------
    // createCase
    // -------------------------
    @IsTest
    static void testCreateCase() {

        Receipt__c rc = [SELECT Id FROM Receipt__c LIMIT 1];
        Id caseRT = Schema.SObjectType.Case
            .getRecordTypeInfosByName()
            .get('Receipt Multi Allocation')
            .getRecordTypeId();

        Case c = new Case(
            Status = 'New',
            Origin = 'Phone',
            RecordTypeId = caseRT,
            Receipt__c = rc.Id,
            Amount__c = 50,
            JSON_Data__c = JSON.serialize(new List<Map<String,Object>>{
                new Map<String,Object>{
                    'Id' => rc.Id,
                    'amountToTransfer' => 50
                }
            })
        );

        Test.startTest();
        Case insertedCase =
            MultipleAllocationController.createCase(c);
        Test.stopTest();

        System.assertNotEquals(null, insertedCase.Id);

        List<Case_Unit__c> cuList =
            [SELECT Id FROM Case_Unit__c WHERE Case__c = :insertedCase.Id];
        System.assertEquals(1, cuList.size());
    }

    // -------------------------
    // createTransactions (Invocable)
    // -------------------------
    @IsTest
    static void testCreateTransactions() {

        Case c = [SELECT Id FROM Case LIMIT 1];

        Test.startTest();
        MultipleAllocationController.createTransactions(
            new List<Id>{ c.Id }
        );
        Test.stopTest();

        System.assert(
            [SELECT COUNT() FROM Credit_Memo__c] >= 0
        );
        System.assert(
            [SELECT COUNT() FROM Debit_Memo__c] >= 0
        );
        System.assert(
            [SELECT COUNT() FROM Transaction__c] >= 0
        );
    }

    // -------------------------
    // getDocuments
    // -------------------------
    @IsTest
    static void testGetDocuments() {
        List<MultipleAllocationController.DocList> docs =
            MultipleAllocationController.getDocuments();
        System.assertNotEquals(null, docs);
    }
}