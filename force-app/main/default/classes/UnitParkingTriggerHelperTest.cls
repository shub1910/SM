@isTest
private class UnitParkingTriggerHelperTest {
    private static final String SOLD_STATUS = AppSetting__mdt.getInstance('Unit_Parking_Sold_Status').TextValue__c;
    private static final String CANCELLED_BIN_STATUS = AppSetting__mdt.getInstance('Unit_Parking_Canceled_Bin_Status').TextValue__c;

    @testSetup
    static void setupData() {
        Project__c project = new Project__c(
            Name = 'Unit Parking Project', Country__c = 'United Arab Emirates', Project_Currency__c = 'AED'
        );
        insert project;
        Sales_Booking__c booking = new Sales_Booking__c(Project__c = project.Id, Deal_Status__c = 'Active');
        insert booking;
        insert new List<Customer_Unit__c>{
            new Customer_Unit__c(Name = 'Unit Parking CU-A', Project__c = project.Id, Sales_Booking__c = booking.Id),
            new Customer_Unit__c(Name = 'Unit Parking CU-B', Project__c = project.Id, Sales_Booking__c = booking.Id)
        };
        insert new GL_Period_Master__c(
            Name = 'Unit Parking GL Period', Module__c = 'GL', Status__c = 'Open',
            PeriodStartDate__c = Date.today().addDays(-1), PeriodEndDate__c = Date.today().addDays(1)
        );
        List<Transaction_Type__c> transactions = new List<Transaction_Type__c>();
        for (String category : new List<String>{'Invoice', 'Credit Note'}) {
            for (String transactionName : new List<String>{'Car Park Invoice', 'Oqood Invoice'}) {
                transactions.add(new Transaction_Type__c(
                    Project__c = project.Id, Transaction_Category__c = category,
                    SF_Transaction_Type_Name__c = transactionName, Oracle_Transaction_Type_Name__c = transactionName,
                    Transaction_Type_ID__c = category + '-' + transactionName,
                    Transaction_Type_Description__c = '11010-' + category + '-' + transactionName
                ));
            }
        }
        insert transactions;
    }

    private static Customer_Unit__c getUnit() {
        return [SELECT Id, Project__c, Sales_Booking__c FROM Customer_Unit__c WHERE Name = 'Unit Parking CU-A'];
    }

    private static Unit_Parking__c newUnitParking(Customer_Unit__c unit, Decimal amount, String status) {
        Car_Parking__c carParking = new Car_Parking__c(
            Project__c = unit.Project__c, Customer_Unit__c = unit.Id, Sales_Booking__c = unit.Sales_Booking__c,
            Parking_Category__c = 'Regular', Parking_Classification__c = 'Standard',
            Parking_Status__c = 'Allocated', List_Price__c = 99000
        );
        insert carParking;
        return new Unit_Parking__c(
            Car_Parking__c = carParking.Id, Customer_Unit__c = unit.Id,
            Car_Parking_Status__c = status, Parking_Classification__c = 'Additional', Amount_Excl_VAT__c = amount, VAT__c = 5
        );
    }

    private static List<Customer_Unit_Other_Charges__c> getCharges(Set<Id> parkingIds) {
        return [
            SELECT Id, Unit_Parking__c, Car_Parking__c, Customer_Unit__c, Sales_Booking__c, Charges_Name__c,
                   Amount__c, Immediate_Registration_fees__c, VAT_Rate__c, VAT_Amount__c, Type__c,
                   Exclude_Payable_VAT_Rate_on_Other_Charge__c
            FROM Customer_Unit_Other_Charges__c WHERE Unit_Parking__c IN :parkingIds WITH SYSTEM_MODE
        ];
    }

