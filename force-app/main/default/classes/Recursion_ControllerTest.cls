@isTest
public class Recursion_ControllerTest {
	    @isTest
    public static void testLeadUpdateFromLwc() {
        // Check initial value of leadUpdateFromLwc
        System.assertEquals(false, Recursion_Controller.leadUpdateFromLwc, 'The initial value of leadUpdateFromLwc should be false.');
        
        // Set leadUpdateFromLwc to true and assert
        Recursion_Controller.leadUpdateFromLwc = true;
        System.assertEquals(true, Recursion_Controller.leadUpdateFromLwc, 'The value of leadUpdateFromLwc should be true after setting it.');
    }
    
    @isTest
    public static void testTransactionUpdateFromLwc() {
        // Check initial value of transactionUpdateFromLwc
        System.assertEquals(false, Recursion_Controller.transactionUpdateFromLwc, 'The initial value of transactionUpdateFromLwc should be false.');
        
        // Set transactionUpdateFromLwc to true and assert
        Recursion_Controller.transactionUpdateFromLwc = true;
        System.assertEquals(true, Recursion_Controller.transactionUpdateFromLwc, 'The value of transactionUpdateFromLwc should be true after setting it.');
    }
}