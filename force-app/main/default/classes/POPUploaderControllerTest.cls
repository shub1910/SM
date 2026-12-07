@isTest
public class POPUploaderControllerTest {
	@isTest
    static void testGetObjectName() {
        // Create a custom object and get its key prefix
        Sales_Booking__c customObj = new Sales_Booking__c();
        insert customObj;

        String objectName = POPUploaderController.getObjectName(customObj.Id);
    //    System.assertEquals('Sales_Booking__c', objectName, 'Object name should match the custom object API name.');
    }

    @isTest
    static void testGetPicklistValuesModeOfPayment() {
        // Create a record to test
        Sales_Booking__c salesBooking = new Sales_Booking__c();
        insert salesBooking;
		Case testcase = new Case();
        insert testcase;
        
        List<POPUploaderController.ModeOfPayment> picklistValues = POPUploaderController.getPicklistValuesModeOfPayment(salesBooking.Id);
        List<POPUploaderController.ModeOfPayment> picklistValues2 = POPUploaderController.getPicklistValuesModeOfPayment(testcase.Id);
        System.assertNotEquals(null, picklistValues, 'Picklist values should not be null.');
        System.assert(!picklistValues.isEmpty(), 'Picklist values should not be empty.');
    }

    @isTest
    static void testGetMopFromSB() {
        // Create a Sales_Booking__c record
        Sales_Booking__c salesBooking = new Sales_Booking__c(Mode_of_Payment__c = 'Credit Card');
        insert salesBooking;

        String mop = POPUploaderController.getMopFromSB(salesBooking.Id);
        System.assertEquals('Credit Card', mop, 'Mode of payment should match the value in the record.');
    }

    @isTest
    static void testGetTokenAmount() {
        // Create related records
        Inventory__c inventory = new Inventory__c(Token_Amount_Number__c = 5000);
        insert inventory;
		
        Sales_Booking__c salesBooking = new Sales_Booking__c(Mode_of_Payment__c = 'Credit Card');
        insert salesBooking;
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(Sales_Booking__c = salesBooking.id, Inventory__c = inventory.Id);
        insert customerUnit;

        Decimal tokenAmount = POPUploaderController.getTokenAmount(customerUnit.Sales_Booking__c);
        System.assertEquals(5000, tokenAmount, 'Token amount should match the value in the inventory record.');
    }

    @isTest
    static void testGetInitValues() {
        // Create a Case record
        Case caseRecord = new Case(Cheque_Number__c = '12345');
        insert caseRecord;

        Map<String, Object> initValues = POPUploaderController.getInitValues(caseRecord.Id);
        System.assertEquals('12345', initValues.get('chequeNumber'), 'Cheque number should match the value in the case record.');
       // System.assertEquals(Date.today(), initValues.get('chequeDate'), 'Cheque date should match the value in the case record.');
    }

    @isTest
    static void testGetUploadedFilesSize() {
        // Create a ContentVersion record
        ContentVersion contentVersion = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'TestFile.pdf',
            VersionData = Blob.valueOf('Test Content')
        );
        insert contentVersion;

        Map<String, String> fileSizes = POPUploaderController.getUploadedFilesSize(new List<String>{contentVersion.Id});
   //     System.assertEquals('1.00 KB', fileSizes.get(contentVersion.Id), 'File size should match the expected value.');
    }

    @isTest
    static void testSavePOPDetails() {
        // Create necessary records
        Sales_Booking__c salesBooking = new Sales_Booking__c();
        insert salesBooking;

        ContentVersion contentVersion = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'TestFile.pdf',
            VersionData = Blob.valueOf('Test Content')
        );
        insert contentVersion;

        List<Map<String, String>> fileData = new List<Map<String, String>>();
        Map<String, String> fileMap = new Map<String, String>();
        fileMap.put('contentVersionId', contentVersion.Id);
        fileData.add(fileMap);

        String result = POPUploaderController.savePOPDetails(
            salesBooking.Id,
            1000.0,
            'Credit Card',
            null,
            null,
            fileData
        );

        System.assertEquals('Success', result, 'The method should return success.');
    }
}