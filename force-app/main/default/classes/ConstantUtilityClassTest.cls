@isTest
public class ConstantUtilityClassTest {
	@isTest
    static void testConstants() {
        Test.startTest();

        // Assert that each constant has the expected value
        System.assertEquals('Sales Admin', ConstantUtilityClass.SALES_ADMIN_DEPARTMENT, 'SALES_ADMIN_DEPARTMENT constant mismatch');
        System.assertEquals('Finance', ConstantUtilityClass.FINANCE_DEPARTMENT, 'FINANCE_DEPARTMENT constant mismatch');
        System.assertEquals('Sales', ConstantUtilityClass.SALES_DEPARTMENT, 'SALES_DEPARTMENT constant mismatch');
        System.assertEquals('Token Payment Verification by finance team : ', ConstantUtilityClass.TaskSubject, 'TaskSubject constant mismatch');
        System.assertEquals('Down payment confirmation by finance team : ', ConstantUtilityClass.TASK_SUBJECT_DP_CONFIRMATION, 'TASK_SUBJECT_DP_CONFIRMATION constant mismatch');
        System.assertEquals(-4, ConstantUtilityClass.timeoutHours, 'timeoutHours constant mismatch');
        System.assertEquals('Pre-reserved', ConstantUtilityClass.PRE_RESERVED, 'PRE_RESERVED constant mismatch');
        System.assertEquals('Event', ConstantUtilityClass.LEADSOURCE_EVENTS, 'LEADSOURCE_EVENTS constant mismatch');

        Test.stopTest();
    }
}