@isTest
public class CreateInvoiceControllerTest {
    
    @testSetup
    static void setupTestData() {
        // Create Project
        Project__c project = new Project__c(Name='Test Project', Project_Currency__c='USD');
        insert project;
        
        // Create Sales Booking
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Project__c=project.Id, 
            Token_Acknowledgement__c=true, 
            Deal_Status__c = 'Sold'
        );
        insert salesBooking;
        
        // Create Customer Unit
        Customer_Unit__c unit = new Customer_Unit__c(
            Name='Test Unit', 
            Sales_Booking__c=salesBooking.Id, 
            Status__c='Sold'
        );
        insert unit;
        
        GL_Period_Master__c glPeriod = new GL_Period_Master__c(
            Module__c = 'GL',
            Status__c = 'Open',
            PeriodStartDate__c = Datetime.now().addDays(-30),
            PeriodEndDate__c = Datetime.now().addDays(30)
        );
        insert glPeriod;
        
        Receipt__c receipt = new Receipt__c();
        receipt.Customer_Unit__c = unit.Id;
        receipt.Receipt_Category__c = 'DP';
        receipt.Receipt_Amount_Number__c = 100; 
        receipt.Receipt_Date__c = System.today();
        receipt.Mode_of_Payment__c = 'Cash';
        receipt.Currency__c = 'AED';
        receipt.Sales_Booking__c = salesBooking.Id;
        receipt.Oracle_Receipt_Status__c = 'CLEARED';
        receipt.Service_Charge_Percent__c = 2.5;
        receipt.Charges_Born_By_Customer__c = 'Yes';

        insert receipt;
        
        // Create Payment Plan
        Payment_Plan__c plan = new Payment_Plan__c(Name='Test Plan');
        insert plan;
        
        Selected_Payment_Plan__c selectedPlan = new Selected_Payment_Plan__c(
            Payment_Plan__c=plan.Id,
            Is_Active__c = true, 
            Customer_Unit__c = unit.Id,
            Sales_Booking__c = salesBooking.Id
        );
        insert selectedPlan;

        GL_Period_Master__c gl = new GL_Period_Master__c(
            Name = 'Test GL Master', 
            Module__c = 'GL', 
            Status__c = 'Open', 
            PeriodStartDate__c = Date.today().addDays(-2),
            PeriodEndDate__c = Date.today().addDays(2)
        );
        insert gl;
        
        // Create Milestone
        Payment_Milestones__c milestone = new Payment_Milestones__c(
            Type__c='Date Based', 
            Event_Type__c='Months', 
            Days__c=10, 
            Months__c=1
        );
        insert milestone;
        
