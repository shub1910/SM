@IsTest
private class EInvoiceValidationBatchTest {
    @TestSetup
    static void setupData() {
        insert new GL_Period_Master__c(
            Name = 'E-Invoice Batch Test GL Period',
            Module__c = 'GL',
            Status__c = 'Open',
            PeriodStartDate__c = Date.today().addDays(-2),
            PeriodEndDate__c = Date.today().addDays(2)
        );
        Account account = TestDataFactoryClass.CreateAccountRecord(0, false)[0];
        account.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('Business_Account').getRecordTypeId();
        insert account;

        Project__c project = TestDataFactoryClass.createProjectRecord(0, true)[0];
        Sales_Booking__c booking = TestDataFactoryClass.createSalesBookingRecord(null, account.Id, project.Id, 0, true)[0];
        Customer_Unit__c unit = TestDataFactoryClass.createUnitRecord(account.Id, project.Id, null, null, booking.Id, 0, true)[0];

        List<Invoice__c> invoices = TestDataFactoryClass.createInvoices(unit.Id, booking.Id, 4, false);
        for (Integer i = 0; i < invoices.size(); i++) {
            invoices[i].Invoice_Category__c = 'Actual';
            invoices[i].Validated__c = false;
            invoices[i].Validated_For_E_Invoicing__c = (i == 3);
        }
        insert invoices;

        List<Credit_Memo__c> creditMemos = TestDataFactoryClass.createCreditMemo(unit.Id, 3, false);
        for (Integer i = 0; i < creditMemos.size(); i++) {
            creditMemos[i].Invoice__c = invoices[i].Id;
            creditMemos[i].Validated_For_E_Invoicing__c = false;
        }
        insert creditMemos;
    }

    private static List<Invoice__c> pendingInvoices() {
        return [SELECT Id, Customer_Unit__c FROM Invoice__c
                WHERE Validated_For_E_Invoicing__c = false ORDER BY Id];
    }

    private static void assertJobCompleted(Id jobId) {
        AsyncApexJob job = [SELECT Status, NumberOfErrors FROM AsyncApexJob WHERE Id = :jobId];
        System.assertEquals('Completed', job.Status, 'The validation batch should complete.');
        System.assertEquals(0, job.NumberOfErrors, 'The validation batch should have no failed chunks.');
    }

    @IsTest
    static void invoiceBatchValidatesSelectionAndPreservesOtherRecords() {
        List<Invoice__c> pending = pendingInvoices();
        Set<Id> selectedIds = new Set<Id>{pending[0].Id, pending[1].Id};

        Test.startTest();
        Id jobId = Database.executeBatch(new EInvoiceValidationBatch('Invoice', selectedIds), 200);
        System.assertEquals(0, [SELECT COUNT() FROM Invoice__c
                               WHERE Id IN :selectedIds AND Validated_For_E_Invoicing__c = true],
                            'Queueing the batch must not synchronously validate records.');
        Test.stopTest();

        assertJobCompleted(jobId);
        for (Invoice__c invoice : [SELECT Validated__c, Validated_For_E_Invoicing__c
                                  FROM Invoice__c WHERE Id IN :selectedIds]) {
            System.assertEquals(true, invoice.Validated_For_E_Invoicing__c);
            System.assertEquals(false, invoice.Validated__c, 'Preserve the legacy validation flag.');
        }
        System.assertEquals(false, [SELECT Validated_For_E_Invoicing__c FROM Invoice__c
                                    WHERE Id = :pending[2].Id].Validated_For_E_Invoicing__c,
                            'The unselected Invoice must stay pending.');
        System.assertEquals(0, [SELECT COUNT() FROM Credit_Memo__c WHERE Validated_For_E_Invoicing__c = true],
                            'Invoice validation must not validate Credit Memos.');
    }

