@isTest
public class ConstantsTest {
	@isTest
    static void testConstants() {
        // Validate the constants by referencing them
        System.assertEquals('Sales Admin', Constants.SALES_ADMIN_DEPARTMENT);
        System.assertEquals('Finance', Constants.FINANCE_DEPARTMENT);
        System.assertEquals('Sales', Constants.SALES_DEPARTMENT);
        System.assertEquals('Token Payment Verification by finance team : ', Constants.TaskSubject);
        System.assertEquals('Down payment confirmation by finance team : ', Constants.TASK_SUBJECT_DP_CONFIRMATION);
        System.assertEquals(-4, Constants.timeoutHours);
        System.assertEquals('Pre-reserved', Constants.PRE_RESERVED);
        System.assertEquals('Event', Constants.LEADSOURCE_EVENTS);

        // Validate integration constants
        System.assertEquals('content-type', Constants.CONTENT_TYPE_KEY);
        System.assertEquals('application/json', Constants.CONTENT_TYPE_VALUE);
        System.assertEquals('Accept', Constants.ACCEPT_TYPE_KEY);
        System.assertEquals('application/json', Constants.ACCEPT_TYPE_VALUE);
        System.assertEquals('POST', Constants.METHOD_POST);
        System.assertEquals('PUT', Constants.METHOD_PUT);
        System.assertEquals('GET', Constants.METHOD_GET);
        System.assertEquals('Authorization', Constants.AUTHORIZATION_KEY);
        System.assertEquals('Bearer ', Constants.BEARER_KEY);
    }
}