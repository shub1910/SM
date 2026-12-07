@isTest
public class CreditMemoTriggerHelperTest {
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
        
        Project__c project = new Project__c(Name='P');
        insert project;
        
        Transaction_Type__c txnType = new Transaction_Type__c(
            Project__c = project.Id,
            AR_Transaction_Type_Name__c = 'CN-TEST',
            Transaction_Category__c = 'Credit Note',
            Oracle_Transaction_Type_Name__c='Transfer from Other Unit CN',
            Transaction_Type_Description__c = project.Name + '-CN-TEST'
        );
        insert txnType;
        
        Sales_Booking__c salesBooking = new Sales_Booking__c();
        insert salesBooking;
        List<Customer_Unit__c> customerUnits = new List<Customer_Unit__c>();
        for (Integer i = 0; i < 2; i++) {
            customerUnits.add(new Customer_Unit__c(Name = 'Test Unit ' + i, Sales_Booking__c = salesBooking.Id,Project__c= project.Id));
        }
        insert customerUnits;
        
        Invoice__c invoice = new Invoice__c();
        invoice.Customer_Unit__c = customerUnits[0].Id;
        invoice.Sales_Booking__c = salesBooking.Id;
        invoice.Transaction_Type_Id__c = txnType.Id;
        invoice.Transaction_Type__c = txnType.Id;
        INSERT invoice;
        Invoice_Item__c invItm = new Invoice_Item__c(Invoice__c = invoice.Id);
        INSERT invItm;

