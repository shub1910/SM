@isTest
private class PDCQrControllerTest {

    @testSetup
    static void setupData() {

        String batchNum = 'TEST-BATCH-999';
        List<PDC__c> testPDCs = new List<PDC__c>();

        for (Integer i = 0; i < 3; i++) {
            testPDCs.add(new PDC__c(
                PDC_QR_Print_Batch__c = batchNum,
                Customer_Bank_Name__c = 'Emirates NBD',
                Third_Party_Customer_Name__c = 'Customer ' + i,
                Cheque__c = 'CHQ-00' + i,
                Cheque_Date__c = Date.today().addDays(i),
                Cheque_Amount__c = 1000,
                Remarks__c = 'Test Remarks'
            ));
        }
        insert testPDCs;
    }

    @isTest
    static void testController_WithValidBatch() {

        PDC__c samplePdc = [SELECT Id FROM PDC__c LIMIT 1];

        Test.setCurrentPage(Page.PDCSitePage);
        ApexPages.currentPage().getParameters()
            .put('batchNumber', 'TEST-BATCH-999');

        Test.startTest();
            ApexPages.StandardController sc =
                new ApexPages.StandardController(samplePdc);

            PDCQrController controller =
                new PDCQrController(sc);

            
            controller.qrCodeUrl = 'testQR';
            controller.isBounced = 'No';
            controller.pdcName = 'PDC Name';
            controller.accountName = 'Account';
            controller.bankName = 'Bank';
            controller.customerBankName = 'Customer Bank';
            controller.chequeNumber = '12345';
            controller.projectName = 'Project';
            controller.salesBookingNumber = 'SB-001';
            controller.remarks = 'Remarks';

            Date today = controller.Today;
        Test.stopTest();

        System.assertEquals(3, controller.pdcList.size());
        //System.assertEquals(3000, controller.totalAmount);
        System.assertEquals(3, controller.receipts.size());
        System.assertNotEquals(null, controller.inlineLogo);
    }

    @isTest
    static void testController_EmptyBatch() {

        PDC__c samplePdc = [SELECT Id FROM PDC__c LIMIT 1];

        Test.setCurrentPage(Page.PDCSitePage);
        ApexPages.currentPage().getParameters()
            .put('batchNumber', 'NO-DATA');

        Test.startTest();
            ApexPages.StandardController sc =
                new ApexPages.StandardController(samplePdc);

            PDCQrController controller =
                new PDCQrController(sc);
        Test.stopTest();

        System.assertNotEquals(null, controller.pdcList);
        System.assertEquals(0, controller.pdcList.size());
        //System.assertEquals(0, controller.totalAmount);
    }
}