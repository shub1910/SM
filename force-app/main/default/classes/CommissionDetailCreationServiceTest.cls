@isTest
private class CommissionDetailCreationServiceTest {

    @testSetup
    static void setupData() {
        Sales_Booking__c booking = new Sales_Booking__c(
            Deal_Type__c = 'Direct Sale',
            Deal_Submission_Date__c = Date.today()
        );
        insert booking;

        Customer_Unit__c unit = new Customer_Unit__c(
            Name = 'Commission Service Test Unit',
            Sales_Booking__c = booking.Id,
            Selling_Price_Number__c = 1000000,
            VAT_Amount__c = 0,
            Down_payment_amount__c = 200000,
            Realise_Collection__c = 250000,
            Discount_Amount_Number__c = 0
        );
        insert unit;
    }

    @isTest
    static void createsInternalCommissionAndPreventsAutomaticDuplicate() {
        Customer_Unit__c unit = [
            SELECT Id
            FROM Customer_Unit__c
            WHERE Name = 'Commission Service Test Unit'
            LIMIT 1
        ];

        Test.startTest();
        List<Commission_Detail__c> created = CommissionDetailCreationService.createCommissionDetails(
            new List<Id>{ unit.Id },
            null,
            false
        );
        List<Commission_Detail__c> duplicateAttempt = CommissionDetailCreationService.createCommissionDetails(
            new List<Id>{ unit.Id },
            null,
            false
        );
        Test.stopTest();

        System.assertEquals(1, created.size(), 'The first automatic request should create one CD');
        System.assertEquals(0, duplicateAttempt.size(), 'The automatic path should not create a duplicate CD');

        Commission_Detail__c detail = [
            SELECT RecordType.DeveloperName,
                Approval_Status__c,
                Commission_Category__c,
                Customer_Unit__c,
                Sales_Booking__c,
                Payment_Status__c,
                Status__c,
                Submit_for_Approval__c,
                Commission_Release_Percent__c,
                Parent_Commission_Detail__c
            FROM Commission_Detail__c
            WHERE Id = :created[0].Id
        ];
        System.assertEquals('Internal_Commission', detail.RecordType.DeveloperName);
        System.assertEquals('New', detail.Approval_Status__c);
        System.assertEquals('Internal Commission', detail.Commission_Category__c);
        System.assertEquals(unit.Id, detail.Customer_Unit__c);
        System.assertEquals('Unpaid', detail.Payment_Status__c);
        System.assertEquals('Actual', detail.Status__c);
        System.assertEquals(true, detail.Submit_for_Approval__c);
        System.assertEquals(100, detail.Commission_Release_Percent__c);
        System.assertEquals(null, detail.Parent_Commission_Detail__c);
        System.assertEquals(
            true,
            [SELECT CD_Created__c FROM Customer_Unit__c WHERE Id = :unit.Id].CD_Created__c,
            'The Customer Unit should be marked after CD creation'
        );
    }

    @isTest
    static void createsManualCommissionWithParentAndReleasePercent() {
        Customer_Unit__c unit = [
            SELECT Id
            FROM Customer_Unit__c
            WHERE Name = 'Commission Service Test Unit'
            LIMIT 1
        ];

        List<Commission_Detail__c> original = CommissionDetailCreationService.createCommissionDetails(
            new List<Id>{ unit.Id },
            null,
            false
        );
        update new Commission_Detail__c(
            Id = original[0].Id,
            React_Rule_Id__c = 'RULE-TEST-001'
        );

        Test.startTest();
        List<Commission_Detail__c> manual = CommissionDetailCreationService.createCommissionDetails(
            new List<Id>{ unit.Id },
            new Map<Id, Decimal>{ unit.Id => 40 },
            true
        );
        Test.stopTest();

        System.assertEquals(1, manual.size(), 'The manual path should allow another CD');
        Commission_Detail__c manualDetail = [
            SELECT Parent_Commission_Detail__c,
                Parent_Commission_Detail__r.React_Rule_Id__c,
                Commission_Release_Percent__c
            FROM Commission_Detail__c
            WHERE Id = :manual[0].Id
        ];
        System.assertEquals(original[0].Id, manualDetail.Parent_Commission_Detail__c);
        System.assertEquals('RULE-TEST-001', manualDetail.Parent_Commission_Detail__r.React_Rule_Id__c);
        System.assertEquals(40, manualDetail.Commission_Release_Percent__c);
    }

    @isTest
    static void returnsEmptyForMissingCustomerUnits() {
        Test.startTest();
        List<Commission_Detail__c> nullInput = CommissionDetailCreationService.createCommissionDetails(
            null,
            null,
            false
        );
        List<Commission_Detail__c> emptyInput = CommissionDetailCreationService.createCommissionDetails(
            new List<Id>(),
            null,
            false
        );
        Test.stopTest();

        System.assertEquals(0, nullInput.size());
        System.assertEquals(0, emptyInput.size());
    }
}