    @IsTest
    static void creditMemoBatchValidatesSelectionWithoutChangingInvoices() {
        List<Credit_Memo__c> creditMemos = [SELECT Id, Invoice__c FROM Credit_Memo__c ORDER BY Id];
        Set<Id> selectedIds = new Set<Id>{creditMemos[0].Id, creditMemos[1].Id};
        Set<Id> invoiceIds = new Set<Id>{creditMemos[0].Invoice__c, creditMemos[1].Invoice__c};
        List<Invoice__c> linkedInvoices = [SELECT Id FROM Invoice__c WHERE Id IN :invoiceIds];
        for (Invoice__c invoice : linkedInvoices) {
            invoice.Invoice_Category__c = 'Proforma';
        }
        update linkedInvoices;

        Test.startTest();
        Id jobId = Database.executeBatch(new EInvoiceValidationBatch('Credit Memo', selectedIds), 200);
        Test.stopTest();

        assertJobCompleted(jobId);
        System.assertEquals(2, [SELECT COUNT() FROM Credit_Memo__c
                               WHERE Id IN :selectedIds AND Validated_For_E_Invoicing__c = true]);
        System.assertEquals(false, [SELECT Validated_For_E_Invoicing__c FROM Credit_Memo__c
                                    WHERE Id = :creditMemos[2].Id].Validated_For_E_Invoicing__c,
                            'The unselected CM must stay pending.');
        for (Invoice__c invoice : [SELECT Validated__c, Validated_For_E_Invoicing__c
                                  FROM Invoice__c WHERE Id IN :invoiceIds]) {
            System.assertEquals(false, invoice.Validated_For_E_Invoicing__c, 'Linked Invoices must stay pending.');
            System.assertEquals(false, invoice.Validated__c);
        }
    }

    @IsTest
    static void proformaInvoicesAreExcludedByStart() {
        List<Invoice__c> pending = pendingInvoices();
        Set<Id> selectedIds = new Map<Id, Invoice__c>(pending).keySet();
        update new Invoice__c(Id = pending[0].Id, Invoice_Category__c = 'Proforma');

        Test.startTest();
        Id jobId = Database.executeBatch(new EInvoiceValidationBatch('Invoice', selectedIds), 200);
        Test.stopTest();

        assertJobCompleted(jobId);
        System.assertEquals(2, [SELECT COUNT() FROM Invoice__c
                               WHERE Id IN :selectedIds AND Validated_For_E_Invoicing__c = true]);
        System.assertEquals(false, [SELECT Validated_For_E_Invoicing__c FROM Invoice__c
                                    WHERE Id = :pending[0].Id].Validated_For_E_Invoicing__c,
                            'The selected Proforma Invoice must not be validated.');
    }

    @IsTest
    static void executeSkipsInvoiceChangedToProformaAfterSelection() {
        Invoice__c pending = pendingInvoices()[0];
        EInvoiceValidationBatch batch = new EInvoiceValidationBatch('Invoice', new Set<Id>{pending.Id});
        update new Invoice__c(Id = pending.Id, Invoice_Category__c = 'Proforma');

        Test.startTest();
        batch.execute(null, new List<SObject>{new Invoice__c(Id = pending.Id)});
        Test.stopTest();

        System.assertEquals(0, batch.successCount);
        System.assertEquals(0, batch.failureCount);
        System.assertEquals(false, [SELECT Validated_For_E_Invoicing__c FROM Invoice__c
                                    WHERE Id = :pending.Id].Validated_For_E_Invoicing__c,
                            'Each chunk must recheck the Invoice category.');
    }

    @IsTest
    static void alreadyValidatedInvoiceIsExcludedByStart() {
        Invoice__c validated = [SELECT Id, LastModifiedDate FROM Invoice__c
                                WHERE Validated_For_E_Invoicing__c = true LIMIT 1];

        Test.startTest();
        Id jobId = Database.executeBatch(new EInvoiceValidationBatch('Invoice', new Set<Id>{validated.Id}), 200);
        Test.stopTest();

        assertJobCompleted(jobId);
        System.assertEquals(validated.LastModifiedDate,
                            [SELECT LastModifiedDate FROM Invoice__c WHERE Id = :validated.Id].LastModifiedDate,
                            'An already validated record should not be updated again.');
        System.assertEquals(3, pendingInvoices().size(), 'Other pending Invoices must remain untouched.');
    }

