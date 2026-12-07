@isTest
public class creditMemoTriggerHandlerTest {
	@testSetup
    static void setupTestData() {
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
        
        Sales_Booking__c salesBooking = new Sales_Booking__c();
        insert salesBooking;
        List<Customer_Unit__c> customerUnits = new List<Customer_Unit__c>();
        for (Integer i = 0; i < 2; i++) {
            customerUnits.add(new Customer_Unit__c(Name = 'Test Unit ' + i, Sales_Booking__c = salesBooking.Id ));
        }
        insert customerUnits;
        
        Invoice__c invoice = new Invoice__c();
        invoice.Customer_Unit__c = customerUnits[0].Id;
        invoice.Sales_Booking__c = salesBooking.Id;
        INSERT invoice;
        Invoice_Item__c invItm = new Invoice_Item__c(Invoice__c = invoice.Id);
        INSERT invItm;

        // Create test Credit_Memo__c records
        Integer i = 0;
        List<Credit_Memo__c> creditMemos = new List<Credit_Memo__c>();
        for (Customer_Unit__c unit : customerUnits) {
            if(i<=0){
                creditMemos.add(new Credit_Memo__c(
                    Customer_Unit__c = unit.Id,
                    Synch_Credit_Memo_to_Oracle__c = false,
                    Credit_Memo_Type__c = 'Fund Transfer',
                    GL_Date__c = System.today(),
                    Applied_Amount_Number__c = 0,
                    Invoice__c = invoice.Id
                ));
            } else {
                creditMemos.add(new Credit_Memo__c(
                    Customer_Unit__c = unit.Id,
                    Synch_Credit_Memo_to_Oracle__c = false,
                    Credit_Memo_Type__c = 'Fund Transfer',
                    GL_Date__c = System.today(),
                    Applied_Amount_Number__c = 0
                ));
            }
        }
        insert creditMemos;
        
        
    }
    @isTest
    static void testBeforeInsertEvent() {
        List<Credit_Memo__c> newMemos = [SELECT Id, Document_Identifier__c, Operating_Unit_Developer_Id__c, Operating_Unit_Name__c, Case__c, Customer_Unit__c, Credit_Memo_Type__c, Transaction_Type__c, Invoice__c, Transaction_Type1__c, Debit_Memo__c, GL_Date__c, Synch_Credit_Memo_to_Oracle__c, Credit_Memo__c.Sales_Booking__c FROM Credit_Memo__c];
        Test.startTest();
        
        // Simulate Before Insert Trigger
        CreditMemoTriggerHandler handler = new CreditMemoTriggerHandler(
            newMemos, null, null, null, true, false, false, false
        );
        handler.BeforeInsertEvent();
        
        Test.stopTest();

        for (Credit_Memo__c memo : newMemos) {
            System.assertEquals(true, memo.Synch_Credit_Memo_to_Oracle__c, 'Synch_Credit_Memo_to_Oracle__c should be true');
        }
    }
    @isTest
    static void testAfterInsertEvent() {
        List<Credit_Memo__c> newMemos = [SELECT Id, Invoice__c,Credit_Memo_Type__c,Applied_Amount_Number__c,GL_Date__c, Unapplied_Amount__c, Customer_Unit__c, Credit_Memo_Number__c, Synch_Credit_Memo_to_Oracle__c FROM Credit_Memo__c];
        Map<Id, Credit_Memo__c> newMap = new Map<Id, Credit_Memo__c>(newMemos);

        Test.startTest();

        CreditMemoTriggerHandler handler = new CreditMemoTriggerHandler(
            newMemos, null, newMap, null, true, false, false, false
        );
        handler.AfterInsertEvent();

        Test.stopTest();

    }
    @isTest
    static void testUpdateUnappliedCreditMemoAmount() {
        Credit_Memo__c creditMemo = [SELECT Id, Customer_Unit__c FROM Credit_Memo__c LIMIT 1];
        
        Test.startTest();

        update creditMemo;
         
        Test.stopTest();

        Customer_Unit__c customerUnit = [
            SELECT Id, Unapplied_Credit_Memo_Amount__c
            FROM Customer_Unit__c
            WHERE Id = :creditMemo.Customer_Unit__c
        ];

        delete creditMemo;
    }

    @isTest
    static void testGetCreditMemos() {
        Map<Id, Credit_Memo__c> memos = new Map<Id, Credit_Memo__c>([SELECT Id FROM Credit_Memo__c]);

        Test.startTest();
        List<Credit_Memo__c> result = creditMemoTriggerHandler.getCreditMemos(memos.keySet());
        Test.stopTest();

        System.assertEquals(memos.size(), result.size());
    }

    @isTest
    static void testGenerateQrCodeForSaudiArabiaProject() {
        Project__c project = new Project__c(Name = 'Saudi Project', Country__c = 'Saudi Arabia');
        insert project;
        Customer_Unit__c customerUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        customerUnit.Project__c = project.Id;
        update customerUnit;
        Credit_Memo__c creditMemo = [SELECT Id FROM Credit_Memo__c WHERE Customer_Unit__c = :customerUnit.Id LIMIT 1];

        Test.startTest();
        creditMemoTriggerHandler.generateQrCode(new Set<Id>{ creditMemo.Id });
        Test.stopTest();

        System.assertNotEquals(null, creditMemo.Id);
    }

    @isTest
    static void testUpdateTriggersBeforeAndAfterUpdateLogic() {
        Credit_Memo__c creditMemo = [SELECT Id, Applied_Amount_Number__c FROM Credit_Memo__c LIMIT 1];

        Test.startTest();
        creditMemo.Applied_Amount_Number__c = 10;
        update creditMemo;
        Test.stopTest();

        System.assertEquals(10, [SELECT Applied_Amount_Number__c FROM Credit_Memo__c WHERE Id = :creditMemo.Id].Applied_Amount_Number__c);
    }

    @isTest
    static void testDeleteAndUndelete() {
        Credit_Memo__c creditMemo = [SELECT Id FROM Credit_Memo__c LIMIT 1];

        Test.startTest();
        delete creditMemo;
        undelete creditMemo;
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM Credit_Memo__c WHERE Id = :creditMemo.Id]);
    }

    @isTest
    static void testHandlerEventsWithoutRecordChanges() {
        List<Credit_Memo__c> memos = [SELECT Id, Customer_Unit__c, Invoice__c, Credit_Memo_Number__c, Unapplied_Amount__c, Status__c, Synch_Credit_Memo_to_Oracle__c, Credit_Memo_Type__c, Applied_Amount_Number__c, GL_Date__c FROM Credit_Memo__c];
        Map<Id, Credit_Memo__c> memoMap = new Map<Id, Credit_Memo__c>(memos);

        Test.startTest();
        creditMemoTriggerHandler handler = new creditMemoTriggerHandler(memos, memos, memoMap, memoMap, false, true, false, false);
        handler.BeforeDeleteEvent();
        handler.AfterDeleteEvent();
        handler.AfterUndeleteEvent();
        Test.stopTest();

        System.assertEquals(2, memos.size());
    }

    @isTest
    static void testGenerateQrCodes() {
        Customer_Unit__c customerUnit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Invoice__c invoice = new Invoice__c(Customer_Unit__c = customerUnit.Id, Sales_Booking__c = customerUnit.Sales_Booking__c);
        insert invoice;
        Credit_Memo__c creditMemo = [SELECT Id FROM Credit_Memo__c LIMIT 1];

        creditMemo.Credit_Memo_Number__c = 'CM123';
        creditMemo.Invoice__c = invoice.Id;

        Test.startTest();

        update creditMemo;

        Test.stopTest();

    }
}