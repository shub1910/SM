@isTest
private class InvoiceDocumentIdentifierServiceTest {

    private static String yy() {
        return String.valueOf(System.today().year()).right(2);
    }

    private static SObject build(System.Type objectType, String developerId, String unitName, String documentIdentifier) {
        Map<String, Object> fields = new Map<String, Object>();
        if (developerId != null) {
            fields.put('Operating_Unit_Developer_Id__c', developerId);
        }
        if (unitName != null) {
            fields.put('Operating_Unit_Name__c', unitName);
        }
        if (documentIdentifier != null) {
            fields.put('Document_Identifier__c', documentIdentifier);
        }
        return (SObject) JSON.deserialize(JSON.serialize(fields), objectType);
    }

    private static Invoice__c invoice(String developerId, String unitName, String documentIdentifier) {
        return (Invoice__c) build(Invoice__c.class, developerId, unitName, documentIdentifier);
    }

    private static Credit_Memo__c creditMemo(String developerId, String unitName) {
        return (Credit_Memo__c) build(Credit_Memo__c.class, developerId, unitName, null);
    }

    private static Invoice_Sequence_Setting__c setting(String developerId) {
        return Invoice_Sequence_Setting__c.getValues(yy() + '-' + developerId);
    }

    @isTest
    static void invoicesGetIncreasingSequencePerOperatingUnit() {
        List<Invoice__c> invoices = new List<Invoice__c>{
            invoice('9871', 'Unit A', null),
            invoice('9871', 'Unit A', null),
            invoice('9872', 'Unit B', null)
        };

        Test.startTest();
        InvoiceDocumentIdentifierService.populateInvoiceIdentifiers(invoices);
        Test.stopTest();

        System.assertEquals(yy() + '987101', invoices[0].Document_Identifier__c);
        System.assertEquals(yy() + '987102', invoices[1].Document_Identifier__c);
        System.assertEquals(yy() + '987201', invoices[2].Document_Identifier__c);
        System.assertEquals(1, invoices[0].Sequence_Number__c);
        System.assertEquals(2, invoices[1].Sequence_Number__c);
        System.assertEquals(1, invoices[2].Sequence_Number__c);

        System.assertEquals(2, setting('9871').Invoice_Sequence_Number__c);
        System.assertEquals(0, setting('9871').Credit_Memo_Sequence_Number__c);
        System.assertEquals('Unit A', setting('9871').Operating_Unit_Name__c);
        System.assertEquals(1, setting('9872').Invoice_Sequence_Number__c);
    }

    @isTest
    static void secondCallInSameTransactionContinuesTheCounter() {
        List<Invoice__c> firstChunk = new List<Invoice__c>{ invoice('9873', 'Unit C', null) };
        List<Invoice__c> secondChunk = new List<Invoice__c>{ invoice('9873', 'Unit C', null) };

        Test.startTest();
        InvoiceDocumentIdentifierService.populateInvoiceIdentifiers(firstChunk);
        InvoiceDocumentIdentifierService.populateInvoiceIdentifiers(secondChunk);
        Test.stopTest();

        System.assertEquals(yy() + '987301', firstChunk[0].Document_Identifier__c);
        System.assertEquals(yy() + '987302', secondChunk[0].Document_Identifier__c);
        System.assertEquals(2, setting('9873').Invoice_Sequence_Number__c);
    }

    @isTest
    static void existingSettingContinuesCounterAndFillsBlankUnitName() {
        insert new Invoice_Sequence_Setting__c(
            Name = yy() + '-9874',
            Developer_Name__c = yy() + '-9874',
            Year__c = Integer.valueOf(yy()),
            Entity_Id__c = 9874,
            Invoice_Sequence_Number__c = 5
        );
        List<Invoice__c> invoices = new List<Invoice__c>{ invoice('9874', 'Unit D', null) };

        Test.startTest();
        InvoiceDocumentIdentifierService.populateInvoiceIdentifiers(invoices);
        Test.stopTest();

        System.assertEquals(yy() + '987406', invoices[0].Document_Identifier__c);
        System.assertEquals(6, setting('9874').Invoice_Sequence_Number__c);
        System.assertEquals('Unit D', setting('9874').Operating_Unit_Name__c);
        // The credit memo counter was empty on the existing record and defaults to 0
        System.assertEquals(0, setting('9874').Credit_Memo_Sequence_Number__c);
    }

