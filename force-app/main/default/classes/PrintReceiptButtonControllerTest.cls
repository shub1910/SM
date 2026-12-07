@isTest
public class PrintReceiptButtonControllerTest {
	@isTest
    static void testConstructorAndGeneratePDF() {
        
        Customer_Unit__c cu = new Customer_Unit__c();
        
        
        Receipt__c testReceipt = new Receipt__c(
      
            
        );
        insert testReceipt;

        Test.startTest();
        ApexPages.StandardController controller = new ApexPages.StandardController(testReceipt);
        
        PrintReceiptButtonController printReceiptButtonController = new PrintReceiptButtonController(controller);
        
       // System.assertEquals(testReceipt.Id, printReceiptButtonController.recordId, 'The recordId should be set correctly.');
        
        printReceiptButtonController.generatePDF();
        
        List<Id> expectedReceiptIdList = new List<Id>{testReceipt.Id};
        
        
        Test.stopTest();
    }
}