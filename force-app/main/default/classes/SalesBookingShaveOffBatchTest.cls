@isTest
public class SalesBookingShaveOffBatchTest {

    private static final Date RESERVATION_DATE = Date.newInstance(2026, 1, 1);

    private static Sales_Booking__c createSalesBooking(Boolean shaveOff) {
        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;

        Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = proj.Id,
            Deal_Submission_Date__c = RESERVATION_DATE,
            Shave_Off__c = shaveOff
        );
        insert sb;
        return sb;
    }

    private static void createPlanWithLineItems(Id salesBookingId, Boolean isActive, List<Integer> monthOffsets) {
        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(Sales_Booking__c = salesBookingId, Is_Active__c = isActive);
        insert spp;

        List<Payment_Line_Item__c> plis = new List<Payment_Line_Item__c>();
        for (Integer offset : monthOffsets) {
            plis.add(new Payment_Line_Item__c(
                Selected_Payment_Plan__c = spp.Id,
                Payment_Date__c = RESERVATION_DATE.addMonths(offset)
            ));
        }

        insert plis;
    }

    private static void createPlanWithPaymentDates(Id salesBookingId, Boolean isActive, List<Date> paymentDates) {
        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(Sales_Booking__c = salesBookingId, Is_Active__c = isActive);
        insert spp;

        List<Payment_Line_Item__c> plis = new List<Payment_Line_Item__c>();
        for (Date paymentDate : paymentDates) {
            plis.add(new Payment_Line_Item__c(
                Selected_Payment_Plan__c = spp.Id,
                Payment_Date__c = paymentDate
            ));
        }

        insert plis;
    }

    private static List<Integer> allMonths() {
        List<Integer> offsets = new List<Integer>();
        for (Integer i = 0; i < 12; i++) {
            offsets.add(i);
        }
        return offsets;
    }

    private static Boolean runBatchAndGetShaveOff(Id salesBookingId) {
        Test.startTest();
        Database.executeBatch(new SalesBookingShaveOffBatch());
        Test.stopTest();

        return [SELECT Shave_Off__c FROM Sales_Booking__c WHERE Id = :salesBookingId].Shave_Off__c;
    }

    @isTest
    static void testCompleteTwelveMonthsUpdatesTrueToFalse() {
        Sales_Booking__c sb = createSalesBooking(true);
        createPlanWithLineItems(sb.Id, true, allMonths());

        System.assertEquals(
            false,
            runBatchAndGetShaveOff(sb.Id),
            'Complete 12 payment months should update Shave Off from true to false.'
        );
    }

    @isTest
    static void testCompleteTwelveMonthsWithDifferentDaysUpdatesTrueToFalse() {
        Sales_Booking__c sb = createSalesBooking(true);
        createPlanWithPaymentDates(sb.Id, true, new List<Date>{
            Date.newInstance(2026, 1, 31),
            Date.newInstance(2026, 2, 1),
            Date.newInstance(2026, 3, 15),
            Date.newInstance(2026, 4, 30),
            Date.newInstance(2026, 5, 5),
            Date.newInstance(2026, 6, 20),
            Date.newInstance(2026, 7, 10),
            Date.newInstance(2026, 8, 25),
            Date.newInstance(2026, 9, 2),
            Date.newInstance(2026, 10, 31),
            Date.newInstance(2026, 11, 11),
            Date.newInstance(2026, 12, 28)
        });

        System.assertEquals(
            false,
            runBatchAndGetShaveOff(sb.Id),
            'Complete 12 continuous months should set Shave Off false even when payment days are different.'
        );
    }

    @isTest
    static void testMissingFebruaryUpdatesFalseToTrue() {
        Sales_Booking__c sb = createSalesBooking(false);
        List<Integer> offsets = allMonths();
        offsets.remove(1);
        createPlanWithLineItems(sb.Id, true, offsets);

        System.assertEquals(
            true,
            runBatchAndGetShaveOff(sb.Id),
            'Missing February payment month should update Shave Off from false to true.'
        );
    }

    @isTest
    static void testInactivePlanIgnoredAndUpdatesFalseToTrue() {
        Sales_Booking__c sb = createSalesBooking(false);
        createPlanWithLineItems(sb.Id, false, allMonths());

        System.assertEquals(
            true,
            runBatchAndGetShaveOff(sb.Id),
            'Payment dates from an inactive payment plan should be ignored.'
        );
    }

    @isTest
    static void testCompleteTwelveMonthsKeepsFalseAsFalse() {
        Sales_Booking__c sb = createSalesBooking(false);
        createPlanWithLineItems(sb.Id, true, allMonths());

        System.assertEquals(
            false,
            runBatchAndGetShaveOff(sb.Id),
            'Complete 12 payment months should keep Shave Off false.'
        );
    }
}
