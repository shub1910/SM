@IsTest
public class ProformaConvertToActualControllerTest {

    @IsTest
    static void testConvertDebitMemo() {
        // Create a test Debit Memo record
        Debit_Memo__c testDM = new Debit_Memo__c(
           
            Debit_Memo_Category__c = 'Proforma'
        );
        insert testDM;

        // Call the method
        ProformaConvertToActualController.Result result = 
            ProformaConvertToActualController.convertDebitMemo(testDM.Id);

        ProformaConvertToActualController.Result result2 = 
            ProformaConvertToActualController.convertDebitMemo(testDM.Id);
        // Optionally, print result (for debug purposes)
        System.debug('Response: ' + result.responseMsg);
        System.debug('Message: ' + result.IdOrErrorMsg);
    }
}