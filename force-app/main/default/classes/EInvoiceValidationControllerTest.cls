@isTest
private class EInvoiceValidationControllerTest {

    @testSetup
    static void setupTestData() {
        insert new GL_Period_Master__c(
            Name = 'E-Invoice Test GL Period',
            Module__c = 'GL',
            Status__c = 'Open',
            PeriodStartDate__c = Date.today().addDays(-2),
            PeriodEndDate__c = Date.today().addDays(2)
        );
        // Is_Eligible_For_E_Invoicing__c is a formula:
        // IF(Customer_Unit__r.Account__r.RecordType.Name = 'Business Account', true, false)
        Account account = TestDataFactoryClass.CreateAccountRecord(0, false)[0];
        account.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Business_Account').getRecordTypeId();
        insert account;
        Project__c project = TestDataFactoryClass.createProjectRecord(0, true)[0];
        Sales_Booking__c salesBooking = TestDataFactoryClass.createSalesBookingRecord(null, account.Id, project.Id, 0, true)[0];
        Customer_Unit__c customerUnit = TestDataFactoryClass.createUnitRecord(account.Id, project.Id, null, null, salesBooking.Id, 0, true)[0];

        // The second invoice is E-Invoice validated even though its legacy flag is false.
        List<Invoice__c> invoices = TestDataFactoryClass.createInvoices(customerUnit.Id, salesBooking.Id, 2, false);
        invoices[0].Validated__c = false;
        invoices[0].Invoice_Category__c = 'Actual';
        invoices[0].Validated_For_E_Invoicing__c = false;
        invoices[1].Validated__c = false;
        invoices[1].Invoice_Category__c = 'Actual';
        invoices[1].Validated_For_E_Invoicing__c = true;

        // [2] not eligible: Customer Unit's account has a record type other than Business Account
        // (only created when another active record type exists in the org)
        Id otherRecordTypeId = null;
        for (Schema.RecordTypeInfo info : Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().values()) {
            if (info.isAvailable() && !info.isMaster() && info.getDeveloperName() != 'Business_Account') {
                otherRecordTypeId = info.getRecordTypeId();
                break;
            }
        }
        Account otherAccount;
        if (otherRecordTypeId != null) {
            otherAccount = TestDataFactoryClass.CreateAccountRecord(0, false)[0];
            otherAccount.RecordTypeId = otherRecordTypeId;
            try {
                insert otherAccount;
            } catch (DmlException e) {
                // e.g. a Person Account record type, where Name cannot be set: skip the non-eligible invoice
                otherAccount = null;
            }
        }
        if (otherAccount != null && otherAccount.Id != null) {
            Customer_Unit__c otherUnit = TestDataFactoryClass.createUnitRecord(otherAccount.Id, project.Id, null, null, salesBooking.Id, 0, true)[0];
            Invoice__c notEligible = TestDataFactoryClass.createInvoices(otherUnit.Id, salesBooking.Id, 1, false)[0];
            notEligible.Validated__c = false;
            notEligible.Invoice_Category__c = 'Actual';
            notEligible.Validated_For_E_Invoicing__c = false;
            invoices.add(notEligible);
        }
        insert invoices;

        List<Credit_Memo__c> creditMemos = new List<Credit_Memo__c>();
        for (Integer i = 0; i < invoices.size(); i++) {
            Credit_Memo__c creditMemo = TestDataFactoryClass.createCreditMemo(invoices[i].Customer_Unit__c, 1, false)[0];
            creditMemo.Invoice__c = invoices[i].Id;
            creditMemo.Validated_For_E_Invoicing__c = (i == 1);
            creditMemos.add(creditMemo);
        }
        insert creditMemos;
    }