    private static void assertActiveInvoices(Set<Id> parkingIds, Integer expectedCount) {
        Map<String, Id> transactionIds = new Map<String, Id>();
        for (Transaction_Type__c txn : [
            SELECT Id, Oracle_Transaction_Type_Name__c FROM Transaction_Type__c WHERE Transaction_Category__c = 'Invoice'
        ]) {
            transactionIds.put(txn.Oracle_Transaction_Type_Name__c, txn.Id);
        }
        List<Invoice__c> invoices = [
            SELECT Id, Customer_Unit__c, Sales_Booking__c, Invoice_Item_type__c, Invoice_Category__c,
                   Transaction_Type__c, Transaction_Type2__c, Additional_Charges__c,
                   Additional_Charges__r.Customer_Unit__c, Additional_Charges__r.Sales_Booking__c,
                   Additional_Charges__r.Amount__c, Additional_Charges__r.Immediate_Registration_fees__c,
                   (SELECT Item_Type__c, Due_Amount_Number__c, VAT__c, VAT_Amount__c, Transaction_Type__c
                    FROM Invoice_Items__r)
            FROM Invoice__c WHERE Additional_Charges__r.Unit_Parking__c IN :parkingIds AND Cancelled__c = false
        ];
        System.assertEquals(expectedCount, invoices.size());
        Set<Id> chargeIds = new Set<Id>();
        for (Invoice__c invoice : invoices) {
            System.assert(chargeIds.add(invoice.Additional_Charges__c), 'Each new charge must have its own invoice.');
            System.assertEquals('Car Park Invoice', invoice.Invoice_Item_type__c);
            System.assertEquals('Actual', invoice.Invoice_Category__c);
            System.assertEquals(invoice.Additional_Charges__r.Customer_Unit__c, invoice.Customer_Unit__c);
            System.assertEquals(invoice.Additional_Charges__r.Sales_Booking__c, invoice.Sales_Booking__c);
            System.assertEquals(transactionIds.get('Car Park Invoice'), invoice.Transaction_Type__c);
            System.assertEquals(transactionIds.get('Oqood Invoice'), invoice.Transaction_Type2__c);
            System.assertEquals(2, invoice.Invoice_Items__r.size());
            for (Invoice_Item__c item : invoice.Invoice_Items__r) {
                if (item.Item_Type__c == 'Car Park Invoice Revenue') {
                    System.assertEquals(invoice.Additional_Charges__r.Amount__c, item.Due_Amount_Number__c);
                    System.assertEquals(5, item.VAT__c);
                    System.assertEquals((item.Due_Amount_Number__c * 0.05).setScale(2, RoundingMode.HALF_UP), item.VAT_Amount__c);
                    System.assertEquals(transactionIds.get('Car Park Invoice'), item.Transaction_Type__c);
                } else {
                    System.assertEquals('Car Park Invoice Payable', item.Item_Type__c);
                    System.assertEquals(invoice.Additional_Charges__r.Immediate_Registration_fees__c, item.Due_Amount_Number__c);
                    System.assertEquals(5, item.VAT__c);
                    System.assertEquals((item.Due_Amount_Number__c * 0.05).setScale(2, RoundingMode.HALF_UP), item.VAT_Amount__c);
                    System.assertEquals(transactionIds.get('Oqood Invoice'), item.Transaction_Type__c);
                }
            }
        }
    }

    @isTest
    static void testSoldInsertCreatesChargeFromUnitParkingAmount() {
        Customer_Unit__c unit = getUnit();
        Unit_Parking__c parking = newUnitParking(unit, 35000, SOLD_STATUS);

        Test.startTest();
        insert parking;
        Test.stopTest();

        List<Customer_Unit_Other_Charges__c> charges = getCharges(new Set<Id>{parking.Id});
        System.assertEquals(1, charges.size());
        System.assertEquals(parking.Id, charges[0].Unit_Parking__c);
        System.assertEquals(null, charges[0].Car_Parking__c, 'New charges must only link to Unit Parking.');
        System.assertEquals(unit.Id, charges[0].Customer_Unit__c);
        System.assertEquals(unit.Sales_Booking__c, charges[0].Sales_Booking__c);
        System.assertEquals('Additional Car Parking Fees', charges[0].Charges_Name__c);
        System.assertEquals('Amount', charges[0].Type__c);
        System.assertEquals(33653.85, charges[0].Amount__c, 'Revenue must exclude the 4% fee already included in the Unit Parking amount.');
        System.assertEquals(1346.15, charges[0].Immediate_Registration_fees__c);
        System.assertEquals(parking.Amount_Excl_VAT__c, charges[0].Amount__c + charges[0].Immediate_Registration_fees__c);
        System.assertEquals(5, charges[0].VAT_Rate__c);
        System.assertEquals(1750, charges[0].VAT_Amount__c);
        System.assertEquals(false, charges[0].Exclude_Payable_VAT_Rate_on_Other_Charge__c);
        assertActiveInvoices(new Set<Id>{parking.Id}, 1);
    }

