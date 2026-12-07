@isTest
public class CTI_PhoneMaskingSchedulerTest {
    @isTest
    static void testSchedulerExecution() {
        Test.startTest();
        String cronExp = '0 0 2 * * ?';
        String jobId = System.schedule('Test Phone Masking Scheduler', cronExp, new CTI_PhoneMaskingScheduler());
        
        Test.stopTest();
    }
}