    @isTest
    static void invoicePagesReturnAmountsAndDescriptions() {
        List<Invoice__c> listed = EInvoiceValidationController.getEligibleInvoices(0, 50);
        System.assertEquals(1, listed.size());
        Invoice__c stored = [SELECT Due_Amount__c, VAT_Amount__c, Due_Amount_Inclusive_VAT__c,
                            Invoice_Item_type__c, Invoice_Description__c FROM Invoice__c WHERE Id = :listed[0].Id];
        System.assertEquals(stored.Due_Amount__c, listed[0].Due_Amount__c);
        System.assertEquals(stored.VAT_Amount__c, listed[0].VAT_Amount__c);
        System.assertEquals(stored.Due_Amount_Inclusive_VAT__c, listed[0].Due_Amount_Inclusive_VAT__c);
        System.assertEquals(stored.Invoice_Item_type__c, listed[0].Invoice_Item_type__c);
        System.assertEquals(stored.Invoice_Description__c, listed[0].Invoice_Description__c);
        System.assertEquals(1, EInvoiceValidationController.getPendingCount('Invoice'));
    }

    @isTest
    static void creditMemoPagesReturnAmountsAndInvoiceLink() {
        List<Credit_Memo__c> listed = EInvoiceValidationController.getEligibleCreditMemos(0, 50);
        System.assertEquals(1, listed.size());
        Credit_Memo__c stored = [SELECT Credit_Amount_Number__c, VAT_Amount__c, Credit_Amount_inclusive_vat__c,
                                Credit_Memo_Type__c FROM Credit_Memo__c WHERE Id = :listed[0].Id];
        System.assertNotEquals(null, listed[0].Invoice__r.Name);
        System.assertEquals(stored.Credit_Amount_Number__c, listed[0].Credit_Amount_Number__c);
        System.assertEquals(stored.VAT_Amount__c, listed[0].VAT_Amount__c);
        System.assertEquals(stored.Credit_Amount_inclusive_vat__c, listed[0].Credit_Amount_inclusive_vat__c);
        System.assertEquals(stored.Credit_Memo_Type__c, listed[0].Credit_Memo_Type__c);
        System.assertEquals(1, EInvoiceValidationController.getPendingCount('Credit Memo'));
    }

    @isTest
    static void invoicePaginationAndSelectAllIncludeUnloadedRecords() {
        Invoice__c existing = EInvoiceValidationController.getEligibleInvoices(0, 1)[0];
        Invoice__c source = [SELECT Customer_Unit__c, Sales_Booking__c FROM Invoice__c WHERE Id = :existing.Id];
        List<Invoice__c> additional = TestDataFactoryClass.createInvoices(source.Customer_Unit__c, source.Sales_Booking__c, 50, false);
        for (Invoice__c invoice : additional) {
            invoice.Invoice_Category__c = 'Actual';
            invoice.Validated_For_E_Invoicing__c = false;
        }
        insert additional;

        List<Invoice__c> first = EInvoiceValidationController.getEligibleInvoices(0, 1);
        List<Invoice__c> second = EInvoiceValidationController.getEligibleInvoices(50, 1);
        System.assertEquals(50, first.size(), 'Backend page size stays 50 regardless of the supplied parameter.');
        System.assertEquals(1, second.size());
        System.assert(!new Map<Id, Invoice__c>(first).containsKey(second[0].Id));
        List<Id> allIds = EInvoiceValidationController.getAllSelectableRecordIds('Invoice');
        System.assertEquals(51, allIds.size());
        System.assert(allIds.contains(first[0].Id) && allIds.contains(second[0].Id));
        System.assertEquals(51, EInvoiceValidationController.getPendingCount('Invoice'));
        System.assertEquals(0, EInvoiceValidationController.getEligibleInvoices(51, 1).size());
    }

    @isTest
    static void creditMemoFixedPageSizeAndSelectAllUsePendingRecords() {
        Credit_Memo__c pending = EInvoiceValidationController.getEligibleCreditMemos(0, 1)[0];
        Credit_Memo__c source = [SELECT Customer_Unit__c FROM Credit_Memo__c WHERE Id = :pending.Id];
        List<Credit_Memo__c> additional = TestDataFactoryClass.createCreditMemo(source.Customer_Unit__c, 2, false);
        for (Credit_Memo__c creditMemo : additional) {
            creditMemo.Validated_For_E_Invoicing__c = false;
        }
        insert additional;
        List<Credit_Memo__c> first = EInvoiceValidationController.getEligibleCreditMemos(0, 1);
        List<Credit_Memo__c> second = EInvoiceValidationController.getEligibleCreditMemos(2, 1);
        System.assertEquals(3, first.size(), 'A supplied page size of 1 must not reduce the fixed limit of 50.');
        System.assertEquals(1, second.size());
        System.assertEquals(first[2].Id, second[0].Id, 'Offset must still skip the requested number of records.');
        System.assertEquals(3, EInvoiceValidationController.getAllSelectableRecordIds('Credit Memo').size());
        System.assertEquals(3, EInvoiceValidationController.getPendingCount('Credit Memo'));
        System.assertEquals(0, EInvoiceValidationController.getEligibleCreditMemos(50, 1).size());
    }