    @isTest
    static void testSoldTransitionRequiresAdditionalClassification() {
        Customer_Unit__c unit = getUnit();
        Unit_Parking__c parking = newUnitParking(unit, 30000, 'Allocated');
        insert parking;
        System.assertEquals(0, getCharges(new Set<Id>{parking.Id}).size());

        Test.startTest();
        update new Unit_Parking__c(Id = parking.Id, Car_Parking_Status__c = SOLD_STATUS);
        Test.stopTest();

        System.assertEquals(1, getCharges(new Set<Id>{parking.Id}).size());
        assertActiveInvoices(new Set<Id>{parking.Id}, 1);
    }

    @isTest
    static void testStandardAndBlankSoldInsertAndUpdateCreateNoCharges() {
        Customer_Unit__c unit = getUnit();
        Unit_Parking__c standardSold = newUnitParking(unit, 30000, SOLD_STATUS);
        standardSold.Parking_Classification__c = 'Standard';
        Unit_Parking__c blankSold = newUnitParking(unit, 30000, SOLD_STATUS);
        blankSold.Parking_Classification__c = null;
        Unit_Parking__c standardAllocated = newUnitParking(unit, 30000, 'Allocated');
        standardAllocated.Parking_Classification__c = 'Standard';
        Unit_Parking__c blankAllocated = newUnitParking(unit, 30000, 'Allocated');
        blankAllocated.Parking_Classification__c = null;
        List<Unit_Parking__c> parkings = new List<Unit_Parking__c>{
            standardSold, blankSold, standardAllocated, blankAllocated
        };

        Test.startTest();
        insert parkings;
        update new List<Unit_Parking__c>{
            new Unit_Parking__c(Id = standardAllocated.Id, Car_Parking_Status__c = SOLD_STATUS),
            new Unit_Parking__c(Id = blankAllocated.Id, Car_Parking_Status__c = SOLD_STATUS)
        };
        Test.stopTest();

        Set<Id> parkingIds = new Map<Id, Unit_Parking__c>(parkings).keySet();
        System.assertEquals(0, getCharges(parkingIds).size());
        assertActiveInvoices(parkingIds, 0);
        System.assertEquals(4, [SELECT COUNT() FROM Unit_Parking__c
            WHERE Id IN :parkingIds AND Car_Parking_Status__c = :SOLD_STATUS]);
    }

    @isTest
    static void testClassificationChangeWhileSoldDoesNotCreateCharge() {
        Customer_Unit__c unit = getUnit();
        Unit_Parking__c parking = newUnitParking(unit, 30000, SOLD_STATUS);
        parking.Parking_Classification__c = 'Standard';
        insert parking;

        Test.startTest();
        update new Unit_Parking__c(Id = parking.Id, Parking_Classification__c = 'Additional');
        Test.stopTest();

        List<Customer_Unit_Other_Charges__c> charges = getCharges(new Set<Id>{parking.Id});
        System.assertEquals(0, charges.size());
        assertActiveInvoices(new Set<Id>{parking.Id}, 0);
    }