    @IsTest
    static void emptySelectionCompletesWithoutUpdates() {
        Test.startTest();
        Id jobId = Database.executeBatch(new EInvoiceValidationBatch('Invoice', new Set<Id>()), 200);
        Test.stopTest();

        assertJobCompleted(jobId);
        System.assertEquals(3, pendingInvoices().size());
        System.assertEquals(0, [SELECT COUNT() FROM Credit_Memo__c WHERE Validated_For_E_Invoicing__c = true]);
    }

    @IsTest
    static void executeSkipsRecordValidatedAfterSelection() {
        Invoice__c pending = pendingInvoices()[0];
        EInvoiceValidationBatch batch = new EInvoiceValidationBatch('Invoice', new Set<Id>{pending.Id});
        update new Invoice__c(Id = pending.Id, Validated_For_E_Invoicing__c = true);

        Test.startTest();
        batch.execute(null, new List<SObject>{new Invoice__c(Id = pending.Id)});
        batch.execute(null, new List<SObject>());
        batch.finish(null);
        Test.stopTest();

        System.assertEquals(0, batch.successCount, 'Rechecking the chunk must skip the already validated record.');
        System.assertEquals(0, batch.failureCount, 'Skipped records are not failures.');
        System.assertEquals(0, batch.errors.size());
    }

    @IsTest
    static void ineligibleInvoicesAreExcludedByStart() {
        List<Invoice__c> pending = pendingInvoices();
        Set<Id> selectedIds = new Map<Id, Invoice__c>(pending).keySet();
        // Eligibility is a formula based on the Customer Unit's Business Account.
        update new Customer_Unit__c(Id = pending[0].Customer_Unit__c, Account__c = null);
        System.assertEquals(0, [SELECT COUNT() FROM Invoice__c
                               WHERE Id IN :selectedIds AND Is_Eligible_For_E_Invoicing__c = true]);

        Test.startTest();
        Id jobId = Database.executeBatch(new EInvoiceValidationBatch('Invoice', selectedIds), 200);
        Test.stopTest();

        assertJobCompleted(jobId);
        System.assertEquals(0, [SELECT COUNT() FROM Invoice__c
                               WHERE Id IN :selectedIds AND Validated_For_E_Invoicing__c = true],
                            'Selected records that are no longer eligible must be skipped.');
    }

    @IsTest
    static void directChunksAccumulateSuccessfulUpdates() {
        List<Invoice__c> pending = pendingInvoices();
        Set<Id> selectedIds = new Set<Id>{pending[0].Id, pending[1].Id};
        EInvoiceValidationBatch batch = new EInvoiceValidationBatch('Invoice', selectedIds);

        Test.startTest();
        batch.execute(null, new List<SObject>{new Invoice__c(Id = pending[0].Id)});
        batch.execute(null, new List<SObject>{new Invoice__c(Id = pending[1].Id)});
        batch.finish(null);
        Test.stopTest();

        System.assertEquals(2, batch.successCount, 'The instance should accumulate results across execute calls.');
        System.assertEquals(0, batch.failureCount);
        System.assertEquals(0, batch.errors.size());
        System.assertEquals(2, [SELECT COUNT() FROM Invoice__c
                               WHERE Id IN :selectedIds AND Validated_For_E_Invoicing__c = true]);
        System.assertEquals(false, [SELECT Validated_For_E_Invoicing__c FROM Invoice__c
                                    WHERE Id = :pending[2].Id].Validated_For_E_Invoicing__c);
    }
}
