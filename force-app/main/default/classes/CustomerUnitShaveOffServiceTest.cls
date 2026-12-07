@isTest
public class CustomerUnitShaveOffServiceTest {
    
    private static final Date RESERVATION_DATE = Date.newInstance(2026, 10, 31);
    
    private static Customer_Unit__c createCustomerUnitWithBooking() {
        Project__c project = new Project__c(Name = 'Test Project');
        insert project;
        
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Project__c = project.Id,
            Deal_Submission_Date__c = RESERVATION_DATE
        );
        insert salesBooking;
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id,
            Unit_Price_Number__c = 1000000,
            Selling_Price_Number__c = 1000000,
            Status__c = 'Sold'
        );
        insert customerUnit;
        
        return customerUnit;
    }
    
    /** Creates a plan whose terms have the given dates and no percent. */
    private static Selected_Payment_Plan__c createPlanWithPaymentDates(Id customerUnitId, Boolean isActive, List<Date> paymentDates) {
        return createPlan(customerUnitId, isActive, paymentDates, null);
    }
    
    /** Creates a plan; percents is matched to paymentDates by index (null list or null entry = no percent). */
    private static Selected_Payment_Plan__c createPlan(Id customerUnitId, Boolean isActive,
                                                       List<Date> paymentDates, List<Decimal> percents) {
                                                           Customer_Unit__c customerUnit = [
                                                               SELECT Sales_Booking__c
                                                               FROM Customer_Unit__c
                                                               WHERE Id = :customerUnitId
                                                           ];
                                                           
                                                           Selected_Payment_Plan__c selectedPaymentPlan = new Selected_Payment_Plan__c(
                                                               Customer_Unit__c = customerUnitId,
                                                               Sales_Booking__c = customerUnit.Sales_Booking__c,
                                                               Is_Active__c = isActive
                                                           );
                                                           insert selectedPaymentPlan;
                                                           
                                                           List<Payment_Line_Item__c> paymentLineItems = new List<Payment_Line_Item__c>();
                                                           for (Integer i = 0; i < paymentDates.size(); i++) {
                                                               Payment_Line_Item__c item = new Payment_Line_Item__c(
                                                                   Selected_Payment_Plan__c = selectedPaymentPlan.Id,
                                                                   Payment_Date__c = paymentDates[i]
                                                               );
                                                               if (percents != null && percents[i] != null) {
                                                                   item.Percent__c = percents[i];
                                                               }
                                                               paymentLineItems.add(item);
                                                           }
                                                           insert paymentLineItems;
                                                           
                                                           return selectedPaymentPlan;
                                                       }
    
    private static Boolean shaveOffFor(Id customerUnitId) {
        return CustomerUnitShaveOffService.getShaveOffByCustomerUnit(new Set<Id>{ customerUnitId }).get(customerUnitId);
    }
    
    private static List<Date> continuousPaymentDates() {
        return new List<Date>{
            Date.newInstance(2026, 10, 31),
                Date.newInstance(2026, 11, 30),
                Date.newInstance(2026, 12, 15),
                Date.newInstance(2027, 1, 5),
                Date.newInstance(2027, 2, 28),
                Date.newInstance(2027, 3, 10),
                Date.newInstance(2027, 4, 1),
                Date.newInstance(2027, 5, 20),
                Date.newInstance(2027, 6, 30),
                Date.newInstance(2027, 7, 15),
                Date.newInstance(2027, 8, 31),
                Date.newInstance(2027, 9, 1)
                };
                    }
    
    // ------------------------------------------------------------------
    // Continuous plans (no gaps)
    // ------------------------------------------------------------------
    
    @isTest
    static void testContinuousTwelveMonthsReturnsFalse() {
        Customer_Unit__c customerUnit = createCustomerUnitWithBooking();
        createPlanWithPaymentDates(customerUnit.Id, true, continuousPaymentDates());
        
        System.assertEquals(false, shaveOffFor(customerUnit.Id), 'Continuous months should return false.');
    }
    
    @isTest
    static void testContinuousAcrossYearChangeReturnsFalse() {
        Customer_Unit__c customerUnit = createCustomerUnitWithBooking();
        createPlanWithPaymentDates(customerUnit.Id, true, new List<Date>{
            Date.newInstance(2026, 11, 10),
                Date.newInstance(2026, 12, 10),
                Date.newInstance(2027, 1, 10),
                Date.newInstance(2027, 2, 10)
                });
        
        System.assertEquals(false, shaveOffFor(customerUnit.Id), 'Dec to Jan is the very next month.');
    }
}