    @isTest
    static void testOrdinarySoldEditDoesNotCreateOrUpdateCharge() {
        Customer_Unit__c unit = getUnit();
        Unit_Parking__c parking = newUnitParking(unit, 30000, SOLD_STATUS);
        insert parking;
        Id originalChargeId = getCharges(new Set<Id>{parking.Id})[0].Id;

        Test.startTest();
        update new Unit_Parking__c(Id = parking.Id, Amount_Excl_VAT__c = 35000);
        Test.stopTest();

        List<Customer_Unit_Other_Charges__c> charges = getCharges(new Set<Id>{parking.Id});
        System.assertEquals(1, charges.size());
        System.assertEquals(originalChargeId, charges[0].Id);
        System.assertEquals(28846.15, charges[0].Amount__c);
        System.assertEquals(1153.85, charges[0].Immediate_Registration_fees__c);
        assertActiveInvoices(new Set<Id>{parking.Id}, 1);
    }

    @isTest
    static void testBulkSoldTransitionCreatesChargePerUnitParking() {
        Customer_Unit__c firstUnit = getUnit();
        Customer_Unit__c secondUnit = [SELECT Id, Project__c, Sales_Booking__c FROM Customer_Unit__c WHERE Name = 'Unit Parking CU-B'];
        List<Unit_Parking__c> parkings = new List<Unit_Parking__c>{
            newUnitParking(firstUnit, 30000, 'Allocated'), newUnitParking(firstUnit, 35000, 'Allocated'),
            newUnitParking(secondUnit, 40000, 'Allocated')
        };
        insert parkings;
        List<Unit_Parking__c> updates = new List<Unit_Parking__c>();
        for (Unit_Parking__c parking : parkings) {
            updates.add(new Unit_Parking__c(Id = parking.Id, Car_Parking_Status__c = SOLD_STATUS));
        }

        Test.startTest();
        update updates;
        Test.stopTest();

        Set<Id> parkingIds = new Map<Id, Unit_Parking__c>(parkings).keySet();
        List<Customer_Unit_Other_Charges__c> charges = getCharges(parkingIds);
        System.assertEquals(3, charges.size());
        Set<Id> chargedParkings = new Set<Id>();
        for (Customer_Unit_Other_Charges__c charge : charges) {
            System.assert(chargedParkings.add(charge.Unit_Parking__c));
            System.assertEquals(null, charge.Car_Parking__c);
        }
        System.assertEquals(parkingIds, chargedParkings);
        assertActiveInvoices(parkingIds, 3);
    }