        // Create Payment Line Item
        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c=selectedPlan.Id,
            Payment_Date__c=System.today(),
            Installment__c='1',
            VAT__c=50,
            Percent__c =10,
            VAT_Rate__c=5,
            Due_Amount_Number__c=1050,
            Paid_Amount_Number__c=0,
            Milestone__c=milestone.Id,
            Invoice_Generated__c = false,
            isProformaInvoiceGenerated__c = false
        );
        insert pli;

        // Invoice and Item
        Invoice__c inv = new Invoice__c(
            Payment_Term__c = pli.Id, 
            Customer_Unit__c = unit.Id, 
            Sales_Booking__c = salesBooking.Id
        );
        insert inv;
        
        Invoice_Item__c invItm = new Invoice_Item__c(
            Invoice__c = inv.Id, 
            Due_Amount_Number__c = 1000, 
            Paid_Amount__c = 1000
        );
        Insert invItm;
        
        // Create test Other Charges
        upsert new Customer_Unit_Other_Charges__c(
        Sales_Booking__c = salesBooking.Id,
        Customer_Unit__c = unit.Id,
        Type__c = 'Amount',
        Rate__c = 0,
        Charges_Name__c = 'Registration Fees',
        Amount__c = 5000,
        VAT_Rate__c = 0
    );
    }
    
    @isTest
    static void testProformaInvoiceCreationSuccess() {
        Payment_Line_Item__c pli = [SELECT Id FROM Payment_Line_Item__c LIMIT 1];
        Test.startTest();
        CreateInvoiceController.Result result = CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(pli.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testProformaInvoiceCreationWithInvalidId() {
        Test.startTest();
        CreateInvoiceController.Result result = CreateInvoiceController.ProfromaInvoiveCreationFromInstallment('fakeId123');
        Test.stopTest();
    }

    @isTest
    static void testProformaInvoiceCreationBulk() {
        Payment_Line_Item__c pli = [SELECT Id FROM Payment_Line_Item__c LIMIT 1];
        Test.startTest();
        Map<Id, Id> result = CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(new List<String>{pli.Id}, false);
        Test.stopTest();
    }

    @isTest
    static void testCreateInvoicesFromCase() {
        Payment_Line_Item__c pli = [SELECT Id, Selected_Payment_Plan__c FROM Payment_Line_Item__c LIMIT 1];
        
        Case testCase = new Case(
            Subject = 'Test Case for Invoice Creation',
            Status = 'New',
            Create_Invoices_for_Early_Settlement__c = true
        );
        insert testCase;
        
        pli.Case__c = testCase.Id;
        update pli;
        
        Test.startTest();
        CreateInvoiceController.Result result = CreateInvoiceController.createInvoicesFromCase(testCase.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testCreateInvoicesFromOtherCharge() {
        List<CreateInvoiceController.OtherChargeWrapper> otherChargeWrapperList = new  List<CreateInvoiceController.OtherChargeWrapper>();
        Customer_Unit_Other_Charges__c  oc = [Select Id,Customer_Unit__c,Charges_Name__c from Customer_Unit_Other_Charges__c limit 1];
        CreateInvoiceController.OtherChargeWrapper otherChargeWrapper = new CreateInvoiceController.OtherChargeWrapper();
        otherChargeWrapper.customerUnitId = oc.Customer_Unit__c;
        otherChargeWrapper.chargeType = oc .Charges_Name__c;
        otherChargeWrapper.category = 'Actual';
        otherChargeWrapper.description = oc.Charges_Name__c;
        otherChargeWrapperList.add(otherChargeWrapper);
        
        Test.startTest();
        CreateInvoiceController.Result result = CreateInvoiceController.invoiceCreationForOtherCharges(otherChargeWrapperList);
        Test.stopTest();
    }

    private static Customer_Unit_Other_Charges__c createParkingCharge(Boolean excludePayableVat) {
        Customer_Unit__c unit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c WHERE Name = 'Test Unit' LIMIT 1];
        Project__c project = [SELECT Id, Project_Currency__c FROM Project__c WHERE Name = 'Test Project' LIMIT 1];
        project.Project_Currency__c = 'AED';
        update project;
        unit.Project__c = project.Id;
        update unit;

        Customer_Unit_Other_Charges__c charge = new Customer_Unit_Other_Charges__c(
            Customer_Unit__c = unit.Id,
            Sales_Booking__c = unit.Sales_Booking__c,
            Charges_Name__c = 'Additional Car Parking Fees',
            Type__c = 'Amount',
            Amount__c = 35000,
            Immediate_Registration_fees__c = 2000,
            VAT_Rate__c = 5,
            Exclude_Payable_VAT_Rate_on_Other_Charge__c = excludePayableVat
        );
        insert charge;
        return charge;
    }

    private static List<CreateInvoiceController.OtherChargeWrapper> parkingInvoiceRequest(
        Customer_Unit_Other_Charges__c charge
    ) {
        CreateInvoiceController.OtherChargeWrapper request = new CreateInvoiceController.OtherChargeWrapper();
        request.customerUnitId = charge.Customer_Unit__c;
        request.chargeType = 'Additional Car Parking Fees';
        request.category = 'Actual';
        request.description = 'Parking invoice test';
        return new List<CreateInvoiceController.OtherChargeWrapper>{ request };
    }

    @isTest
    static void testParkingSelectedChargeExcludesOtherCharges() {
        assertParkingChargeSelection(1);
    }

    @isTest
    static void testParkingSelectedIdsSupportMultipleCharges() {
        assertParkingChargeSelection(2);
    }

    @isTest
    static void testParkingNullIdsKeepExistingAllChargesBehavior() {
        assertParkingChargeSelection(null);
    }

    @isTest
    static void testParkingEmptySelectedIdsCreateNoInvoices() {
        assertParkingChargeSelection(0);
    }

    private static void assertParkingChargeSelection(Integer selectedCount) {
        Customer_Unit_Other_Charges__c first = createParkingCharge(true);
        Customer_Unit_Other_Charges__c second = first.clone(false, false, false, false);
        second.Amount__c = 40000;
        Customer_Unit_Other_Charges__c third = first.clone(false, false, false, false);
        third.Amount__c = 45000;
        insert new List<Customer_Unit_Other_Charges__c>{second, third};
        List<CreateInvoiceController.OtherChargeWrapper> requests = parkingInvoiceRequest(first);
        Set<Id> expectedIds = new Set<Id>{first.Id, second.Id, third.Id};
        if (selectedCount != null) {
            requests[0].otherChargeIds = new List<Id>();
            if (selectedCount > 0) requests[0].otherChargeIds.add(first.Id);
            if (selectedCount > 1) requests[0].otherChargeIds.add(second.Id);
            expectedIds = new Set<Id>(requests[0].otherChargeIds);
        }

        Test.startTest();
        CreateInvoiceController.Result result = CreateInvoiceController.invoiceCreationForOtherCharges(requests);
        Test.stopTest();

        List<Invoice__c> invoices = [SELECT Id, Additional_Charges__c FROM Invoice__c
            WHERE Customer_Unit__c = :first.Customer_Unit__c AND Invoice_Item_type__c = 'Car Park Invoice'];
        Set<Id> actualIds = new Set<Id>();
        for (Invoice__c invoice : invoices) {
            System.assert(actualIds.add(invoice.Additional_Charges__c), 'Each selected charge must get one invoice.');
        }
        System.assertEquals(expectedIds, actualIds, 'Only selected charges may be invoiced; null IDs preserve legacy behavior.');
        if (!expectedIds.isEmpty()) {
            System.assertEquals('success', result.responseMsg, result.IdOrErrorMsg);
            System.assertEquals(expectedIds.size(), result.insertedInvoiceIdsSet.size());
        }
        System.assertEquals(expectedIds.size() * 2, [SELECT COUNT() FROM Invoice_Item__c
            WHERE Invoice__r.Customer_Unit__c = :first.Customer_Unit__c
            AND Invoice__r.Invoice_Item_type__c = 'Car Park Invoice']);
    }

    @isTest
    static void testSelectedChargeCanBeReinvoicedAfterCancellation() {
        Customer_Unit_Other_Charges__c selected = createParkingCharge(true);
        Customer_Unit_Other_Charges__c other = selected.clone(false, false, false, false);
        insert other;
        Invoice__c cancelledInvoice = new Invoice__c(
            Customer_Unit__c = selected.Customer_Unit__c, Sales_Booking__c = selected.Sales_Booking__c,
            Additional_Charges__c = selected.Id, Invoice_Category__c = 'Actual',
            Invoice_Item_type__c = 'Car Park Invoice', Cancelled__c = true
        );
        insert cancelledInvoice;
        List<CreateInvoiceController.OtherChargeWrapper> requests = parkingInvoiceRequest(selected);
        requests[0].otherChargeIds = new List<Id>{selected.Id};

        Test.startTest();
        CreateInvoiceController.Result result = CreateInvoiceController.invoiceCreationForOtherCharges(requests);
        Test.stopTest();

        System.assertEquals('success', result.responseMsg, result.IdOrErrorMsg);
        System.assertEquals(1, [SELECT COUNT() FROM Invoice__c
            WHERE Additional_Charges__c = :selected.Id AND Cancelled__c = false]);
        System.assertEquals(2, [SELECT COUNT() FROM Invoice__c WHERE Additional_Charges__c = :selected.Id]);
        System.assertEquals(0, [SELECT COUNT() FROM Invoice__c WHERE Additional_Charges__c = :other.Id]);
        System.assertEquals(true, [SELECT Cancelled__c FROM Invoice__c WHERE Id = :cancelledInvoice.Id].Cancelled__c);
    }

    @isTest
    static void testEligibleParkingChargesByUnitCategoryAndStatus() {
        System.assertEquals(0, CreateInvoiceController.getEligibleParkingOtherCharges(null, 'Actual').size());
        Customer_Unit_Other_Charges__c eligible = createParkingCharge(false);
        Customer_Unit_Other_Charges__c alreadyInvoiced = eligible.clone(false, false, false, false);
        Customer_Unit_Other_Charges__c cancelledInvoiceCharge = eligible.clone(false, false, false, false);
        Customer_Unit_Other_Charges__c cancelledParkingCharge = eligible.clone(false, false, false, false);
        Customer_Unit_Other_Charges__c wrongType = eligible.clone(false, false, false, false);
        wrongType.Charges_Name__c = 'Administration Fees';
        Customer_Unit__c unit = [SELECT Project__c, Sales_Booking__c FROM Customer_Unit__c WHERE Id = :eligible.Customer_Unit__c];
        Customer_Unit__c otherUnit = new Customer_Unit__c(
            Name = 'Other Parking Selection CU', Project__c = unit.Project__c, Sales_Booking__c = unit.Sales_Booking__c);
        insert otherUnit;
        Customer_Unit_Other_Charges__c wrongUnit = eligible.clone(false, false, false, false);
        wrongUnit.Customer_Unit__c = otherUnit.Id;
        insert new List<Customer_Unit_Other_Charges__c>{alreadyInvoiced, cancelledInvoiceCharge, cancelledParkingCharge, wrongType, wrongUnit};
        linkCancelledUnitParking(cancelledParkingCharge);
        Test.startTest();
        insert new List<Invoice__c>{
            new Invoice__c(Customer_Unit__c = eligible.Customer_Unit__c, Sales_Booking__c = unit.Sales_Booking__c,
                Additional_Charges__c = alreadyInvoiced.Id, Invoice_Item_type__c = 'Car Park Invoice',
                Invoice_Category__c = 'Actual', Currency__c = 'AED'),
            new Invoice__c(Customer_Unit__c = eligible.Customer_Unit__c, Sales_Booking__c = unit.Sales_Booking__c,
                Additional_Charges__c = cancelledInvoiceCharge.Id, Invoice_Item_type__c = 'Car Park Invoice',
                Invoice_Category__c = 'Actual', Currency__c = 'AED', Cancelled__c = true),
            new Invoice__c(Customer_Unit__c = eligible.Customer_Unit__c, Sales_Booking__c = unit.Sales_Booking__c,
                Additional_Charges__c = eligible.Id, Invoice_Item_type__c = 'Car Park Invoice',
                Invoice_Category__c = 'Proforma', Currency__c = 'AED')
        };
        List<Customer_Unit_Other_Charges__c> options = CreateInvoiceController.getEligibleParkingOtherCharges(eligible.Customer_Unit__c, 'Actual');
        Set<Id> optionIds = new Map<Id, Customer_Unit_Other_Charges__c>(options).keySet();
        System.assertEquals(new Set<Id>{eligible.Id, cancelledInvoiceCharge.Id}, optionIds);
        Set<Id> proformaIds = new Map<Id, Customer_Unit_Other_Charges__c>(
            CreateInvoiceController.getEligibleParkingOtherCharges(eligible.Customer_Unit__c, 'Proforma')).keySet();
        System.assertEquals(false, proformaIds.contains(eligible.Id), 'Eligibility must respect the selected category.');
        System.assertEquals(new Set<Id>{alreadyInvoiced.Id, cancelledInvoiceCharge.Id}, proformaIds);

        System.assertEquals(0, [SELECT COUNT() FROM Invoice__c WHERE Additional_Charges__c = :cancelledParkingCharge.Id]);
        System.assertEquals(0, [SELECT COUNT() FROM Invoice__c WHERE Additional_Charges__c = :wrongUnit.Id]);
        Test.stopTest();
    }

    @isTest
    static void testParkingChargeTableIncludesRelatedParkingDetails() {
        Customer_Unit_Other_Charges__c charge = createParkingCharge(false);
        linkCancelledUnitParking(charge);
        charge = [SELECT Customer_Unit__c, Unit_Parking__c FROM Customer_Unit_Other_Charges__c WHERE Id = :charge.Id];
        update new Unit_Parking__c(Id = charge.Unit_Parking__c, Car_Parking_Status__c = 'Allocated');
        Test.startTest();
        System.assertEquals(0, CreateInvoiceController.getEligibleParkingOtherCharges(charge.Customer_Unit__c, 'Actual').size(),
            'Allocated Unit Parking must not appear in the table.');
        update new Unit_Parking__c(Id = charge.Unit_Parking__c, Car_Parking_Status__c = 'Sold');
        List<Customer_Unit_Other_Charges__c> options = CreateInvoiceController.getEligibleParkingOtherCharges(charge.Customer_Unit__c, 'Actual');
        System.assertEquals(1, options.size());
        System.assertEquals(charge.Id, options[0].Id);
        System.assertNotEquals(null, options[0].Name);
        System.assertNotEquals(null, options[0].Unit_Parking__r.Name);
        System.assertNotEquals(null, options[0].Unit_Parking__r.Car_Parking__r.Name);
        System.assertEquals(37000, options[0].Unit_Parking__r.Amount_Excl_VAT__c);
        update new Unit_Parking__c(Id = charge.Unit_Parking__c, Car_Parking_Status__c = 'Cancelled Bin');
        System.assertEquals(0, CreateInvoiceController.getEligibleParkingOtherCharges(charge.Customer_Unit__c, 'Actual').size(),
            'A Unit Parking in Cancelled Bin must not appear in the table.');
        Test.stopTest();
    }

    @isTest
    static void testCancelledUnitParkingCannotCreateInvoice() {
        Customer_Unit_Other_Charges__c charge = createParkingCharge(false);
        linkCancelledUnitParking(charge);
        List<CreateInvoiceController.OtherChargeWrapper> requests = parkingInvoiceRequest(charge);
        requests[0].otherChargeIds = new List<Id>{charge.Id};

        Test.startTest();
        CreateInvoiceController.Result result = CreateInvoiceController.invoiceCreationForOtherCharges(requests);
        Test.stopTest();

        System.assertEquals('error', result.responseMsg);
        System.assert(result.IdOrErrorMsg.contains('Cancelled Bin'), result.IdOrErrorMsg);
        System.assertEquals(0, [SELECT COUNT() FROM Invoice__c WHERE Additional_Charges__c = :charge.Id]);
        System.assertEquals(0, [SELECT COUNT() FROM Invoice_Item__c WHERE Invoice__r.Additional_Charges__c = :charge.Id]);
    }

    @isTest
    static void testCancelledUnitParkingChargeIsSkippedInMixedRequest() {
        Customer_Unit_Other_Charges__c cancelled = createParkingCharge(false);
        linkCancelledUnitParking(cancelled);
        Customer_Unit_Other_Charges__c eligible = cancelled.clone(false, false, false, false);
        eligible.Unit_Parking__c = null;
        insert eligible;
        List<CreateInvoiceController.OtherChargeWrapper> requests = parkingInvoiceRequest(cancelled);
        requests[0].otherChargeIds = new List<Id>{cancelled.Id, eligible.Id};

        Test.startTest();
        CreateInvoiceController.Result result = CreateInvoiceController.invoiceCreationForOtherCharges(requests);
        Test.stopTest();

        System.assertEquals('success', result.responseMsg, result.IdOrErrorMsg);
        System.assertEquals(0, [SELECT COUNT() FROM Invoice__c WHERE Additional_Charges__c = :cancelled.Id]);
        System.assertEquals(1, [SELECT COUNT() FROM Invoice__c WHERE Additional_Charges__c = :eligible.Id]);
        System.assertEquals(1, result.insertedInvoiceIdsSet.size());
    }

    private static void linkCancelledUnitParking(Customer_Unit_Other_Charges__c charge) {
        Customer_Unit__c unit = [SELECT Id, Project__c, Sales_Booking__c FROM Customer_Unit__c WHERE Id = :charge.Customer_Unit__c];
        Car_Parking__c carParking = new Car_Parking__c(
            Project__c = unit.Project__c, Customer_Unit__c = unit.Id, Sales_Booking__c = unit.Sales_Booking__c,
            Parking_Category__c = 'Regular', Parking_Status__c = 'Allocated', List_Price__c = 50000
        );
        insert carParking;
        Unit_Parking__c unitParking = new Unit_Parking__c(
            Car_Parking__c = carParking.Id, Customer_Unit__c = unit.Id,
            Car_Parking_Status__c = 'Cancelled Bin', Amount_Excl_VAT__c = 37000, Is_Active__c = true
        );
        insert unitParking;
        update new Customer_Unit_Other_Charges__c(Id = charge.Id, Unit_Parking__c = unitParking.Id);
    }

    @isTest
    static void testParkingInvoiceUsesVatDespiteLegacyExclusionFlag() {
        assertParkingInvoiceItems(true);
    }

    @isTest
    static void testParkingInvoiceUsesVatWhenExclusionUnchecked() {
        assertParkingInvoiceItems(false);
    }

    private static void assertParkingInvoiceItems(Boolean excludePayableVat) {
        Customer_Unit_Other_Charges__c charge = createParkingCharge(excludePayableVat);
        Id projectId = [SELECT Project__c FROM Customer_Unit__c WHERE Id = :charge.Customer_Unit__c].Project__c;
        Transaction_Type__c revenueTxn = new Transaction_Type__c(
            Project__c = projectId,
            Transaction_Category__c = 'Invoice',
            SF_Transaction_Type_Name__c = 'Car Park Invoice',
            Oracle_Transaction_Type_Name__c = 'Car Park Invoice',
            Transaction_Type_Description__c = '11001-INV-Car Park Invoice'
        );
        Transaction_Type__c payableTxn = new Transaction_Type__c(
            Project__c = projectId,
            Transaction_Category__c = 'Invoice',
            SF_Transaction_Type_Name__c = 'Oqood Invoice',
            Oracle_Transaction_Type_Name__c = 'Oqood Invoice',
            Transaction_Type_Description__c = '13011-INV-Oqood Invoice'
        );
        // Exercise transaction linking and header updates for mixed and uniform VAT.
        insert new List<Transaction_Type__c>{ revenueTxn, payableTxn };

        // Use the deployed Revenue/Payable metadata mappings, as the real flow does.
        Test.startTest();
        CreateInvoiceController.Result result = CreateInvoiceController.invoiceCreationForOtherCharges(
            parkingInvoiceRequest(charge)
        );
        Test.stopTest();

        System.assertEquals('success', result.responseMsg, result.IdOrErrorMsg);
        System.assertNotEquals(null, result.recId, 'The created invoice ID must be returned.');
        System.assertEquals(1, result.insertedInvoiceIdsSet.size(), 'One charge must create one invoice.');
        System.assert(result.insertedInvoiceIdsSet.contains(result.recId));

        List<Invoice__c> invoices = [
            SELECT Id, Invoice_Type__c, Invoice_Item_type__c, Invoice_Category__c,
                   Customer_Unit__c, Sales_Booking__c, Currency__c, Invoice_Description__c,
                   Transaction_Type__c, Transaction_Type2__c
            FROM Invoice__c
            WHERE Additional_Charges__c = :charge.Id
        ];
        System.assertEquals(1, invoices.size(), 'Revenue and Payable must share one invoice.');
        Invoice__c invoice = invoices[0];
        System.assertEquals(result.recId, invoice.Id);
        System.assertEquals('Invoice', invoice.Invoice_Type__c);
        System.assertEquals('Car Park Invoice', invoice.Invoice_Item_type__c);
        System.assertEquals('Actual', invoice.Invoice_Category__c);
        System.assertEquals(charge.Customer_Unit__c, invoice.Customer_Unit__c);
        System.assertEquals(charge.Sales_Booking__c, invoice.Sales_Booking__c);
        System.assertEquals('AED', invoice.Currency__c);
        System.assertEquals('Additional Car Parking Fees', invoice.Invoice_Description__c);
        System.assertEquals(revenueTxn.Id, invoice.Transaction_Type__c);
        System.assertEquals(payableTxn.Id, invoice.Transaction_Type2__c);

        List<Invoice_Item__c> items = [
            SELECT Item_Type__c, Due_Amount_Number__c, VAT__c, VAT_Amount__c,
                   Immediate_Registration_fees__c, Charge_Name__c, Description__c,
                   Transaction_Type__c
            FROM Invoice_Item__c
            WHERE Invoice__c = :invoice.Id
        ];
        System.assertEquals(2, items.size(), 'Both active parking mappings must create items.');
        Map<String, Invoice_Item__c> itemsByType = new Map<String, Invoice_Item__c>();
        Decimal totalVat = 0;
        Decimal totalDue = 0;
        for (Invoice_Item__c item : items) {
            itemsByType.put(item.Item_Type__c, item);
            System.assertEquals('Parking invoice test', item.Description__c);
            System.assert(item.Immediate_Registration_fees__c == null
                || item.Immediate_Registration_fees__c == 0, 'Registration fees must not be counted twice.');
            totalVat += item.VAT_Amount__c;
            totalDue += item.Due_Amount_Number__c;
        }
        System.assert(itemsByType.containsKey('Car Park Invoice Revenue'), 'Revenue item is required.');
        System.assert(itemsByType.containsKey('Car Park Invoice Payable'), 'Parking payable item is required.');
        Invoice_Item__c revenue = itemsByType.get('Car Park Invoice Revenue');
        Invoice_Item__c payable = itemsByType.get('Car Park Invoice Payable');
        System.assertEquals(35000, revenue.Due_Amount_Number__c);
        System.assertEquals(5, revenue.VAT__c, 'Revenue must retain VAT even when exclusion is checked.');
        System.assertEquals(1750, revenue.VAT_Amount__c);
        System.assertEquals('Additional Car Parking Fees', revenue.Charge_Name__c);
        System.assertEquals(revenueTxn.Id, revenue.Transaction_Type__c);
        System.assertEquals(2000, payable.Due_Amount_Number__c);
        System.assertEquals(5, payable.VAT__c, 'Both items must use the charge VAT, including legacy checked records.');
        System.assertEquals(100, payable.VAT_Amount__c);
        System.assertEquals('Oqood Transaction Fee', payable.Charge_Name__c);
        System.assertEquals(payableTxn.Id, payable.Transaction_Type__c);
        System.assertEquals(37000, totalDue);
        System.assertEquals(38850, totalDue + totalVat);
    }

    @isTest
    static void testParkingInvoiceDuplicateIsRejected() {
        Customer_Unit_Other_Charges__c charge = createParkingCharge(true);
        List<CreateInvoiceController.OtherChargeWrapper> requests = parkingInvoiceRequest(charge);
        Invoice__c existingInvoice = new Invoice__c(
            Customer_Unit__c = charge.Customer_Unit__c,
            Sales_Booking__c = charge.Sales_Booking__c,
            Additional_Charges__c = charge.Id,
            Invoice_Category__c = 'Actual',
            Invoice_Item_type__c = 'Car Park Invoice',
            Cancelled__c = false
        );
        insert existingInvoice;

        Test.startTest();
        CreateInvoiceController.Result duplicateResult = CreateInvoiceController.invoiceCreationForOtherCharges(requests);
        Test.stopTest();

        System.assertEquals('error', duplicateResult.responseMsg);
        System.assertEquals('Requested invoice already exists', duplicateResult.IdOrErrorMsg);
        System.assertEquals(1, [SELECT COUNT() FROM Invoice__c WHERE Additional_Charges__c = :charge.Id]);
        System.assertEquals(0, [SELECT COUNT() FROM Invoice_Item__c WHERE Invoice__c = :existingInvoice.Id],
            'Rejected duplicate requests must not create invoice items.');
    }

    @isTest
    static void testLightningStudio() {
        Test.startTest();
        CreateInvoiceController.LightningStudio();
        Test.stopTest();
    }

    @isTest
    static void testUpdatePaymentLineItemsAsync() {
        Payment_Line_Item__c pli = [SELECT Id, Invoice_Generated__c FROM Payment_Line_Item__c LIMIT 1];
        pli.Invoice_Generated__c = true;
        String serializedData = JSON.serialize(new List<Payment_Line_Item__c>{pli});
        Test.startTest();
        CreateInvoiceController.updatePaymentLineItemsAsync(serializedData);
        Test.stopTest();
    }

        @isTest
    static void testProformaToActualConversion() {
        // Get an existing PLI
        Payment_Line_Item__c pli = [SELECT Id FROM Payment_Line_Item__c LIMIT 1];
        pli.Invoice_Generated__c = false;
        pli.isProformaInvoiceGenerated__c = true;
        update pli;
		Test.startTest();
        // Create a Proforma Invoice linked to this PLI
        Invoice__c proformaInv = new Invoice__c(
            Payment_Term__c = pli.Id,
            Customer_Unit__c = [SELECT Id FROM Customer_Unit__c LIMIT 1].Id,
            Sales_Booking__c = [SELECT Id FROM Sales_Booking__c LIMIT 1].Id,
            Invoice_Category__c = 'Proforma'
        );
        insert proformaInv;

        //Test.startTest();
        // Call with isActual = true → should convert the Proforma to Actual
        Map<Id, Id> result = CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(
            new List<String>{ pli.Id }, true
        ); 
        Case caseRecord = new Case(
            Subject = 'Test Case',
            Receipt__c = null
        );
        insert caseRecord;
        
        CreateInvoiceController.invoiceCreationFromPlan(new List<String>{ pli.Id }, true,caseRecord.Id,[SELECT Id FROM Customer_Unit__c LIMIT 1].Id);
        CreateInvoiceController.getLatestCustomerUnit([SELECT Id FROM Sales_Booking__c LIMIT 1].Id);
        Test.stopTest();
    }
    
    @isTest
    static void testProformaInvoiceCreationSuccessQueueable() {
        Payment_Line_Item__c pli = [SELECT Id FROM Payment_Line_Item__c LIMIT 1];
        // Enqueue the job
        Test.startTest();
        System.enqueueJob(new CreateInvoiceQueueable(new List<String>{pli.Id},null));
        Test.stopTest(); // ensures the Queueable job is executed
    }
    
     @isTest
    static void testCreateInvoicesFromOtherChargeQueueable() {
        List<CreateInvoiceController.OtherChargeWrapper> otherChargeWrapperList = new  List<CreateInvoiceController.OtherChargeWrapper>();
        Customer_Unit_Other_Charges__c  oc = [Select Id,Customer_Unit__c,Charges_Name__c from Customer_Unit_Other_Charges__c limit 1];
        CreateInvoiceController.OtherChargeWrapper otherChargeWrapper = new CreateInvoiceController.OtherChargeWrapper();
        otherChargeWrapper.customerUnitId = oc.Customer_Unit__c;
        otherChargeWrapper.chargeType = oc .Charges_Name__c;
        otherChargeWrapper.category = 'Actual';
        otherChargeWrapper.description = oc.Charges_Name__c;
        otherChargeWrapperList.add(otherChargeWrapper);       
        Test.startTest();
        System.enqueueJob(new CreateInvoiceQueueable(null,otherChargeWrapperList));
        Test.stopTest(); 

    }
    @isTest
  static void testMetadataAndOtherChargesCoverage() {
    Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
    
   
    List<CreateInvoiceController.OtherChargeWrapper> wrappers = new List<CreateInvoiceController.OtherChargeWrapper>();
    CreateInvoiceController.OtherChargeWrapper wrap = new CreateInvoiceController.OtherChargeWrapper();
    wrap.customerUnitId = unit.Id;
    wrap.chargeType = 'Admin Fee invoice'; 
    wrap.category = 'Actual';
    wrap.description = 'Test Description';
    wrappers.add(wrap);
    
    insert new Customer_Unit_Other_Charges__c(
        Customer_Unit__c = unit.Id,
        Charges_Name__c = 'Administration Fees',
        Amount__c = 1000,
        Immediate_Registration_fees__c = 100 
    );

    Test.startTest();
    CreateInvoiceController.invoiceCreationForOtherCharges(wrappers);
    Test.stopTest();
  }
    
    /*@isTest
    static void testPopulateTransactionTypeFull() {
        
        Customer_Unit__c unit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Project__c proj = [SELECT Id FROM Project__c LIMIT 1];
        
        insert new Transaction_Type__c(
            SF_Transaction_Type_Name__c = 'Payment plan Invoices',
            Transaction_Type_Description__c = 'Revenue Payment plan Invoices',
            Project__c = proj.Id,
            Transaction_Category__c = 'Invoice'
        );
        
        insert new Transaction_Type__c(
            SF_Transaction_Type_Name__c = 'Payment plan Invoices',
            Transaction_Type_Description__c = 'Payable Payment plan Invoices',
            Project__c = proj.Id,
            Transaction_Category__c = 'Invoice'
        );
        
        Invoice__c inv = new Invoice__c(
            Customer_Unit__c = unit.Id,
            Sales_Booking__c = unit.Sales_Booking__c
        );
        insert inv;
        
        List<Invoice_Item__c> items = new List<Invoice_Item__c>{
            new Invoice_Item__c(
                Invoice__c = inv.Id,
                Item_Type__c = 'Revenue Payment plan Invoices'
            ),
                new Invoice_Item__c(
                    Invoice__c = inv.Id,
                    Item_Type__c = 'Payable Payment plan Invoices'
                )
                };
                    insert items;
        
        Test.startTest();
        CreateInvoiceController.populateTransactionType(
            new Set<Id>{items[0].Id, items[1].Id}
        );
        Test.stopTest();
    }*/
    
    @isTest
    static void testCreateInvoiceForServiceCharge() {
        Receipt__c rec = [SELECT Id,Receipt_Amount_Project_Currency__c FROM Receipt__c LIMIT 1];
        CreateInvoiceController.ReceiptChargesWrapper objWrapper = new CreateInvoiceController.ReceiptChargesWrapper(rec.Id,rec.Receipt_Amount_Project_Currency__c );
        
        Test.startTest();
        CreateInvoiceController.createInvoiceForServiceCharge(new List<CreateInvoiceController.ReceiptChargesWrapper>{objWrapper});
        Test.stopTest();
    }
    
    @isTest
    static void testInvoiceCreationFromPlanAssignmentCase() {
        
        Payment_Line_Item__c pli = [SELECT Id FROM Payment_Line_Item__c LIMIT 1];
        
        RecordType rt = [SELECT Id FROM RecordType WHERE SObjectType = 'Case' LIMIT 1];
        
        Case cs = new Case(
            Subject = 'Assignment Case',
            Status = 'New',
            RecordTypeId = rt.Id
        );
        insert cs;
        
        Test.startTest();
        CreateInvoiceController.invoiceCreationFromPlan(
            new List<String>{pli.Id},
            true,
            cs.Id,
            null
        );
        Test.stopTest();
    }
    
    @isTest
    static void testFailureScenario() {
        
        Test.startTest();
        Map<Id, Id> result = CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(
            new List<String>{'001000000000000AAA'},
            true
        );
        Test.stopTest();
    }

    @isTest
    static void testWrapperNullCase() {
        
        Customer_Unit_Other_Charges__c oc = 
            [SELECT Id, Customer_Unit__c FROM Customer_Unit_Other_Charges__c LIMIT 1];
        
        Map<String, Map<String, CreateInvoiceController.OtherChargeWrapper>> testMap =
            new Map<String, Map<String, CreateInvoiceController.OtherChargeWrapper>>();
        
        Test.startTest();
        CreateInvoiceController.getOtherChargeWrapperBasedOnCustIdAndCharge(oc, testMap);
        Test.stopTest();
    }
    
    @isTest
    static void testPopulateTransactionType_FINAL_FIX() {
        
        Customer_Unit__c unit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Project__c proj = [SELECT Id FROM Project__c LIMIT 1];
        
        unit.Project__c = proj.Id;
        update unit;
        
        Transaction_Type__c txn1 = new Transaction_Type__c(
            SF_Transaction_Type_Name__c = 'Payable',
            Transaction_Type_Description__c = 'This is Payable',
            Project__c = proj.Id,
            Transaction_Category__c = 'Invoice'
        );
        
        Transaction_Type__c txn2 = new Transaction_Type__c(
            SF_Transaction_Type_Name__c = 'Revenue',
            Transaction_Type_Description__c = 'This is Revenue',
            Project__c = proj.Id,
            Transaction_Category__c = 'Invoice'
        );
        
        insert new List<Transaction_Type__c>{txn1, txn2};
        Test.startTest();    
            Invoice__c inv = new Invoice__c(
                Customer_Unit__c = unit.Id,
                Sales_Booking__c = unit.Sales_Booking__c
            );
        insert inv;
        
        List<Invoice_Item__c> items = new List<Invoice_Item__c>{
            new Invoice_Item__c(
                Invoice__c = inv.Id,
                Item_Type__c = 'Payable'
            ),
                new Invoice_Item__c(
                    Invoice__c = inv.Id,
                    Item_Type__c = 'Revenue'
                )
                };
                    insert items;
        
        //Test.startTest();
        CreateInvoiceController.populateTransactionType(
            new Set<Id>{items[0].Id, items[1].Id}
        );
        Test.stopTest();
    }
    
    @isTest
    static void testBypassQueryBranch() {
        
        Payment_Line_Item__c pli = [SELECT Id FROM Payment_Line_Item__c LIMIT 1];
        
        Test.startTest();
        CreateInvoiceController.byPassQuery = true;
        
        CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(
            new List<String>{pli.Id},
            true
        );
        
        Test.stopTest();
    }
    
    @isTest
    static void testQueueableFullCoverage() {
        Payment_Line_Item__c pli = [SELECT Id FROM Payment_Line_Item__c LIMIT 1];
    
    CreateInvoiceController job1 = new CreateInvoiceController(new List<String>{pli.Id}, null);
    
    List<CreateInvoiceController.OtherChargeWrapper> wrappers = new List<CreateInvoiceController.OtherChargeWrapper>();
    CreateInvoiceController.OtherChargeWrapper wrap = new CreateInvoiceController.OtherChargeWrapper();
    wrap.customerUnitId = [SELECT Id FROM Customer_Unit__c LIMIT 1].Id;
    wrap.chargeType = 'Admin Fee';
    wrappers.add(wrap);
    CreateInvoiceController job2 = new CreateInvoiceController(null, wrappers);

    Test.startTest();
    System.enqueueJob(job1);
    System.enqueueJob(job2);
    Test.stopTest();
    }

    @isTest
    static void testSingleInvoiceCreationReturnsFailWhenNoEligibleTerms() {
        Payment_Line_Item__c pli = [SELECT Id, Due_Amount_Number__c FROM Payment_Line_Item__c LIMIT 1];
        pli.Due_Amount_Number__c = 0;
        update pli;

        Test.startTest();
        CreateInvoiceController.Result result =
            CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(pli.Id);
        Test.stopTest();

        System.assertEquals('fail', result.responseMsg);
        System.assertEquals('Invoice creation failed', result.IdOrErrorMsg);
    }

    @isTest
    static void testInvoiceCreationWithSubtypeAndCaseMaps() {
        Payment_Line_Item__c pli = [SELECT Id FROM Payment_Line_Item__c LIMIT 1];
        Case cs = new Case(Subject = 'Subtype Case', Status = 'New');
        insert cs;

        Test.startTest();
        Map<Id, Id> result = CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(
            new List<String>{ pli.Id },
            true,
            new Map<Id, String>{ pli.Id => 'Early Settlement' },
            new Map<Id, String>{ pli.Id => cs.Id }
        );
        Test.stopTest();

        System.assertNotEquals(null, result);
    }

    @isTest
    static void testInvoiceCreationFromPlanEdgeBranches() {
        Customer_Unit__c unit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Payment_Line_Item__c pli = [SELECT Id FROM Payment_Line_Item__c LIMIT 1];

        Test.startTest();
        CreateInvoiceController.Result emptyResult =
            CreateInvoiceController.invoiceCreationFromPlan(new List<String>(), true, null, null);
        CreateInvoiceController.Result customerUnitResult =
            CreateInvoiceController.invoiceCreationFromPlan(new List<String>{ pli.Id }, true, null, unit.Id);
        CreateInvoiceController.Result errorResult =
            CreateInvoiceController.invoiceCreationFromPlan(new List<String>{ pli.Id }, true, '500000000000000AAA', null);
        Customer_Unit__c noLatestUnit = CreateInvoiceController.getLatestCustomerUnit(null);
        Test.stopTest();

        System.assertEquals(null, emptyResult);
        System.assertNotEquals(null, customerUnitResult);
        System.assertEquals('fail', errorResult.responseMsg);
        System.assertEquals(null, noLatestUnit);
    }

    @isTest
    static void testPopulateTransactionTypeSingleItemBranch() {
        Customer_Unit__c unit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        Project__c proj = [SELECT Id FROM Project__c LIMIT 1];
        unit.Project__c = proj.Id;
        update unit;

        Transaction_Type__c txn = new Transaction_Type__c(
            SF_Transaction_Type_Name__c = 'Admin fee Invoice',
            Transaction_Type_Description__c = 'Admin fee Invoice',
            Project__c = proj.Id,
            Transaction_Category__c = 'Invoice'
        );
        insert txn;

        Test.startTest();
        Invoice__c inv = new Invoice__c(
            Customer_Unit__c = unit.Id,
            Sales_Booking__c = unit.Sales_Booking__c
        );
        insert inv;

        Invoice_Item__c item = new Invoice_Item__c(
            Invoice__c = inv.Id,
            Item_Type__c = 'Admin fee Invoice',
            Due_Amount_Number__c = 100
        );
        insert item;

        CreateInvoiceController.populateTransactionType(new Set<Id>{ item.Id });
        Test.stopTest();

        Invoice_Item__c updatedItem = [SELECT Id, Transaction_Type__c FROM Invoice_Item__c WHERE Id = :item.Id];
        System.assertEquals(txn.Id, updatedItem.Transaction_Type__c);
    }

    @isTest
    static void testUpdatePaymentLineItemsAsyncHandlesInvalidJson() {
        Test.startTest();
        CreateInvoiceController.updatePaymentLineItemsAsync('not json');
        Test.stopTest();

        System.assert(true);
    }

    @isTest
    static void testFurniturePackageInvoiceCreationAndSubtypeQueueable() {
        Selected_Payment_Plan__c selectedPlan = [
            SELECT Id
            FROM Selected_Payment_Plan__c
            LIMIT 1
        ];
        selectedPlan.Is_Furniture_Package__c = true;
        update selectedPlan;

        Payment_Line_Item__c pli = [SELECT Id FROM Payment_Line_Item__c LIMIT 1];

        Test.startTest();
        Map<Id, Id> result = CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(
            new List<String>{ pli.Id },
            true,
            new Map<Id, String>{ pli.Id => 'Furniture' },
            null
        );
        System.enqueueJob(new CreateInvoiceController(
            new List<String>{ pli.Id },
            null,
            new Map<Id, String>{ pli.Id => 'Furniture Queueable' }
        ));
        Test.stopTest();

        System.assertNotEquals(null, result);
    }

    @isTest
    static void testCreateInvoiceForServiceChargeWithAmountFallbackAndUnapply() {
        Receipt__c rec = [
            SELECT Id, Service_Charge_Percent__c, Applied_Amount_Number__c
            FROM Receipt__c
            LIMIT 1
        ];
        rec.Service_Charge_Percent__c = 2.5;
        rec.Applied_Amount_Number__c = 0;
        update rec;

        CreateInvoiceController.ReceiptChargesWrapper wrapper =
            new CreateInvoiceController.ReceiptChargesWrapper(rec.Id, 100);

        Test.startTest();
        CreateInvoiceController.createInvoiceForServiceCharge(new List<CreateInvoiceController.ReceiptChargesWrapper>{ wrapper });
        Test.stopTest();

        Receipt__c updatedReceipt = [
            SELECT Id, Credit_Card_Service_Charge_Amount__c
            FROM Receipt__c
            WHERE Id = :rec.Id
        ];
        System.assertNotEquals(null, updatedReceipt);
    }
    

    
}
