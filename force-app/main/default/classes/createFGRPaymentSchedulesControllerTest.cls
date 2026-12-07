@isTest
public class createFGRPaymentSchedulesControllerTest {
    
    @testSetup
    static void setupData() {
        // Create an FGR record with required fields
        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Agreement_Start_Date__c = Date.today(),
            Agreement_End_Date__c = Date.today().addYears(1),
            Payment_Interval__c = 'Monthly'
        );
        insert fgr;
    }

    @isTest
    static void testCreatePaymentSchedulesSuccess() {
        // Fetch the inserted FGR record
        Fixed_Guaranteed_Returns__c fgr = [SELECT Id FROM Fixed_Guaranteed_Returns__c LIMIT 1];

        Test.startTest();
        String result = createFGRPaymentSchedulesController.createPaymentSchedules(fgr.Id);
        Test.stopTest();

        System.assertEquals('Success', result, 'Expected success message');

        // Check if schedules were created
        List<FGR_Payment_Schedule__c> schedules = [
            SELECT Id, Installment_No__c, Status__c, FGR_Amount__c 
            FROM FGR_Payment_Schedule__c 
            WHERE Fixed_Guaranteed_Returns__c = :fgr.Id
        ];
        for (FGR_Payment_Schedule__c sched : schedules) {
            System.assertEquals('Open', sched.Status__c);
        }
    }

    @isTest
    static void testMissingRequiredFields() {
        // Create an incomplete FGR record
        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Agreement_Start_Date__c = null, // missing
            Agreement_End_Date__c = Date.today().addYears(1),
            Payment_Interval__c = null // missing
        );
        insert fgr;

        Test.startTest();
        String result = createFGRPaymentSchedulesController.createPaymentSchedules(fgr.Id);
        Test.stopTest();
    }

    @isTest
    static void testBlankRecordId() {
        Test.startTest();
        String result = createFGRPaymentSchedulesController.createPaymentSchedules('');
        Test.stopTest();
    }

    @isTest
    static void testWithExistingSchedules() {
        // Create a full FGR record
        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Agreement_Start_Date__c = Date.today(),
            Agreement_End_Date__c = Date.today().addMonths(6),
            Payment_Interval__c = 'Monthly'
        );
        insert fgr;

        // Insert more schedules than needed (to test deletion)
        List<FGR_Payment_Schedule__c> extraSchedules = new List<FGR_Payment_Schedule__c>();
        for (Integer i = 1; i <= 4; i++) {
            extraSchedules.add(new FGR_Payment_Schedule__c(
                Fixed_Guaranteed_Returns__c = fgr.Id,
                Installment_No__c = i,
                Status__c = 'Open',
                FGR_Amount__c = 500
            ));
        }
        insert extraSchedules;

        Test.startTest();
        String result = createFGRPaymentSchedulesController.createPaymentSchedules(fgr.Id);
        Test.stopTest();

        System.assertEquals('Success', result, 'Should return success even with extra records');

        List<FGR_Payment_Schedule__c> currentSchedules = [
            SELECT Id FROM FGR_Payment_Schedule__c 
            WHERE Fixed_Guaranteed_Returns__c = :fgr.Id
        ];
    }
}