        // Create test Credit_Memo__c records
        Integer i = 0;
        List<Credit_Memo__c> creditMemos = new List<Credit_Memo__c>();
        for (Customer_Unit__c unit : customerUnits) {
            creditMemos.add(new Credit_Memo__c(
                Customer_Unit__c = unit.Id,
                Synch_Credit_Memo_to_Oracle__c = false,
                Credit_Memo_Type__c = 'Fund Transfer',
                GL_Date__c = System.today(),
                Applied_Amount_Number__c = 0,
                Invoice__c = invoice.Id
            ));
        }
        insert creditMemos;
        Credit_Memo__c cm = new Credit_Memo__c(
                    //Customer_Unit__c = customerUnits[0].Id,
                    Synch_Credit_Memo_to_Oracle__c = false,
                    Credit_Memo_Type__c = 'Fund Transfer',
                    GL_Date__c = System.today(),
                    Applied_Amount_Number__c = 0,
                    Invoice__c = invoice.Id
                );
        INSERT cm;
        
    }
    @isTest
    static void testBeforeInsertEvent() {
        List<Credit_Memo__c> newMemos = [SELECT Id, RecordType.Name, Customer_Unit__c, Credit_Memo_Type__c, Transaction_Type__c, Invoice__c, Transaction_Type1__c, Debit_Memo__c, GL_Date__c, Synch_Credit_Memo_to_Oracle__c, Credit_Memo__c.Sales_Booking__c FROM Credit_Memo__c WHERE Invoice__c = null];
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
        List<Credit_Memo__c> newMemos = [SELECT Id, RecordType.Name, Invoice__c,Credit_Memo_Type__c,Applied_Amount_Number__c,GL_Date__c, Unapplied_Amount__c, Customer_Unit__c, Credit_Memo_Number__c, Synch_Credit_Memo_to_Oracle__c FROM Credit_Memo__c];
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
        Credit_Memo__c creditMemo = [SELECT Id, RecordType.Name, Customer_Unit__c FROM Credit_Memo__c LIMIT 1];
        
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
    static void testGenerateQrCodes() {
        Customer_Unit__c customerUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Invoice__c invoice = new Invoice__c(Customer_Unit__c = customerUnit.Id);
        insert invoice;
        Credit_Memo__c creditMemo = [SELECT Id FROM Credit_Memo__c LIMIT 1];
        
        creditMemo.Credit_Memo_Number__c = 'CM123';
        creditMemo.Invoice__c = invoice.Id;
        
        Test.startTest();
        
        update creditMemo;
        
        Test.stopTest();
        
    }
    @isTest
    static void updateCreditMemoTransactionType() {
        Customer_Unit__c customerUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Invoice__c invoice = new Invoice__c(Customer_Unit__c = customerUnit.Id);
        insert invoice;
        Credit_Memo__c creditMemo = [SELECT Id FROM Credit_Memo__c Where Customer_Unit__c = null LIMIT 1];
        creditMemo.Credit_Memo_Number__c = 'CM123';
        creditMemo.Invoice__c = invoice.Id;
        
        Test.startTest();
        
        update creditMemo;
        
        Test.stopTest();
        
    }
        @isTest
    static void testUpdateValueDateFT() {
        Credit_Memo__c relatedCM = new Credit_Memo__c(Credit_Amount_Number__c = 400, GL_Date__c = Date.today().addDays(-1), Value_Date__c = Date.today().addDays(-1));
        insert relatedCM;

        Receipt__c rec = new Receipt__c(Receipt_Amount_Number__c = 1000, GL_Date__c = Date.today(), Receipt_Date__c = Date.today());
        insert rec;

        List<Map<String, Object>> jsonList = new List<Map<String, Object>>();
        jsonList.add(new Map<String, Object>{'CreditMemoId' => relatedCM.Id});
        jsonList.add(new Map<String, Object>{'Id' => rec.Id});

        Case cse = new Case(JSON_Data__c = JSON.serialize(jsonList));
        insert cse;
        
        Credit_Memo__c cm = new Credit_Memo__c(Case__c = cse.Id, Credit_Memo_Type__c = 'Fund Transfer');
        insert cm;

        Credit_Memo__c updated = [SELECT Value_Date__c FROM Credit_Memo__c WHERE Id = :cm.Id];
        System.assertEquals(Date.today(), updated.Value_Date__c);
    }

    @isTest
    static void testUpdateValueDateFTFirstRecord() {
        Credit_Memo__c relatedCM = new Credit_Memo__c(Credit_Amount_Number__c = 4000, GL_Date__c = Date.today().addDays(-1), Value_Date__c = Date.today().addDays(-1));
        insert relatedCM;

        Receipt__c rec = new Receipt__c(Receipt_Amount_Number__c = 100, GL_Date__c = Date.today(), Receipt_Date__c = Date.today());
        insert rec;

        List<Map<String, Object>> jsonList = new List<Map<String, Object>>();
        jsonList.add(new Map<String, Object>{'CreditMemoId' => relatedCM.Id});
        jsonList.add(new Map<String, Object>{'Id' => rec.Id});

        Case cse = new Case(JSON_Data__c = JSON.serialize(jsonList));
        insert cse;
        
        Credit_Memo__c cm = new Credit_Memo__c(Case__c = cse.Id, Credit_Memo_Type__c = 'Fund Transfer');
        insert cm;

        Credit_Memo__c updated = [SELECT Value_Date__c FROM Credit_Memo__c WHERE Id = :cm.Id];
        System.assertEquals(Date.today(), updated.Value_Date__c,
            'The latest Value Date must be retained even when its amount is below 500.');
    }
    
    private static List<Transaction_Type__c> parkingCreditTransactions(Id projectId, String category) {
        List<Transaction_Type__c> txns = new List<Transaction_Type__c>{
            new Transaction_Type__c(
                Project__c = projectId, Transaction_Category__c = category,
                Oracle_Transaction_Type_Name__c = 'Car Park Invoice',
                SF_Transaction_Type_Name__c = 'Car Park Invoice',
                AR_Transaction_Type_Name__c = '11010-CN-CPI',
                Transaction_Type_Description__c = '11001-CN-Car Park Invoice'
            ),
            new Transaction_Type__c(
                Project__c = projectId, Transaction_Category__c = category,
                Oracle_Transaction_Type_Name__c = 'Oqood Invoice',
                SF_Transaction_Type_Name__c = 'Oqood Invoice',
                AR_Transaction_Type_Name__c = '11010-CN-OI',
                Transaction_Type_Description__c = '11010-CN-Oqood Invoice'
            )
        };
        insert txns;
        return txns;
    }

    private static Credit_Memo__c newParkingCM(Id unitId) {
        return new Credit_Memo__c(
            Customer_Unit__c = unitId, Credit_Memo_Type__c = 'Car Park Invoice',
            Currency__c = 'AED', GL_Date__c = Date.today(), Credit_Memo_Date__c = Date.today(),
            RecordTypeId = Schema.SObjectType.Credit_Memo__c.getRecordTypeInfosByName().get('Adjustable').getRecordTypeId()
        );
    }

    private static List<Credit_Memo_Item__c> parkingCMItems(Id cmId) {
        return new List<Credit_Memo_Item__c>{
            new Credit_Memo_Item__c(Credit_Memo__c = cmId, Item_Type__c = 'Car Park Invoice Revenue', Amount__c = 30000, VAT__c = 5),
            new Credit_Memo_Item__c(Credit_Memo__c = cmId, Item_Type__c = 'Car Park Invoice Payable', Amount__c = 1200, VAT__c = 0)
        };
    }

    private static void assertParkingCMMapping(Id cmId, List<Transaction_Type__c> txns) {
        Credit_Memo__c cm = [SELECT Transaction_Type__c, Transaction_Type_2__c FROM Credit_Memo__c WHERE Id = :cmId];
        System.assertEquals(txns[0].Id, cm.Transaction_Type__c, 'Car Park Credit Note must be primary.');
        System.assertEquals(txns[1].Id, cm.Transaction_Type_2__c, 'Oqood Credit Note must be secondary.');
        List<Credit_Memo_Item__c> items = [SELECT Item_Type__c, Transaction_Type__c, Amount__c, VAT__c
                                        FROM Credit_Memo_Item__c WHERE Credit_Memo__c = :cmId];
        System.assertEquals(2, items.size());
        for (Credit_Memo_Item__c item : items) {
            Boolean revenue = item.Item_Type__c == 'Car Park Invoice Revenue';
            System.assertEquals(revenue ? 'Car Park Invoice Revenue' : 'Car Park Invoice Payable', item.Item_Type__c);
            System.assertEquals(revenue ? txns[0].Id : txns[1].Id, item.Transaction_Type__c);
            System.assertEquals(revenue ? 30000 : 1200, item.Amount__c);
            System.assertEquals(revenue ? 5 : 0, item.VAT__c);
        }
    }

    @isTest
    static void testParkingCreditNoteMappingsAcrossProjects() {
        Customer_Unit__c unit = [SELECT Id, Project__c, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        List<Transaction_Type__c> firstTxns = parkingCreditTransactions(unit.Project__c, 'Credit Note');
        parkingCreditTransactions(unit.Project__c, 'Invoice');
        Project__c otherProject = new Project__c(Name = 'Other CM Parking Project');
        insert otherProject;
        Customer_Unit__c otherUnit = new Customer_Unit__c(Project__c = otherProject.Id, Sales_Booking__c = unit.Sales_Booking__c);
        insert otherUnit;
        List<Transaction_Type__c> otherTxns = parkingCreditTransactions(otherProject.Id, 'Credit Note');
        List<Credit_Memo__c> cms = new List<Credit_Memo__c>{newParkingCM(unit.Id), newParkingCM(otherUnit.Id)};
        insert cms;
        List<Credit_Memo_Item__c> items = parkingCMItems(cms[0].Id);
        items.addAll(parkingCMItems(cms[1].Id));
        insert items;

        Test.startTest();
        CreditMemoTriggerHelper.populateTransactionTypeOnCMItems(new Map<Id, Credit_Memo_Item__c>(items).keySet());
        CreditMemoTriggerHelper.populateCMHeaderFromItems(new Map<Id, Credit_Memo__c>(cms).keySet());
        Test.stopTest();

        assertParkingCMMapping(cms[0].Id, firstTxns);
        assertParkingCMMapping(cms[1].Id, otherTxns);
    }

    @isTest
    static void testParkingWithoutCreditNoteConfigurationStaysUnlinked() {
        Customer_Unit__c unit = [SELECT Id, Project__c FROM Customer_Unit__c LIMIT 1];
        parkingCreditTransactions(unit.Project__c, 'Invoice');
        Credit_Memo__c cm = newParkingCM(unit.Id);
        insert cm;
        List<Credit_Memo_Item__c> items = parkingCMItems(cm.Id);
        insert items;

        Test.startTest();
        CreditMemoTriggerHelper.populateTransactionTypeOnCMItems(new Map<Id, Credit_Memo_Item__c>(items).keySet());
        CreditMemoTriggerHelper.populateCMHeaderFromItems(new Set<Id>{cm.Id});
        Test.stopTest();

        for (Credit_Memo_Item__c item : [SELECT Transaction_Type__c FROM Credit_Memo_Item__c WHERE Credit_Memo__c = :cm.Id]) {
            System.assertEquals(null, item.Transaction_Type__c, 'Invoice-category transactions must not link to CM Items.');
        }
        cm = [SELECT Transaction_Type__c, Transaction_Type_2__c FROM Credit_Memo__c WHERE Id = :cm.Id];
        System.assertEquals(null, cm.Transaction_Type__c);
        System.assertEquals(null, cm.Transaction_Type_2__c);
    }

    @isTest
    static void testParkingPayableAloneDoesNotReplacePrimaryTransaction() {
        Customer_Unit__c unit = [SELECT Id, Project__c FROM Customer_Unit__c LIMIT 1];
        List<Transaction_Type__c> txns = parkingCreditTransactions(unit.Project__c, 'Credit Note');
        Credit_Memo__c cm = newParkingCM(unit.Id);
        cm.Transaction_Type__c = txns[0].Id;
        insert cm;
        Credit_Memo_Item__c item = parkingCMItems(cm.Id)[1];
        insert item;

        Test.startTest();
        CreditMemoTriggerHelper.populateTransactionTypeOnCMItems(new Set<Id>{item.Id});
        CreditMemoTriggerHelper.populateCMHeaderFromItems(new Set<Id>{cm.Id});
        Test.stopTest();

        cm = [SELECT Transaction_Type__c, Transaction_Type_2__c FROM Credit_Memo__c WHERE Id = :cm.Id];
        System.assertEquals(txns[0].Id, cm.Transaction_Type__c);
        System.assertEquals(txns[1].Id, cm.Transaction_Type_2__c);
    }

    @isTest
    static void testParkingInvoiceCancellationMapsCreditNoteItemsAndHeader() {
        Customer_Unit__c unit = [SELECT Id, Project__c, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        List<Transaction_Type__c> txns = parkingCreditTransactions(unit.Project__c, 'Credit Note');
        Invoice__c invoice = new Invoice__c(
            Customer_Unit__c = unit.Id, Sales_Booking__c = unit.Sales_Booking__c,
            Currency__c = 'AED', Invoice_Category__c = 'Actual', Invoice_Item_type__c = 'Car Park Invoice',
            GL_Date__c = Date.today(), Billing_Date__c = Date.today(), Invoice_Due_Date__c = Date.today()
        );
        insert invoice;
        insert new List<Invoice_Item__c>{
            new Invoice_Item__c(Invoice__c = invoice.Id, Item_Type__c = 'Car Park Invoice Revenue', Due_Amount_Number__c = 30000, VAT__c = 5),
            new Invoice_Item__c(Invoice__c = invoice.Id, Item_Type__c = 'Car Park Invoice Payable', Due_Amount_Number__c = 1200, VAT__c = 0)
        };

        Test.startTest();
        InvoiceCancellationController.Result result = InvoiceCancellationController.cancelInvoice(invoice.Id);
        Test.stopTest();

        System.assertEquals('success', result.responseMsg, result.IdOrErrorMsg);
        List<Credit_Memo__c> cms = [SELECT Id FROM Credit_Memo__c WHERE Invoice__c = :invoice.Id];
        System.assertEquals(1, cms.size());
        assertParkingCMMapping(cms[0].Id, txns);
    }

    @isTest
	static void testPopulateTransactionTypeMethods() {

    Account acc = new Account(Name = 'Test Account');
    insert acc;

    Project__c proj = new Project__c(
        Name = 'Test Project',
        Project_Code__c = 'P001'
    );
    insert proj;

    Sales_Booking__c sb = new Sales_Booking__c(
        Account__c = acc.Id,
        Project__c = proj.Id
    );
    insert sb;

    Customer_Unit__c cu = new Customer_Unit__c(
        Account__c = acc.Id,
        Sales_Booking__c = sb.Id,
        Project__c = proj.Id
    );
    insert cu;

    Transaction_Type__c revenueTxn = new Transaction_Type__c(
        Project__c = proj.Id,
        Oracle_Transaction_Type_Name__c = 'Discount',
        Transaction_Category__c = 'Credit Note',
        Transaction_Type_Description__c = 'Revenue Discount'
    );
    insert revenueTxn;

    Id applicableRT = Schema.SObjectType.Credit_Memo__c
        .getRecordTypeInfosByName()
        .get('Applicable')
        .getRecordTypeId();

    Credit_Memo__c cm = new Credit_Memo__c(
        Customer_Unit__c = cu.Id,
        RecordTypeId = applicableRT,
        Credit_Memo_Type__c = 'Discount',
        Credit_Memo_Date__c = Date.today(),
        GL_Date__c = Date.today()
    );
    insert cm;

    Credit_Memo_Item__c cmi = new Credit_Memo_Item__c(
        Credit_Memo__c = cm.Id,
        Item_Type__c = 'Revenue'
    );
    insert cmi;

    Test.startTest();

    CreditMemoTriggerHelper.populateTransactionTypeOnCMItems(
        new Set<Id>{cmi.Id}
    );

    CreditMemoTriggerHelper.populateCMHeaderFromItems(
        new Set<Id>{cm.Id}
    );

    Test.stopTest();

    cmi = [
        SELECT Id, Transaction_Type__c
        FROM Credit_Memo_Item__c
        WHERE Id = :cmi.Id
    ];

    System.assertEquals(
        revenueTxn.Id,
        cmi.Transaction_Type__c
    );

    cm = [
        SELECT Id, Transaction_Type__c, Transaction_Type_2__c
        FROM Credit_Memo__c
        WHERE Id = :cm.Id
    ];

    System.assertEquals(
        revenueTxn.Id,
        cm.Transaction_Type__c
    );
}
}
