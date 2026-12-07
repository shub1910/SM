@isTest
private class BulkPDCsUploadControllerTest {
    
    @testSetup
    static void setupTestData() {
        // Create Sales Booking
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;

        // Create Customer Unit
        Customer_Unit__c cu = new Customer_Unit__c(Name = 'Test CU', Sales_Booking__c = sb.Id);
        insert cu;
    }

    @isTest
    static void testUpsertPDCsSuccess() {
        // Prepare valid PDC JSON
        Sales_Booking__c sbRec = [SELECT Id, Name FROM Sales_Booking__c LIMIT 1];
        String jsonData = JSON.serialize(new Map<String, Object>{
            'PDCs' => new List<Map<String, Object>>{
                new Map<String, Object>{
                    'SB Number' => sbRec.Name,
                    'Maturity Date' => String.valueOf(System.today().addDays(10)), // future date
                    'Check Number' => 'CHK123',
                    'Cheque Type' => 'PDC',
                    'Payment Amount' => '1500',
                    'Description' => 'Test Desc'
                },new Map<String, Object>{
                    'SB Number' => '',
                    'Maturity Date' => '', // future date
                    'Check Number' => '',
                    'Cheque Type' => '',
                    'Payment Amount' => '',
                    'Description' => 'Test Desc'
                }
            }
        });

        // Call method
        Test.startTest();
        BulkPDCsUploadController.FileUpsertResponse res = BulkPDCsUploadController.upsertPDCs(jsonData, 'someId', 'insert');
        Test.stopTest();
    }
}