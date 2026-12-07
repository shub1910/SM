@isTest
public class CRMPaymentExtensionControllerTest {
	@isTest
    static void testGetInitValues(){
        Account account = TestDataFactoryClass.getAccount();
        
        Building__c testBuilding = new Building__c(Name = 'Test Building', Penalty__c = 10.5);
        insert testBuilding;
        
        Sales_Booking__c testBooking = new Sales_Booking__c();
        insert testBooking;
        
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Account__c = account.Id,
            Sales_Booking__c = testBooking.Id,
            Building__c = testBuilding.Id
        );
        insert testUnit;
        
        Selected_Payment_Plan__c testPaymentPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = testUnit.Id,
            Is_Active__c = true
        );
        insert testPaymentPlan;

        Payment_Line_Item__c paymentLineItem = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = testPaymentPlan.Id,
            Payment_Date__c = Date.today().addDays(30),
            Percent__c = 10
        );
        insert paymentLineItem;
        
        CRMPaymentExtensionController.InitValues result = CRMPaymentExtensionController.getInitValues(account.Id, testUnit.Id);

        System.assertEquals('success', result.status);
        System.assertEquals(testBooking.Id, result.bookingId);
        System.assertEquals(testUnit.Id, result.unitId);
        System.assert(result.paymentTerms.size() > 0, 'Payment terms should not be empty.');
        System.assertEquals(10.5, result.penaltyPercent);
    }
    @isTest
    static void testCreatePaymentPlanItems(){
        Account account = TestDataFactoryClass.getAccount();
        
        Building__c testBuilding = new Building__c(Name = 'Test Building', Penalty__c = 10.5);
        insert testBuilding;
        
        Sales_Booking__c testBooking = new Sales_Booking__c();
        insert testBooking;
        
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Account__c = account.id, 
            Selling_Price_Number__c = 500000,
            Sales_Booking__c = testBooking.Id
        );
        insert testUnit;

        Selected_Payment_Plan__c testPaymentPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = testUnit.Id
        );
        insert testPaymentPlan;
		List<CreateEarlySettlementController.CompactPaymentTermWrapper> paymentTerms = new List<CreateEarlySettlementController.CompactPaymentTermWrapper>();
        CreateEarlySettlementController.CompactPaymentTermWrapper term = new CreateEarlySettlementController.CompactPaymentTermWrapper();
        term.SPDate = Date.today().addDays(30);
        term.SPName = 'Installment 1';
        term.SPPercent = 10;
        term.SPPayment_Milestone = null;
        term.DueType = 'Date Based';
        term.isInvoiceGenerated = false;

    	paymentTerms.add(term);

        String paymentTermsStr = JSON.serialize(paymentTerms);

        Map<String, Object> result = CRMPaymentExtensionController.createPaymentPlanItems(
            paymentTermsStr,
            null, 
            testBooking.id, 
            testUnit.Id,
            testPaymentPlan.Id
        );
        
    }
}