    @isTest
    static void testResoldUnitParkingCreatesNewChargeAndCreditMemo() {
        Customer_Unit__c unit = getUnit();
        Unit_Parking__c parking = newUnitParking(unit, 30000, SOLD_STATUS);
        insert parking;
        Id oldChargeId = getCharges(new Set<Id>{parking.Id})[0].Id;
        Invoice__c originalInvoice = [SELECT Id FROM Invoice__c WHERE Additional_Charges__c = :oldChargeId];

        Test.startTest();
        update new Unit_Parking__c(Id = parking.Id, Car_Parking_Status__c = CANCELLED_BIN_STATUS);
        update new Unit_Parking__c(Id = parking.Id, Car_Parking_Status__c = SOLD_STATUS, Amount_Excl_VAT__c = 35000);
        Test.stopTest();

        List<Customer_Unit_Other_Charges__c> charges = getCharges(new Set<Id>{parking.Id});
        System.assertEquals(2, charges.size(), 'Every new Sold event must create a fresh charge.');
        for (Customer_Unit_Other_Charges__c charge : charges) {
            Boolean isOriginal = charge.Id == oldChargeId;
            System.assertEquals(isOriginal ? 28846.15 : 33653.85, charge.Amount__c);
            System.assertEquals(isOriginal ? 1153.85 : 1346.15, charge.Immediate_Registration_fees__c);
            System.assertEquals(null, charge.Car_Parking__c);
        }
        System.assertEquals(true, [SELECT Cancelled__c FROM Invoice__c WHERE Id = :originalInvoice.Id].Cancelled__c);
        assertActiveInvoices(new Set<Id>{parking.Id}, 1);
        List<Credit_Memo__c> memos = [
            SELECT Id, Applied_Amount_Number__c, Credit_Amount_Number__c, VAT__c, VAT_Amount__c,
                   Transaction_Type__r.Oracle_Transaction_Type_Name__c,
                   Transaction_Type_2__r.Oracle_Transaction_Type_Name__c
            FROM Credit_Memo__c WHERE Invoice__c = :originalInvoice.Id
        ];
        System.assertEquals(1, memos.size());
        System.assertEquals(31500, memos[0].Applied_Amount_Number__c);
        System.assertEquals(30000, memos[0].Credit_Amount_Number__c);
        System.assertEquals(5, memos[0].VAT__c);
        System.assertEquals(1500, memos[0].VAT_Amount__c);
        System.assertEquals('Car Park Invoice', memos[0].Transaction_Type__r.Oracle_Transaction_Type_Name__c);
        System.assertEquals('Oqood Invoice', memos[0].Transaction_Type_2__r.Oracle_Transaction_Type_Name__c);
        List<Credit_Memo_Item__c> items = [SELECT Item_Type__c, Amount__c, VAT__c, VAT_Amount__c,
            Transaction_Type__r.Oracle_Transaction_Type_Name__c FROM Credit_Memo_Item__c WHERE Credit_Memo__c = :memos[0].Id];
        System.assertEquals(2, items.size());
        for (Credit_Memo_Item__c item : items) {
            Boolean isRevenue = item.Item_Type__c == 'Car Park Invoice Revenue';
            System.assertEquals(isRevenue ? 28846.15 : 1153.85, item.Amount__c.setScale(2, RoundingMode.HALF_UP));
            System.assertEquals(5, item.VAT__c);
            System.assertEquals(isRevenue ? 1442.31 : 57.69, item.VAT_Amount__c.setScale(2, RoundingMode.HALF_UP));
            System.assertEquals(isRevenue ? 'Car Park Invoice' : 'Oqood Invoice', item.Transaction_Type__r.Oracle_Transaction_Type_Name__c);
        }
    }

    @isTest
    static void testSameCarAndCuStillCreatesNewChargeForNewUnitParking() {
        Customer_Unit__c unit = getUnit();
        Unit_Parking__c first = newUnitParking(unit, 30000, SOLD_STATUS);
        insert first;
        Unit_Parking__c second = new Unit_Parking__c(
            Car_Parking__c = first.Car_Parking__c, Customer_Unit__c = unit.Id,
            Amount_Excl_VAT__c = 30000, Car_Parking_Status__c = SOLD_STATUS, Parking_Classification__c = 'Additional', VAT__c = 5
        );

        Test.startTest();
        insert second;
        Test.stopTest();

        System.assertEquals(2, getCharges(new Set<Id>{first.Id, second.Id}).size());
        assertActiveInvoices(new Set<Id>{first.Id, second.Id}, 2);
    }

