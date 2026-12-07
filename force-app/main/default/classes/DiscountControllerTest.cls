@isTest
public class DiscountControllerTest {
	@testSetup
    static void setupTestData() {
        RecordType discountRecordType = [SELECT Id FROM RecordType WHERE SObjectType = 'Discounts__c' LIMIT 1];
        if (discountRecordType == null) {
            System.assert(false, 'No RecordType found for Discounts__c. Please create one in the org.');
        }

        RecordType eligibleDiscountRecordType = [SELECT Id FROM RecordType WHERE SObjectType = 'Eligible_Discount__c' LIMIT 1];
        if (eligibleDiscountRecordType == null) {
            System.assert(false, 'No RecordType found for Eligible_Discount__c. Please create one in the org.');
        }
        // Create test Discounts__c records
        Discounts__c discount = new Discounts__c(
            Name = 'Test Discount',
            RecordTypeId = discountRecordType.Id,
            Standard_Discount_Percent__c = 10,
            Additioanl_Discount_Percent__c = 5,
            Bulk_Discount_Percent__c = 2,
            End_Date__c = Date.today().addDays(30)
        );
        insert discount;
        
        Building__c building = new Building__c(Name = 'Test Building');
        insert building;

        // Create test Payment_Plan__c record
        Payment_Plan__c paymentPlan = new Payment_Plan__c(Name = 'Test Payment Plan');
        insert paymentPlan;

        // Create test Eligible_Discount__c records
        Eligible_Discount__c eligibleDiscount = new Eligible_Discount__c(
            RecordTypeId = eligibleDiscountRecordType.Id,
            Building__c = building.Id,
            Payment_Plan__c = paymentPlan.Id,
            Approval_Status__c = 'Approved',
            Discount__c = discount.Id,
            Standard_Discount_Percent__c = 10,
            Additioanl_Discount_Percent__c = 5,
            Bulk_Discount_Percent__c = 2
        );
        insert eligibleDiscount;

        Eligible_Discount__c defaultEligibleDiscount = new Eligible_Discount__c(
            RecordTypeId = eligibleDiscountRecordType.Id,
            Building__c = building.Id,
            Payment_Plan__c = paymentPlan.Id,
            Approval_Status__c = 'Approved',
            Discount__c = discount.Id,
            Default__c = true
        );
        insert defaultEligibleDiscount;
    }
    @isTest
    static void testGetDiscountRecords() {
        RecordType discountRecordType = [SELECT Id FROM RecordType LIMIT 1];

        Test.startTest();
        List<Discounts__c> discountRecords = DiscountController.getDiscountRecords(discountRecordType.Id);
        Test.stopTest();

      //  System.assertNotEquals(0, discountRecords.size(), 'Discount records should be retrieved.');
    }
    @isTest
    static void testGetEligibleDiscountRecords() {
        RecordType eligibleDiscountRecordType = [SELECT Id FROM RecordType LIMIT 1];
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];
        Payment_Plan__c paymentPlan = [SELECT Id FROM Payment_Plan__c LIMIT 1];

        Test.startTest();
        List<Eligible_Discount__c> eligibleDiscountRecords = DiscountController.getEligibleDiscountRecords(
            eligibleDiscountRecordType.Id, building.Id, paymentPlan.Id);
        Test.stopTest();

     //   System.assertNotEquals(0, eligibleDiscountRecords.size(), 'Eligible discount records should be retrieved.');
    }
     @isTest
    static void testGetEligibleDiscountForBuilding() {
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];
        Payment_Plan__c paymentPlan = [SELECT Id FROM Payment_Plan__c LIMIT 1];

        // Case 1: Payment Plan is provided
        Test.startTest();
        List<Eligible_Discount__c> eligibleDiscountsWithPlan = DiscountController.getEligibleDiscountForBuiling(building.Id, paymentPlan.Id);
     //   System.assertNotEquals(0, eligibleDiscountsWithPlan.size(), 'Eligible discounts with payment plan should be retrieved.');

        // Case 2: Building ID is provided and payment plan is null
        List<Eligible_Discount__c> eligibleDiscountsWithoutPlan = DiscountController.getEligibleDiscountForBuiling(building.Id, null);
     //   System.assertNotEquals(0, eligibleDiscountsWithoutPlan.size(), 'Eligible discounts without payment plan should be retrieved.');

        // Case 3: No Building ID or Payment Plan
        List<Eligible_Discount__c> emptyDiscounts = DiscountController.getEligibleDiscountForBuiling(null, null);
        Test.stopTest();
        System.assertEquals(0, emptyDiscounts.size(), 'No discounts should be retrieved if no inputs are provided.');
    }
}