    @isTest
    static void invoiceCategoryFilterDoesNotApplyToCreditMemos() {
        Invoice__c actual = EInvoiceValidationController.getEligibleInvoices(0, 50)[0];
        Invoice__c source = [SELECT Customer_Unit__c, Sales_Booking__c FROM Invoice__c WHERE Id = :actual.Id];
        Invoice__c proforma = TestDataFactoryClass.createInvoices(source.Customer_Unit__c, source.Sales_Booking__c, 1, false)[0];
        proforma.Invoice_Category__c = 'Proforma';
        proforma.Validated_For_E_Invoicing__c = false;
        insert proforma;

        Credit_Memo__c creditMemo = TestDataFactoryClass.createCreditMemo(source.Customer_Unit__c, 1, false)[0];
        creditMemo.Invoice__c = proforma.Id;
        creditMemo.Validated_For_E_Invoicing__c = false;
        insert creditMemo;

        Test.startTest();
        List<Invoice__c> invoices = EInvoiceValidationController.getEligibleInvoices(0, 50);
        List<Id> invoiceIds = EInvoiceValidationController.getAllSelectableRecordIds('Invoice');
        Integer invoiceCount = EInvoiceValidationController.getPendingCount('Invoice');
        List<Credit_Memo__c> creditMemos = EInvoiceValidationController.getEligibleCreditMemos(0, 50);
        List<Id> creditMemoIds = EInvoiceValidationController.getAllSelectableRecordIds('Credit Memo');
        Integer creditMemoCount = EInvoiceValidationController.getPendingCount('Credit Memo');
        Test.stopTest();

        System.assertEquals(1, invoices.size());
        System.assertEquals(actual.Id, invoices[0].Id);
        System.assertEquals('Actual', invoices[0].Invoice_Category__c);
        System.assertEquals(1, invoiceCount);
        System.assertEquals(1, invoiceIds.size());
        System.assertEquals(false, invoiceIds.contains(proforma.Id), 'Select All must exclude Proforma Invoices.');
        System.assertEquals(2, creditMemos.size());
        System.assertEquals(2, creditMemoCount);
        System.assert(new Map<Id, Credit_Memo__c>(creditMemos).containsKey(creditMemo.Id));
        System.assert(creditMemoIds.contains(creditMemo.Id), 'A CM linked to a Proforma Invoice must remain selectable.');
    }

    @isTest
    static void invoiceBatchRunsOnlyAfterQueueAndPreservesOtherFlags() {
        Invoice__c pending = EInvoiceValidationController.getEligibleInvoices(0, 50)[0];
        Test.startTest();
        Id jobId = EInvoiceValidationController.queueValidation('Invoice', new List<Id>{pending.Id, pending.Id, null});
        System.assertEquals(false, [SELECT Validated_For_E_Invoicing__c FROM Invoice__c WHERE Id = :pending.Id].Validated_For_E_Invoicing__c,
                            'Queueing must not synchronously validate the record.');
        Test.stopTest();
        Invoice__c updated = [SELECT Validated__c, Validated_For_E_Invoicing__c FROM Invoice__c WHERE Id = :pending.Id];
        System.assertEquals(true, updated.Validated_For_E_Invoicing__c);
        System.assertEquals(false, updated.Validated__c);
        System.assertEquals(0, EInvoiceValidationController.getPendingCount('Invoice'));
        System.assertEquals(1, EInvoiceValidationController.getPendingCount('Credit Memo'));
        AsyncApexJob job = [SELECT Status, NumberOfErrors FROM AsyncApexJob WHERE Id = :jobId];
        System.assertEquals('Completed', job.Status);
        System.assertEquals(0, job.NumberOfErrors);
    }