    @isTest
    static void testCancellationOnlyAffectsSelectedUnitParking() {
        Customer_Unit__c unit = getUnit();
        Unit_Parking__c first = newUnitParking(unit, 30000, SOLD_STATUS);
        Unit_Parking__c second = new Unit_Parking__c(
            Car_Parking__c = first.Car_Parking__c, Customer_Unit__c = unit.Id,
            Amount_Excl_VAT__c = 40000, Car_Parking_Status__c = SOLD_STATUS, Parking_Classification__c = 'Additional', VAT__c = 5
        );
        insert new List<Unit_Parking__c>{first, second};

        Test.startTest();
        update new Unit_Parking__c(Id = first.Id, Car_Parking_Status__c = CANCELLED_BIN_STATUS, Parking_Classification__c = 'Standard');
        update new Unit_Parking__c(Id = first.Id, Amount_Excl_VAT__c = 31000);
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM Invoice__c
            WHERE Additional_Charges__r.Unit_Parking__c = :first.Id AND Cancelled__c = true]);
        assertActiveInvoices(new Set<Id>{second.Id}, 1);
        System.assertEquals(1, [SELECT COUNT() FROM Credit_Memo__c
            WHERE Invoice__r.Additional_Charges__r.Unit_Parking__c = :first.Id], 'Ordinary edits in Cancelled Bin must not cancel again.');
        System.assertEquals(0, [SELECT COUNT() FROM Credit_Memo__c
            WHERE Invoice__r.Additional_Charges__r.Unit_Parking__c = :second.Id]);
    }

    @isTest
    static void testReleasedToCanceledBinCancelsInvoice() {
        Customer_Unit__c unit = getUnit();
        Unit_Parking__c parking = newUnitParking(unit, 30000, SOLD_STATUS);
        insert parking;
        update new Unit_Parking__c(Id = parking.Id, Car_Parking_Status__c = 'Released');

        Test.startTest();
        update new Unit_Parking__c(Id = parking.Id, Car_Parking_Status__c = CANCELLED_BIN_STATUS);
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM Invoice__c
            WHERE Additional_Charges__r.Unit_Parking__c = :parking.Id AND Cancelled__c = true]);
        System.assertEquals(1, [SELECT COUNT() FROM Credit_Memo__c
            WHERE Invoice__r.Additional_Charges__r.Unit_Parking__c = :parking.Id]);
    }

    @isTest
    static void testCancelledBookingSkipsInvoiceCancellation() {
        Customer_Unit__c template = getUnit();
        Sales_Booking__c booking = new Sales_Booking__c(Project__c = template.Project__c, Deal_Status__c = 'Cancelled');
        insert booking;
        Customer_Unit__c unit = new Customer_Unit__c(
            Name = 'Cancelled Booking CU', Project__c = template.Project__c, Sales_Booking__c = booking.Id
        );
        insert unit;
        Unit_Parking__c parking = newUnitParking(unit, 30000, SOLD_STATUS);
        insert parking;

        Test.startTest();
        update new Unit_Parking__c(Id = parking.Id, Car_Parking_Status__c = CANCELLED_BIN_STATUS);
        Test.stopTest();

        assertActiveInvoices(new Set<Id>{parking.Id}, 1);
        System.assertEquals(0, [SELECT COUNT() FROM Credit_Memo__c WHERE Customer_Unit__c = :unit.Id]);
    }

    @isTest
    static void testMissingCustomerUnitReturnsRecordError() {
        Unit_Parking__c parking = new Unit_Parking__c(
            Amount_Excl_VAT__c = 30000, Car_Parking_Status__c = SOLD_STATUS, Parking_Classification__c = 'Additional'
        );

        Test.startTest();
        Integer dmlCount = Limits.getDmlStatements();
        UnitParkingTriggerHelper.handleAfterSave(new List<Unit_Parking__c>{parking}, null);

        System.assertEquals(true, parking.hasErrors());
        System.assert(parking.getErrors()[0].getMessage().contains('Customer Unit'));
        System.assertEquals(dmlCount, Limits.getDmlStatements());
        Test.stopTest();
    }

    @isTest
    static void testCancellationWithoutInvoiceDoesNotBlockSave() {
        Customer_Unit__c unit = getUnit();
        Unit_Parking__c parking = newUnitParking(unit, null, 'Allocated');
        insert parking;

        Test.startTest();
        update new Unit_Parking__c(Id = parking.Id, Car_Parking_Status__c = CANCELLED_BIN_STATUS);
        Test.stopTest();

        System.assertEquals(CANCELLED_BIN_STATUS, [SELECT Car_Parking_Status__c FROM Unit_Parking__c WHERE Id = :parking.Id].Car_Parking_Status__c);
        System.assertEquals(0, getCharges(new Set<Id>{parking.Id}).size());
    }

    @isTest
    static void testMissingAmountBlocksSoldInsertAndUpdate() {
        Customer_Unit__c unit = getUnit();
        Unit_Parking__c existing = newUnitParking(unit, null, 'Allocated');
        insert existing;
        Unit_Parking__c newSold = newUnitParking(unit, null, SOLD_STATUS);

        Test.startTest();
        Database.SaveResult insertResult = Database.insert(newSold, false);
        Database.SaveResult updateResult = Database.update(
            new Unit_Parking__c(Id = existing.Id, Car_Parking_Status__c = SOLD_STATUS), false
        );
        Test.stopTest();

        for (Database.SaveResult result : new List<Database.SaveResult>{insertResult, updateResult}) {
            System.assertEquals(false, result.isSuccess());
            System.assert(result.getErrors()[0].getMessage().contains('Unit Parking Amount'), result.getErrors()[0].getMessage());
        }
        System.assertEquals('Allocated', [SELECT Car_Parking_Status__c FROM Unit_Parking__c WHERE Id = :existing.Id].Car_Parking_Status__c);
        System.assertEquals(0, [SELECT COUNT() FROM Customer_Unit_Other_Charges__c WHERE Customer_Unit__c = :unit.Id]);
    }

    @isTest
    static void testInvoiceFailureRollsBackSoldInsertAndUpdate() {
        Customer_Unit__c unit = getUnit();
        Unit_Parking__c existing = newUnitParking(unit, 30000, 'Allocated');
        insert existing;
        Unit_Parking__c newSold = newUnitParking(unit, 35000, SOLD_STATUS);
        update new GL_Period_Master__c(Id = [SELECT Id FROM GL_Period_Master__c LIMIT 1].Id, Status__c = 'Closed');

        Test.startTest();
        Database.SaveResult insertResult = Database.insert(newSold, false);
        Database.SaveResult updateResult = Database.update(
            new Unit_Parking__c(Id = existing.Id, Car_Parking_Status__c = SOLD_STATUS), false
        );
        Test.stopTest();

        for (Database.SaveResult result : new List<Database.SaveResult>{insertResult, updateResult}) {
            System.assertEquals(false, result.isSuccess());
            System.assert(result.getErrors()[0].getMessage().contains('Unable to create Car Park Invoice'), result.getErrors()[0].getMessage());
        }
        System.assertEquals('Allocated', [SELECT Car_Parking_Status__c FROM Unit_Parking__c WHERE Id = :existing.Id].Car_Parking_Status__c);
        System.assertEquals(1, [SELECT COUNT() FROM Unit_Parking__c WHERE Customer_Unit__c = :unit.Id]);
        System.assertEquals(0, [SELECT COUNT() FROM Customer_Unit_Other_Charges__c WHERE Customer_Unit__c = :unit.Id]);
        System.assertEquals(0, [SELECT COUNT() FROM Invoice__c WHERE Customer_Unit__c = :unit.Id]);
    }

    @isTest
    static void testCancellationFailureRollsBackUnitParkingAndInvoice() {
        Customer_Unit__c unit = getUnit();
        Unit_Parking__c parking = newUnitParking(unit, 30000, SOLD_STATUS);
        insert parking;
        update new GL_Period_Master__c(Id = [SELECT Id FROM GL_Period_Master__c LIMIT 1].Id, Status__c = 'Closed');

        Test.startTest();
        Database.SaveResult result = Database.update(
            new Unit_Parking__c(Id = parking.Id, Car_Parking_Status__c = CANCELLED_BIN_STATUS), false
        );
        Test.stopTest();

        System.assertEquals(false, result.isSuccess());
        System.assert(result.getErrors()[0].getMessage().contains('Unable to cancel Car Park Invoice'), result.getErrors()[0].getMessage());
        System.assertEquals(SOLD_STATUS, [SELECT Car_Parking_Status__c FROM Unit_Parking__c WHERE Id = :parking.Id].Car_Parking_Status__c);
        assertActiveInvoices(new Set<Id>{parking.Id}, 1);
        System.assertEquals(0, [SELECT COUNT() FROM Credit_Memo__c WHERE Customer_Unit__c = :unit.Id]);
    }

    @isTest
    static void testRegistrationFeeRoundsHalfUp() {
        System.assertEquals(4, Decimal.valueOf(
            AppSetting__mdt.getInstance('Unit_Parking_Registration_Fee_Percent').TextValue__c
        ), 'The deployed registration fee configuration must be 4% for these split expectations.');
        Customer_Unit__c unit = getUnit();
        Unit_Parking__c parking = newUnitParking(unit, 35000.29, SOLD_STATUS);

        Test.startTest();
        insert parking;
        Test.stopTest();

        List<Customer_Unit_Other_Charges__c> charges = getCharges(new Set<Id>{parking.Id});
        System.assertEquals(1346.16, charges[0].Immediate_Registration_fees__c);
        System.assertEquals(33654.13, charges[0].Amount__c);
        System.assertEquals(35000.29, charges[0].Amount__c + charges[0].Immediate_Registration_fees__c);
        assertActiveInvoices(new Set<Id>{parking.Id}, 1);
    }

    @isTest
    static void testVatComesFromEachUnitParking() {
        Customer_Unit__c unit = getUnit();
        Unit_Parking__c taxable = newUnitParking(unit, 30000, SOLD_STATUS);
        taxable.VAT__c = 7;
        Unit_Parking__c zeroRated = newUnitParking(unit, 30000, SOLD_STATUS);
        zeroRated.VAT__c = 0;

        Test.startTest();
        insert new List<Unit_Parking__c>{taxable, zeroRated};
        Test.stopTest();

        Set<Id> parkingIds = new Set<Id>{taxable.Id, zeroRated.Id};
        List<Customer_Unit_Other_Charges__c> charges = getCharges(parkingIds);
        System.assertEquals(2, charges.size());
        for (Customer_Unit_Other_Charges__c charge : charges) {
            Decimal expectedRate = charge.Unit_Parking__c == taxable.Id ? 7 : 0;
            System.assertEquals(expectedRate, charge.VAT_Rate__c);
            System.assertEquals(30000 * expectedRate / 100, charge.VAT_Amount__c);
        }
        List<Invoice_Item__c> items = [
            SELECT VAT__c, VAT_Amount__c, Due_Amount_Number__c,
                   Invoice__r.Additional_Charges__r.Unit_Parking__c
            FROM Invoice_Item__c
            WHERE Invoice__r.Additional_Charges__r.Unit_Parking__c IN :parkingIds
        ];
        System.assertEquals(4, items.size());
        for (Invoice_Item__c item : items) {
            Decimal expectedRate = item.Invoice__r.Additional_Charges__r.Unit_Parking__c == taxable.Id ? 7 : 0;
            System.assertEquals(expectedRate, item.VAT__c);
            System.assertEquals((item.Due_Amount_Number__c * expectedRate / 100)
                .setScale(2, RoundingMode.HALF_UP), item.VAT_Amount__c);
        }
    }

    @isTest
    static void testEmptyAndUnchangedInputsDoNotPerformDml() {
        Test.startTest();
        Integer queryCount = Limits.getQueries();
        Integer dmlCount = Limits.getDmlStatements();
        UnitParkingTriggerHelper.handleAfterSave(null, null);
        UnitParkingTriggerHelper.handleAfterSave(new List<Unit_Parking__c>(), null);
        UnitParkingTriggerHelper.handleAfterSave(
            new List<Unit_Parking__c>{new Unit_Parking__c(Car_Parking_Status__c = 'Allocated')}, null
        );
        UnitParkingTriggerHandler handler = new UnitParkingTriggerHandler();
        handler.executeBeforeInsertTrigger(new List<SObject>());
        handler.executeBeforeUpdateTrigger(new List<SObject>(), new Map<Id, SObject>(), new Map<Id, SObject>());
        handler.executeBeforeDeleteTrigger(new Map<Id, SObject>());
        handler.executeAfterDeleteTrigger(new Map<Id, SObject>());
        System.assertEquals(queryCount, Limits.getQueries());
        System.assertEquals(dmlCount, Limits.getDmlStatements());
        Test.stopTest();
    }
}