    @isTest
    static void existingUnitNameIsNotOverwritten() {
        insert new Invoice_Sequence_Setting__c(
            Name = yy() + '-9875',
            Developer_Name__c = yy() + '-9875',
            Year__c = Integer.valueOf(yy()),
            Entity_Id__c = 9875,
            Invoice_Sequence_Number__c = 0,
            Credit_Memo_Sequence_Number__c = 0,
            Operating_Unit_Name__c = 'Kept Name'
        );
        List<Invoice__c> invoices = new List<Invoice__c>{ invoice('9875', 'Different Name', null) };

        Test.startTest();
        InvoiceDocumentIdentifierService.populateInvoiceIdentifiers(invoices);
        Test.stopTest();

        System.assertEquals('Kept Name', setting('9875').Operating_Unit_Name__c);
    }

    @isTest
    static void recordsWithIdentifierOrWithoutDeveloperIdAreSkipped() {
        List<Invoice__c> invoices = new List<Invoice__c>{
            invoice('9876', 'Unit F', 'MANUAL-1'), // identifier already set
            invoice(null, null, null),             // no Developer Id
            invoice('', null, null)                // blank Developer Id
        };

        Test.startTest();
        InvoiceDocumentIdentifierService.populateInvoiceIdentifiers(invoices);
        Test.stopTest();

        System.assertEquals('MANUAL-1', invoices[0].Document_Identifier__c);
        System.assertEquals(null, invoices[1].Document_Identifier__c);
        System.assertEquals(null, invoices[2].Document_Identifier__c);
        System.assertEquals(null, setting('9876'));
    }

    @isTest
    static void creditMemosUseTheirOwnCounter() {
        List<Invoice__c> invoices = new List<Invoice__c>{ invoice('9877', 'Unit G', null) };
        List<Credit_Memo__c> creditMemos = new List<Credit_Memo__c>{
            creditMemo('9877', 'Unit G'),
            creditMemo('9877', 'Unit G')
        };

        Test.startTest();
        InvoiceDocumentIdentifierService.populateInvoiceIdentifiers(invoices);
        InvoiceDocumentIdentifierService.populateCreditMemoIdentifiers(creditMemos);
        Test.stopTest();

        System.assertEquals(yy() + '987701', invoices[0].Document_Identifier__c);
        System.assertEquals(yy() + '987701', creditMemos[0].Document_Identifier__c);
        System.assertEquals(yy() + '987702', creditMemos[1].Document_Identifier__c);
        System.assertEquals(1, setting('9877').Invoice_Sequence_Number__c);
        System.assertEquals(2, setting('9877').Credit_Memo_Sequence_Number__c);
    }

    @isTest
    static void emptyListsDoNothing() {
        InvoiceDocumentIdentifierService.populateInvoiceIdentifiers(new List<Invoice__c>());
        InvoiceDocumentIdentifierService.populateCreditMemoIdentifiers(new List<Credit_Memo__c>());
        System.assertEquals(null, setting('9878'));
    }

    @isTest
    static void invoiceInsertRunsTheTriggerPath() {
        Operating_Units__c operatingUnit = TestDataFactoryClass.createOperatingUnits(1, false)[0];
        operatingUnit.Developer_Id__c = '9879';
        insert operatingUnit;
        Project__c project = TestDataFactoryClass.createProjectRecord(0, false)[0];
        project.Operating_Unit__c = operatingUnit.Id;
        insert project;
        Account account = TestDataFactoryClass.CreateAccountRecord(0, true)[0];
        Sales_Booking__c salesBooking = TestDataFactoryClass.createSalesBookingRecord(null, account.Id, project.Id, 0, true)[0];
        Customer_Unit__c unit = TestDataFactoryClass.createUnitRecord(account.Id, project.Id, null, null, salesBooking.Id, 0, true)[0];

        Test.startTest();
        Invoice__c inv = TestDataFactoryClass.createInvoices(unit.Id, salesBooking.Id, 1, false)[0];
        insert inv;
        Test.stopTest();

        System.assertNotEquals(null, inv.Id);
    }
}