    @isTest
    static void creditMemoBatchValidatesOnlySelectedRecords() {
        Credit_Memo__c pending = EInvoiceValidationController.getEligibleCreditMemos(0, 50)[0];
        Credit_Memo__c source = [SELECT Customer_Unit__c FROM Credit_Memo__c WHERE Id = :pending.Id];
        List<Credit_Memo__c> additional = TestDataFactoryClass.createCreditMemo(source.Customer_Unit__c, 2, false);
        for (Credit_Memo__c creditMemo : additional) {
            creditMemo.Validated_For_E_Invoicing__c = false;
        }
        insert additional;
        Test.startTest();
        EInvoiceValidationController.queueValidation('Credit Memo', new List<Id>{pending.Id, additional[0].Id});
        Test.stopTest();
        Set<Id> selected = new Set<Id>{pending.Id, additional[0].Id};
        System.assertEquals(2, [SELECT COUNT() FROM Credit_Memo__c WHERE Id IN :selected AND Validated_For_E_Invoicing__c = true]);
        System.assertEquals(false, [SELECT Validated_For_E_Invoicing__c FROM Credit_Memo__c WHERE Id = :additional[1].Id].Validated_For_E_Invoicing__c);
        System.assertEquals(false, [SELECT Validated_For_E_Invoicing__c FROM Invoice__c WHERE Id = :pending.Invoice__c].Validated_For_E_Invoicing__c);
        System.assertEquals(1, EInvoiceValidationController.getPendingCount('Credit Memo'));
    }

    @isTest
    static void selectAllQueuesAllEligibleInvoices() {
        List<Id> allIds = EInvoiceValidationController.getAllSelectableRecordIds('Invoice');
        Set<Id> everyId = new Map<Id, Invoice__c>([SELECT Id FROM Invoice__c]).keySet();
        Test.startTest();
        EInvoiceValidationController.queueValidation('Invoice', new List<Id>(everyId));
        Test.stopTest();
        System.assertEquals(0, EInvoiceValidationController.getPendingCount('Invoice'));
        System.assertEquals(0, [SELECT COUNT() FROM Invoice__c WHERE Is_Eligible_For_E_Invoicing__c = false AND Validated_For_E_Invoicing__c = true]);
        System.assertEquals(1, allIds.size(), 'Select All must exclude already validated and ineligible records.');
    }

    @isTest
    static void batchRechecksChangedEligibility() {
        Invoice__c pending = EInvoiceValidationController.getEligibleInvoices(0, 50)[0];
        EInvoiceValidationBatch batch = new EInvoiceValidationBatch('Invoice', new Set<Id>{pending.Id});
        update new Invoice__c(Id = pending.Id, Validated_For_E_Invoicing__c = true);
        batch.execute(null, new List<SObject>{new Invoice__c(Id = pending.Id)});
        batch.execute(null, new List<SObject>());
        batch.finish(null);
        System.assertEquals(0, batch.successCount, 'A record validated after selection must be skipped.');
        System.assertEquals(0, batch.failureCount);
    }

    @isTest
    static void invalidTypeIsRejected() {
        Boolean rejected = false;
        try { EInvoiceValidationController.getPendingCount('Invalid'); }
        catch (AuraHandledException e) { rejected = true; }
        System.assert(rejected, 'Invalid Type must be rejected.');
    }

    @isTest
    static void pageDefaultsAndOffsetBoundsAreEnforced() {
        System.assertEquals(1, EInvoiceValidationController.getEligibleInvoices(null, null).size());
        System.assertEquals(1, EInvoiceValidationController.getEligibleCreditMemos(null, 0).size());
        Boolean rejected = false;
        try { EInvoiceValidationController.getEligibleInvoices(2050, 50); }
        catch (AuraHandledException e) { rejected = true; }
        System.assert(rejected, 'Offsets greater than 2,000 must be rejected.');
    }
}
