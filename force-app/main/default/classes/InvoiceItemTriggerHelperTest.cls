@isTest
public class InvoiceItemTriggerHelperTest {
  @TestSetup
    static void setupTestData() {
        // Create test Project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Project_Code__c = 'TEST001'
        );
        insert testProject;
        Sales_Booking__c sb =new Sales_Booking__c();
        insert sb;
        // Create test Customer Unit
            Building__c building = new Building__c(
            Name = 'Test Building',
            Project__c = testProject.Id
        );
        insert building;
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Project__c = testProject.Id,
            Building__c =building.Id,
            Sales_Booking__c =sb.Id
        );
        insert testUnit;
       
        // Create test Transaction Types
        Transaction_Type__c testTransType = new Transaction_Type__c(
            Project__c = testProject.Id,
            AR_Transaction_Type_Name__c = 'Installment',//'DP',
            Transaction_Type_ID__c = 'TT001',
            SF_Transaction_Type_Name__c = 'Installment',//'DP',
            Oracle_Transaction_Type_Name__c = 'Payment plan Invoices',
            Transaction_Category__c = 'Invoice'
        );
        insert testTransType;
    }
    
    @isTest
    static void testInvokeInviceSyncAdvance() {
        // Get the test project and customer unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create test Invoice
        Invoice__c testInvoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id,
            Invoice_Category__c = 'Advance'
        );
        insert testInvoice;
        
        // Create test Invoice Items
        Invoice_Item__c testItem = new Invoice_Item__c(
            Invoice__c = testInvoice.Id,
            Item_Type__c = 'DP',
            VAT__c = 5
        );
        
        Test.startTest();
        insert testItem;
        InvoiceItemTriggerHelper.invokeInviceSync(new List<Invoice_Item__c>{testItem});
        Test.stopTest();
        
        // Verify the result
        Invoice__c updatedInvoice = [SELECT Id, Sync_Invoice_to_Oracle__c FROM Invoice__c WHERE Id = :testInvoice.Id];
        System.assertEquals(true, updatedInvoice.Sync_Invoice_to_Oracle__c, 'Sync flag should be set to true');
    }
    
    @isTest
    static void testInvokeInviceSyncActual() {
         // Create GL Period
        GL_Period_Master__c glPeriod = new GL_Period_Master__c(
            Name = 'Open Period June',
            Module__c = 'GL',
            Status__c = 'Open',
            PeriodStartDate__c = Date.today().addDays(-10),
            PeriodEndDate__c = Date.today().addDays(10)
        );
        insert glPeriod;
        
        // Get the test project and customer unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create test Invoice
        Invoice__c testInvoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id,
            Invoice_Category__c = 'Actual'
          );
        insert testInvoice;
        
        // Create test Invoice Items
        Invoice_Item__c testItem = new Invoice_Item__c(
            Invoice__c = testInvoice.Id,
            Item_Type__c = 'DP',
            VAT__c = 0
        );
        
        Test.startTest();
        insert testItem;
        InvoiceItemTriggerHelper.invokeInviceSync(new List<Invoice_Item__c>{testItem});
        Test.stopTest();
        
        // Verify the result
        Invoice__c updatedInvoice = [SELECT Id, Sync_Invoice_to_Oracle__c FROM Invoice__c WHERE Id = :testInvoice.Id];
        System.assertEquals(true, updatedInvoice.Sync_Invoice_to_Oracle__c, 'Sync flag should be set to true');
    }
    
    @isTest
    static void testUpdateInvoiceTransactionTypeWithVAT() {
        // Get the test project and customer unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create test Invoice
        Invoice__c testInvoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id
        );
        insert testInvoice;
        
        // Create test Invoice Item with VAT >= 5
        Invoice_Item__c testItem = new Invoice_Item__c(
            Invoice__c = testInvoice.Id,
            Item_Type__c = 'Installment',//'DP',
            VAT__c = 5
        );
        
        Test.startTest();
        insert testItem;
        Map<Id, Invoice_Item__c> itemMap = new Map<Id, Invoice_Item__c>{testItem.Id => testItem};
        InvoiceItemTriggerHelper.updateInvoiceTransactionType(itemMap);
        InvoiceItemTriggerHelper.updateParentInvoice(itemMap);
        Test.stopTest();
        
        // Verify the results
        Invoice__c updatedInvoice = [SELECT Id, Tax_Classification_Code__c, Transaction_Type__c, Transaction_Type_Id__c 
                                   FROM Invoice__c WHERE Id = :testInvoice.Id];
        Transaction_Type__c expectedTT = [SELECT Id, Transaction_Type_ID__c FROM Transaction_Type__c LIMIT 1];
        
        System.assertEquals('AE_STD_5%', updatedInvoice.Tax_Classification_Code__c, 'Tax classification should be AE_STD_5%');
        //System.assertEquals(expectedTT.Id, updatedInvoice.Transaction_Type__c, 'Transaction Type should be updated');
       // System.assertEquals(expectedTT.Transaction_Type_ID__c, updatedInvoice.Transaction_Type_Id__c, 'Transaction Type ID should be updated');
    }
    
    @isTest
    static void testUpdateInvoiceTransactionTypeWithoutVAT() {
        // Get the test project and customer unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create test Invoice
        Invoice__c testInvoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id
        );
        insert testInvoice;
        
        // Create test Invoice Item with VAT < 5
        Invoice_Item__c testItem = new Invoice_Item__c(
            Invoice__c = testInvoice.Id,
            Item_Type__c = 'Installment',//'DP',
            VAT__c = 0
        );
        
        Test.startTest();
        insert testItem;
        Map<Id, Invoice_Item__c> itemMap = new Map<Id, Invoice_Item__c>{testItem.Id => testItem};
        InvoiceItemTriggerHelper.updateInvoiceTransactionType(itemMap);
        Test.stopTest();
        
        // Verify the results
        Invoice__c updatedInvoice = [SELECT Id, Tax_Classification_Code__c, Transaction_Type__c, Transaction_Type_Id__c 
                                   FROM Invoice__c WHERE Id = :testInvoice.Id];
        Transaction_Type__c expectedTT = [SELECT Id, Transaction_Type_ID__c FROM Transaction_Type__c LIMIT 1];
        
        System.assertEquals('AE_ZERO', updatedInvoice.Tax_Classification_Code__c, 'Tax classification should be AE_ZERO');
        //System.assertEquals(expectedTT.Id, updatedInvoice.Transaction_Type__c, 'Transaction Type should be updated');
        //System.assertEquals(expectedTT.Transaction_Type_ID__c, updatedInvoice.Transaction_Type_Id__c, 'Transaction Type ID should be updated');
    }
    
    private static void createParkingGlPeriod() {
        insert new GL_Period_Master__c(
            Name = 'Parking Invoice Test Period',
            Module__c = 'GL',
            Status__c = 'Open',
            PeriodStartDate__c = Date.today().addDays(-1),
            PeriodEndDate__c = Date.today().addDays(1)
        );
    }

    private static Invoice__c newParkingInvoice(Customer_Unit__c unit) {
        return new Invoice__c(
            Customer_Unit__c = unit.Id,
            Sales_Booking__c = unit.Sales_Booking__c,
            Invoice_Item_type__c = 'Car Park Invoice',
            Invoice_Category__c = 'Actual',
            GL_Date__c = Date.today(),
            Billing_Date__c = Date.today(),
            Invoice_Due_Date__c = Date.today(),
            Overdued__c = false
        );
    }

    private static List<Invoice_Item__c> parkingItems(Id invoiceId, Decimal payableVat) {
        return new List<Invoice_Item__c>{
            new Invoice_Item__c(
                Invoice__c = invoiceId,
                Item_Type__c = 'Car Park Invoice Revenue',
                Due_Amount_Number__c = 35000,
                VAT__c = 5
            ),
            new Invoice_Item__c(
                Invoice__c = invoiceId,
                Item_Type__c = 'Car Park Invoice Payable',
                Due_Amount_Number__c = 2000,
                VAT__c = payableVat
            )
        };
    }

    private static void assertMixedVatInvoice(Id invoiceId) {
        List<Invoice_Item__c> items = [
            SELECT Invoice__c, Item_Type__c, Due_Amount_Number__c, VAT__c, VAT_Amount__c
            FROM Invoice_Item__c
            WHERE Invoice__c = :invoiceId
        ];
        System.assertEquals(2, items.size(), 'Both items must remain linked to the same invoice.');
        Map<String, Invoice_Item__c> itemsByType = new Map<String, Invoice_Item__c>();
        for (Invoice_Item__c item : items) {
            itemsByType.put(item.Item_Type__c, item);
        }
        System.assert(itemsByType.containsKey('Car Park Invoice Revenue'));
        System.assert(itemsByType.containsKey('Car Park Invoice Payable'));
        Invoice_Item__c revenue = itemsByType.get('Car Park Invoice Revenue');
        Invoice_Item__c payable = itemsByType.get('Car Park Invoice Payable');
        System.assertEquals(35000, revenue.Due_Amount_Number__c);
        System.assertEquals(5, revenue.VAT__c);
        System.assertEquals(1750, revenue.VAT_Amount__c);
        System.assertEquals(2000, payable.Due_Amount_Number__c);
        System.assertEquals(0, payable.VAT__c);
        System.assertEquals(0, payable.VAT_Amount__c);
        Invoice__c header = [
            SELECT Tax_Classification_Code__c, Invoice_Item_type__c
            FROM Invoice__c WHERE Id = :invoiceId
        ];
        System.assertEquals('Car Park Invoice', header.Invoice_Item_type__c);
        // The Map fix deduplicates header updates; it does not choose a mixed-VAT tax policy.
        System.assert(new Set<String>{'AE_STD_5%', 'AE_ZERO'}.contains(header.Tax_Classification_Code__c),
            'The existing header tax-classification logic must still run.');
    }

    @isTest
    static void testMixedVatInsertUpdatesOneInvoiceWithoutDuplicateId() {
        createParkingGlPeriod();
        Customer_Unit__c unit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Invoice__c invoice = newParkingInvoice(unit);
        insert invoice;

        Test.startTest();
        // Previously, changing the shared header from standard VAT to zero VAT
        // while it was in Set<Invoice__c> caused a Duplicate id in list error.
        insert parkingItems(invoice.Id, 0);
        Test.stopTest();

        assertMixedVatInvoice(invoice.Id);
    }

    @isTest
    static void testMixedVatUpdateDoesNotDuplicateParentInvoice() {
        createParkingGlPeriod();
        Customer_Unit__c unit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Invoice__c invoice = newParkingInvoice(unit);
        insert invoice;
        List<Invoice_Item__c> items = parkingItems(invoice.Id, 5);
        insert items;

        Test.startTest();
        update new List<Invoice_Item__c>{
            new Invoice_Item__c(Id = items[0].Id, VAT__c = 5),
            new Invoice_Item__c(Id = items[1].Id, VAT__c = 0)
        };
        Test.stopTest();

        assertMixedVatInvoice(invoice.Id);
    }

    @isTest
    static void testBulkMixedVatRetainsEachDistinctParentInvoice() {
        createParkingGlPeriod();
        Customer_Unit__c unit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        List<Invoice__c> invoices = new List<Invoice__c>{
            newParkingInvoice(unit), newParkingInvoice(unit)
        };
        insert invoices;
        List<Invoice_Item__c> items = parkingItems(invoices[0].Id, 0);
        items.addAll(parkingItems(invoices[1].Id, 0));

        Test.startTest();
        insert items;
        Test.stopTest();

        assertMixedVatInvoice(invoices[0].Id);
        assertMixedVatInvoice(invoices[1].Id);
    }

    private static List<Transaction_Type__c> createParkingTransactions(Id projectId, String category) {
        List<Transaction_Type__c> txns = new List<Transaction_Type__c>{
            new Transaction_Type__c(
                Project__c = projectId, Transaction_Category__c = category,
                Transaction_Type_ID__c = 'PARK-' + projectId + '-' + category,
                Oracle_Transaction_Type_Name__c = 'Car Park Invoice',
                SF_Transaction_Type_Name__c = 'Car Park Invoice',
                Transaction_Type_Description__c = '11001-INV-Car Park Invoice'
            ),
            new Transaction_Type__c(
                Project__c = projectId, Transaction_Category__c = category,
                Transaction_Type_ID__c = 'OQOOD-' + projectId + '-' + category,
                Oracle_Transaction_Type_Name__c = 'Oqood Invoice',
                SF_Transaction_Type_Name__c = 'Oqood Invoice',
                Transaction_Type_Description__c = '13011-INV-Oqood Invoice'
            )
        };
        insert txns;
        return txns;
    }

    private static void assertParkingHeaderTransactions(Id invoiceId, List<Transaction_Type__c> txns) {
        Invoice__c header = [SELECT Transaction_Type__c, Transaction_Type2__c, Transaction_Type_Id__c
                            FROM Invoice__c WHERE Id = :invoiceId];
        System.assertEquals(txns[0].Id, header.Transaction_Type__c, 'Revenue must populate the Car Park primary transaction.');
        System.assertEquals(txns[1].Id, header.Transaction_Type2__c, 'Payable must populate the Oqood secondary transaction.');
        System.assertEquals(txns[0].Transaction_Type_ID__c, header.Transaction_Type_Id__c);
    }

    @isTest
    static void testParkingItemsPopulateHeaderTransactionsInBulk() {
        createParkingGlPeriod();
        Customer_Unit__c unit = [SELECT Id, Project__c, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        List<Transaction_Type__c> txns = createParkingTransactions(unit.Project__c, 'Invoice');
        List<Invoice__c> invoices = new List<Invoice__c>{newParkingInvoice(unit), newParkingInvoice(unit)};
        insert invoices;
        List<Invoice_Item__c> items = parkingItems(invoices[0].Id, 0);
        List<Invoice_Item__c> reversedItems = parkingItems(invoices[1].Id, 0);
        items.add(reversedItems[1]);
        items.add(reversedItems[0]);

        Test.startTest();
        insert items;
        Test.stopTest();

        for (Invoice__c invoice : invoices) {
            assertParkingHeaderTransactions(invoice.Id, txns);
            assertMixedVatInvoice(invoice.Id);
        }
    }

    @isTest
    static void testParkingItemUpdateCorrectsExistingHeaderTransactions() {
        createParkingGlPeriod();
        Customer_Unit__c unit = [SELECT Id, Project__c, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        List<Transaction_Type__c> txns = createParkingTransactions(unit.Project__c, 'Invoice');
        Invoice__c invoice = newParkingInvoice(unit);
        insert invoice;
        List<Invoice_Item__c> items = parkingItems(invoice.Id, 0);
        insert items;
        update new Invoice__c(Id = invoice.Id, Transaction_Type__c = txns[1].Id,
                             Transaction_Type2__c = txns[0].Id,
                             Transaction_Type_Id__c = txns[1].Transaction_Type_ID__c);

        Test.startTest();
        update new List<Invoice_Item__c>{
            new Invoice_Item__c(Id = items[0].Id, Description__c = 'Revenue mapping replay'),
            new Invoice_Item__c(Id = items[1].Id, Description__c = 'Payable mapping replay')
        };
        Test.stopTest();

        assertParkingHeaderTransactions(invoice.Id, txns);
        assertMixedVatInvoice(invoice.Id);
    }

    @isTest
    static void testParkingMappingIgnoresOtherCategoriesAndProjects() {
        createParkingGlPeriod();
        Customer_Unit__c unit = [SELECT Id, Project__c, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        createParkingTransactions(unit.Project__c, 'Credit Note');
        Project__c otherProject = new Project__c(Name = 'Other Parking Project');
        insert otherProject;
        createParkingTransactions(otherProject.Id, 'Invoice');
        Invoice__c invoice = newParkingInvoice(unit);
        insert invoice;

        Test.startTest();
        insert parkingItems(invoice.Id, 0);
        Test.stopTest();

        Invoice__c header = [SELECT Transaction_Type__c, Transaction_Type2__c FROM Invoice__c WHERE Id = :invoice.Id];
        System.assertEquals(null, header.Transaction_Type__c, 'Other projects and Credit Notes must not match Revenue.');
        System.assertEquals(null, header.Transaction_Type2__c, 'Other projects and Credit Notes must not match Payable.');
        assertMixedVatInvoice(invoice.Id);
    }

    @isTest
    static void testParentTransactionVatMappingInBulk() {
        Project__c project = [SELECT Id FROM Project__c LIMIT 1];
        List<Transaction_Type__c> transactions = new List<Transaction_Type__c>{
            new Transaction_Type__c(
                Project__c = project.Id,
                Transaction_Type_ID__c = 'TEST-PARENT-ADMIN',
                Transaction_Category__c = 'Invoice',
                Oracle_Transaction_Type_Name__c = 'Admin fee Invoice',
                SF_Transaction_Type_Name__c = 'Admin fee Invoice'
            ),
            new Transaction_Type__c(
                Project__c = project.Id,
                Transaction_Type_ID__c = 'TEST-PARENT-OQOOD',
                Transaction_Category__c = 'Invoice',
                Oracle_Transaction_Type_Name__c = 'Oqood Invoice',
                SF_Transaction_Type_Name__c = 'Oqood Invoice'
            ),
            new Transaction_Type__c(
                Project__c = project.Id,
                Transaction_Type_ID__c = 'TEST-PARENT-PARKING',
                Transaction_Category__c = 'Invoice',
                Oracle_Transaction_Type_Name__c = 'Car Park Invoice',
                SF_Transaction_Type_Name__c = 'Car Park Invoice'
            )
        };
        insert transactions;
        // This helper consumes populated parent relationships and changes the items in memory.
        List<Invoice_Item__c> items = new List<Invoice_Item__c>();
        for (Transaction_Type__c txn : transactions) {
            items.add(new Invoice_Item__c(
                Invoice__r = new Invoice__c(Transaction_Type__c = txn.Id),
                VAT__c = 12
            ));
        }
        items.add(new Invoice_Item__c(Invoice__r = new Invoice__c(), VAT__c = 7));

        Test.startTest();
        InvoiceItemTriggerHelper.updateInvoiceItemFieldsFromParent(items);
        Test.stopTest();

        System.assertEquals(5, items[0].VAT__c, 'Standard VAT transaction must set five percent VAT.');
        System.assertEquals(0, items[1].VAT__c, 'Oqood Out of Scope transaction must set zero VAT.');
        System.assertEquals(0, items[2].VAT__c, 'N/A transaction must set zero VAT.');
        System.assertEquals(7, items[3].VAT__c, 'Missing transaction must preserve the item VAT.');
    }

    @isTest
    static void testParentVatWithoutTransactionsPreservesValues() {
        Invoice_Item__c item = new Invoice_Item__c(Invoice__r = new Invoice__c(), VAT__c = 5);

        Test.startTest();
        InvoiceItemTriggerHelper.updateInvoiceItemFieldsFromParent(new List<Invoice_Item__c>{item});
        InvoiceItemTriggerHelper.updateInvoiceItemFieldsFromParent(new List<Invoice_Item__c>());
        Test.stopTest();

        System.assertEquals(5, item.VAT__c, 'No parent transaction must leave existing VAT unchanged.');
    }

    @isTest
    static void testUpdateInvoiceTransactionTypeNegative() {
        // Test with empty map
        Test.startTest();
        InvoiceItemTriggerHelper.updateInvoiceTransactionType(new Map<Id, Invoice_Item__c>());
        Test.stopTest();
        
        // Test with null map
        InvoiceItemTriggerHelper.updateInvoiceTransactionType(null);
        
        // No assertions needed as we're just verifying no exceptions are thrown
    }
    
    @isTest
    static void testProcessFeePaymentsInsert() {
        // Get the test project and customer unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create test Invoice with DP fee description
        Invoice__c dpInvoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id,
            Invoice_Description__c = 'DP'
        );
        insert dpInvoice;
        
        // Create test Invoice Item with non-zero payment
        Invoice_Item__c testItem = new Invoice_Item__c(
            Invoice__c = dpInvoice.Id,
            Due_Amount_Number__c = 1000,
            Paid_Amount__c = 1000
        );
        
        Test.startTest();
        insert testItem;
        // Process fee payments for insert operation
        InvoiceItemTriggerHelper.processFeePayments(new List<Invoice_Item__c>{testItem}, null);
        Test.stopTest();
    }
    
    @isTest
    static void testProcessFeePaymentsUpdate() {
        // Get the test project and customer unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create test Invoice with DP fee description
        Invoice__c dpInvoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id,
            Invoice_Description__c = 'DP'
        );
        insert dpInvoice;
        
        // Create test Invoice Item with zero payment initially
        Invoice_Item__c testItem = new Invoice_Item__c(
            Invoice__c = dpInvoice.Id,
            Due_Amount_Number__c = 1000,
            Paid_Amount__c = 0
            
        );
        insert testItem;
        
        // Update the item to have some payment
        Invoice_Item__c oldItem = testItem.clone(true);
        testItem.Paid_Amount__c = 500;
        update testItem;
        
        Map<Id, Invoice_Item__c> oldItemsMap = new Map<Id, Invoice_Item__c>{testItem.Id => oldItem};
        
        Test.startTest();
        // Process fee payments for update operation
        InvoiceItemTriggerHelper.processFeePayments(new List<Invoice_Item__c>{testItem}, oldItemsMap);
        Test.stopTest();
    }
    
    @isTest
    static void testProcessFeePaymentsFullPayment() {
        // Get the test project and customer unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create test Invoice with DP fee description
        Invoice__c dpInvoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id,
            Invoice_Description__c = 'DP'
        );
        insert dpInvoice;
        
        // Create test Invoice with Registration fee description
        Invoice__c regInvoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id,
            Invoice_Description__c = 'Registration Fees'
        );
        insert regInvoice;
        
        // Create test Invoice with Administration fee description
        Invoice__c adminInvoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id,
            Invoice_Description__c = 'Administration Fees'
        );
        insert adminInvoice;
        
        // Create test Invoice Items with full payment
        Invoice_Item__c dpItem = new Invoice_Item__c(
            Invoice__c = dpInvoice.Id,
            Due_Amount_Number__c = 1000,
            Paid_Amount__c = 950
        );
        
        Invoice_Item__c regItem = new Invoice_Item__c(
            Invoice__c = regInvoice.Id,
            Due_Amount_Number__c = 500,
            Paid_Amount__c = 500
        );
        
        Invoice_Item__c adminItem = new Invoice_Item__c(
            Invoice__c = adminInvoice.Id,
            Due_Amount_Number__c = 300,
            Paid_Amount__c = 300
        );
        
        insert new List<Invoice_Item__c>{dpItem, regItem, adminItem};
        
        // Update one item to trigger fee status check
        Invoice_Item__c oldDpItem = dpItem.clone(true);
        dpItem.Paid_Amount__c = 1000;  // Full payment
        update dpItem;
        
        Map<Id, Invoice_Item__c> oldItemsMap = new Map<Id, Invoice_Item__c>{dpItem.Id => oldDpItem};
        
        Test.startTest();
        // Process fee payments for update operation
        InvoiceItemTriggerHelper.processFeePayments(new List<Invoice_Item__c>{dpItem}, oldItemsMap);
        Test.stopTest();
    }
    
    @isTest
    static void testProcessOqoodInvoice() {
        // Get the test project and customer unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        // Create test Invoice
        Invoice__c testInvoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id,
            Sales_Booking__c = sb.Id
        );
        insert testInvoice;
        
        // Create test Invoice Item for Oqood Invoice
        Invoice_Item__c testItem = new Invoice_Item__c(
            Invoice__c = testInvoice.Id,
            Item_Type__c = 'Oqood Invoice',
            Due_Amount_Number__c = 1000,
            Paid_Amount__c = 1000
        );
        
        Test.startTest();
        insert testItem;
        Map<Id, Invoice_Item__c> itemMap = new Map<Id, Invoice_Item__c>{testItem.Id => testItem};
        InvoiceItemTriggerHelper.updateInvoiceTransactionType(itemMap);
        Test.stopTest();
        
        // No assertion as we're just covering the code
    }
    
    @isTest
    static void testCalculateItemStatus() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create test Invoice
        Invoice__c testInvoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id
        );
        insert testInvoice;
        
        // 1. Test for "Paid" status
        Invoice_Item__c paidItem = new Invoice_Item__c(
            Invoice__c = testInvoice.Id,
            Due_Amount_Number__c = 1000,
            Paid_Amount__c = 1000
        );
        
        // 2. Test for "Partially Paid" status
        Invoice_Item__c partialItem = new Invoice_Item__c(
            Invoice__c = testInvoice.Id,
            Due_Amount_Number__c = 1000,
            Paid_Amount__c = 500
        );
        
        // 3. Test for "Open" status
        Invoice_Item__c openItem = new Invoice_Item__c(
            Invoice__c = testInvoice.Id,
            Due_Amount_Number__c = 1000,
            Paid_Amount__c = 0
        );
        
        Test.startTest();
        insert new List<Invoice_Item__c>{paidItem, partialItem, openItem};
        
        // Update items to trigger status calculation
        paidItem.Paid_Amount__c = 999.99;  // Still should be "Paid" with tolerance
        update paidItem;
        
        Map<Id, Invoice_Item__c> oldMap = new Map<Id, Invoice_Item__c>();
        oldMap.put(paidItem.Id, new Invoice_Item__c(Id = paidItem.Id, Paid_Amount__c = 1000));
        
        InvoiceItemTriggerHelper.processFeePayments(new List<Invoice_Item__c>{paidItem}, oldMap);
        Test.stopTest();
    }
    
    @isTest
    static void testCheckCustomerUnitFeeStatus() {
        // Get the test project and customer unit
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create different fee invoices
        Invoice__c dpInvoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id,
            Invoice_Description__c = 'DP'
        );
        
        Invoice__c regInvoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id,
            Invoice_Description__c = 'Registration Fees'
        );
        
        Invoice__c adminInvoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id,
            Invoice_Description__c = 'Administration Fees'
        );
        
        insert new List<Invoice__c>{dpInvoice, regInvoice, adminInvoice};
        
        // Create invoice items with different payment status
        Invoice_Item__c dpItem = new Invoice_Item__c(
            Invoice__c = dpInvoice.Id,
            Due_Amount_Number__c = 1000,
            Paid_Amount__c = 0
        );
        
        Invoice_Item__c regItem = new Invoice_Item__c(
            Invoice__c = regInvoice.Id,
            Due_Amount_Number__c = 500,
            Paid_Amount__c = 0
        );
        
        Invoice_Item__c adminItem = new Invoice_Item__c(
            Invoice__c = adminInvoice.Id,
            Due_Amount_Number__c = 300,
            Paid_Amount__c = 0
        );
        
        insert new List<Invoice_Item__c>{dpItem, regItem, adminItem};
        
        // Update items to simulate payments
        dpItem.Paid_Amount__c = 950;  // 95% of DP - should be considered paid
        regItem.Paid_Amount__c = 500;  // Fully paid registration fee
        adminItem.Paid_Amount__c = 150;  // Partially paid admin fee
        
        Test.startTest();
        update new List<Invoice_Item__c>{dpItem, regItem, adminItem};
        
        Map<Id, Invoice_Item__c> oldMap = new Map<Id, Invoice_Item__c>();
        oldMap.put(dpItem.Id, new Invoice_Item__c(Id = dpItem.Id, Paid_Amount__c = 0));
        oldMap.put(regItem.Id, new Invoice_Item__c(Id = regItem.Id, Paid_Amount__c = 0));
        oldMap.put(adminItem.Id, new Invoice_Item__c(Id = adminItem.Id, Paid_Amount__c = 0));
        
        InvoiceItemTriggerHelper.processFeePayments(new List<Invoice_Item__c>{dpItem, regItem, adminItem}, oldMap);
        Test.stopTest();
    }
}
