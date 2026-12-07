@isTest
public class generateReceiptControllerTest {
	@TestSetup
    static void setupTestData() {
        GL_Period_Master__c openGLPeriod = new GL_Period_Master__c(
            Name = 'Test Open GL Period',
            Module__c = 'GL',
            Status__c = 'Open',
            PeriodStartDate__c = Datetime.newInstance(Date.today().addDays(-1), Time.newInstance(0, 0, 0, 0)),
            PeriodEndDate__c = Datetime.newInstance(Date.today().addDays(1), Time.newInstance(23, 59, 59, 0))
        );
        insert openGLPeriod;

        // Create Project
        Project__c project = new Project__c(
            Name = 'Test Project',
            Project_Code__c = 'TEST001',
            Country__c = 'Afghanistan',
            Address_1__c = 'Test Address 1',
            Address_Line_2__c = 'Test Address 2',
            TRN__c = '123456789'
        );
        insert project;
        
        // Create Account
        Account acc = new Account(
            Name = 'Test Account',
            Mobile_Number__c = '1234567890',
            Email_Address__c = 'test@test.com',
            Address_Line_1__c = 'Test Address 1',
            Postal_Code__c = '12345',
            Country__c = 'Afghanistan',
            TRN__c = '987654321',
            Oracle_Account_Number__c = 'ACC001'
        );
        insert acc;
		     
        // Create Sales Booking
        Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = project.Id
        );
        insert sb;
                
        // Create Customer Unit
        Customer_Unit__c custUnit = new Customer_Unit__c(
            Name = 'CU-001',
            Account__c = acc.Id,
            Customer_Code__c = 'CUST001',
            Sales_Booking__c = sb.Id,
            Status__c = 'Verified'
        );
        insert custUnit;
   
        // Create Buyer
        Buyer__c buyer = new Buyer__c(
            Sales_Booking__c = sb.Id,
            Name = 'Test Buyer',
            Primary_Party__c = true,
            Address_Line_1__c = 'Buyer Address 1',
            Postal_Code__c = '54321',
            Status__c = 'Active'
        );
        insert buyer;
        
        Buyer__c jointBuyer = new Buyer__c(
            Sales_Booking__c = sb.Id,
            Name = 'Joint Buyer',
            Primary_Party__c = false,
            Address_Line_1__c = 'Buyer Address 2',
            Postal_Code__c = '54321',
            Status__c = 'Active'
        );
        insert jointBuyer;
        
        // Create EOI
      EOI__c eoi = new EOI__c();
            eoi.Email_Address__c = 'john.doe@gmail.com';
            eoi.First_Name__c = 'John';
            eoi.Last_Name__c = 'Doe';
            eoi.First_Applicant_Address__c = 'Jumeirah Bay X2';
            eoi.Company_Name__c='DX FututreTech';
            eoi.Project__c = project.Id;
            eoi.Country__c = 'United Arab Emirates';
            eoi.Country_of_Residence__c = 'United Arab Emirates'; //K1
            eoi.City__c = 'Dubai';
            eoi.Country_Code__c='United Arab Emirates: 971';
            eoi.Mobile__c ='145540262';
            eoi.Buyer_Type__c ='Individual';
            eoi.Passport__c = 'WIC2005';
            eoi.Passport_Expiry_Date__c = System.today();
            eoi.Trade_License_Number__c = 'IW36356';
            eoi.Trade_License_Expiry_Date__c = System.today();
            eoi.Resident_Type__c  = 'UAE';
            eoi.Passport_No__c  = 'WIC2005';
            eoi.Postal_Code__c = '338339';
            eoi.Mode_of_Payment__c = 'Cash';
        insert eoi;
    }
    @isTest
    static void testSalesBookingReceipt() {
        // Get test data
        Sales_Booking__c sb = [SELECT Id, SB_Number__c FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create Receipt for Sales Booking
        Receipt__c receipt = new Receipt__c(
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = custUnit.Id,
            Receipt_Amount_Number__c = 10000,
            Currency__c = 'AED',
            Mode_of_Payment__c = 'Cheque',
            Payment_Reference__c = 'CHQ001',
            Receipt_Category__c = 'DP',
            QR_Code_Image_URL__c = 'https://example.com/qr'
        );
        insert receipt;
        receipt = [SELECT Id, Name FROM Receipt__c WHERE Id = :receipt.Id];

        Id caseRT = Schema.SObjectType.Case
            .getRecordTypeInfosByName()
            .get('Receipt Multi Allocation')
            .getRecordTypeId();

        Case allocationCase = new Case(
            Status = 'Closed',
            Origin = 'Web',
            RecordTypeId = caseRT,
            Receipt__c = receipt.Id,
            Amount__c = 2500
        );
        insert allocationCase;

        Credit_Memo__c creditMemo = new Credit_Memo__c(
            Case__c = allocationCase.Id,
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = custUnit.Id,
            Credit_Memo_Type__c = 'Fund Transfer',
            Credit_Memo_Date__c = System.today(),
            Credit_Amount_Number__c = 2500,
            Exchange_Rate__c = 1,
            RecordTypeId = Schema.SObjectType.Credit_Memo__c
                .getRecordTypeInfosByName()
                .get('Applicable')
                .getRecordTypeId()
        );
        insert creditMemo;

        Credit_Memo__c cancelledCreditMemo = new Credit_Memo__c(
            Case__c = allocationCase.Id,
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = custUnit.Id,
            Credit_Memo_Type__c = 'Fund Transfer',
            Credit_Memo_Date__c = System.today(),
            Credit_Amount_Number__c = 9999,
            Exchange_Rate__c = 1,
            cancelled__c = true,
            RecordTypeId = Schema.SObjectType.Credit_Memo__c
                .getRecordTypeInfosByName()
                .get('Applicable')
                .getRecordTypeId()
        );
        insert cancelledCreditMemo;
        
        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(receipt);
        generateReceiptController controller = new generateReceiptController(sc);
        Test.stopTest();
        
        System.assertEquals('TEST001', controller.projectCode, 'Project code should match');
       //System.assertNotEquals(null, controller.totalAmountInText, 'Amount in text should not be null');
        System.assertEquals(false, controller.eoiReceiptNotSyncedToOracle, 'EOI receipt flag should be false');
        System.assertEquals(true, controller.showAllocationTable, 'Allocation table should be shown for closed multi-allocation case credit memos');
        System.assertEquals(2, controller.allocationRows.size(), 'One credit memo row and one receipt summary row should be loaded');
        System.assertEquals(false, controller.allocationRows[0].isReceiptRow, 'First allocation row should be a credit memo row');
        System.assertEquals(sb.SB_Number__c, controller.allocationRows[0].sbNumber, 'SB Number should come from credit memo sales booking');
        System.assertEquals('CU-001', controller.allocationRows[0].customerUnit, 'Customer unit should come from credit memo');
        System.assertEquals('Test Account', controller.allocationRows[0].account, 'Account should come from credit memo customer unit account');
        System.assertEquals(Decimal.valueOf('2500'), controller.allocationRows[0].amount, 'Amount should come from credit memo credit amount');
        System.assertEquals(true, controller.allocationRows[1].isReceiptRow, 'Second allocation row should be the receipt summary row');
        System.assertEquals(receipt.Name, controller.allocationRows[1].cmName, 'Receipt summary row should show receipt name');
        System.assertEquals(sb.SB_Number__c, controller.allocationRows[1].sbNumber, 'Receipt summary row should show receipt sales booking number');
        System.assertEquals('CU-001', controller.allocationRows[1].customerUnit, 'Receipt summary row should show receipt customer unit');
        System.assertEquals('Test Account', controller.allocationRows[1].account, 'Receipt summary row should show account on receipt');
        System.assertEquals(Decimal.valueOf('7500'), controller.allocationRows[1].amount, 'Receipt summary row should show remaining amount');
    }
    @isTest
    static void testEOIReceipt() {
        // Get test data
        EOI__c eoi = [SELECT Id FROM EOI__c LIMIT 1];
        
        // Create Receipt for EOI
        Receipt__c receipt = new Receipt__c(
            EOI__c = eoi.Id,
            Receipt_Amount_Number__c = 5000,
            Currency__c = 'AED',
            Mode_of_Payment__c = 'Cash',
            Receipt_Category__c = 'EOI',
            QR_Code_Image_URL__c = 'https://example.com/qr'
        );
        insert receipt;
        
        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(receipt);
        generateReceiptController controller = new generateReceiptController(sc);
        Test.stopTest();
        
        System.assertEquals(true, controller.eoiReceiptNotSyncedToOracle, 'EOI receipt flag should be true');
    }
    @isTest
    static void testAllocationReceiptRowHiddenWhenRemainingAmountIsZero() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];

        Receipt__c receipt = new Receipt__c(
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = custUnit.Id,
            Receipt_Amount_Number__c = 2500,
            Currency__c = 'AED',
            Mode_of_Payment__c = 'Cheque',
            Receipt_Category__c = 'DP'
        );
        insert receipt;

        Id caseRT = Schema.SObjectType.Case
            .getRecordTypeInfosByName()
            .get('Receipt Multi Allocation')
            .getRecordTypeId();

        Case allocationCase = new Case(
            Status = 'Closed',
            Origin = 'Web',
            RecordTypeId = caseRT,
            Receipt__c = receipt.Id,
            Amount__c = 2500
        );
        insert allocationCase;

        Credit_Memo__c creditMemo = new Credit_Memo__c(
            Case__c = allocationCase.Id,
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = custUnit.Id,
            Credit_Memo_Type__c = 'Fund Transfer',
            Credit_Memo_Date__c = System.today(),
            Credit_Amount_Number__c = 2500,
            Exchange_Rate__c = 1,
            RecordTypeId = Schema.SObjectType.Credit_Memo__c
                .getRecordTypeInfosByName()
                .get('Applicable')
                .getRecordTypeId()
        );
        insert creditMemo;

        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(receipt);
        generateReceiptController controller = new generateReceiptController(sc);
        Test.stopTest();

        System.assertEquals(true, controller.showAllocationTable, 'Allocation table should still show credit memo rows');
        System.assertEquals(1, controller.allocationRows.size(), 'Receipt summary row should not show when remaining amount is zero');
        System.assertEquals(false, controller.allocationRows[0].isReceiptRow, 'Only the credit memo row should remain');
    }
    @isTest
    static void testEOIReceiptCompany() {
        // Get test data
        EOI__c eoi = [SELECT Id FROM EOI__c LIMIT 1];
    //    eoi.Buyer_Type__c = 'Company';
    //    update eoi;
        
        // Create Receipt for EOI (Company)
        Receipt__c receipt = new Receipt__c(
            EOI__c = eoi.Id,
            Receipt_Amount_Number__c = 5000,
            Currency__c = 'AED',
            Mode_of_Payment__c = 'Cash',
            Receipt_Category__c = 'EOI',
            QR_Code_Image_URL__c = 'https://example.com/qr'
        );
        insert receipt;
        
        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(receipt);
        generateReceiptController controller = new generateReceiptController(sc);
        Test.stopTest();
        
    }
    @isTest
    static void testReceiptWithBuyer() {
        // Get test data
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Buyer__c activeBuyer = new Buyer__c(
            Sales_Booking__c = sb.Id,
            Name = 'Active Test Buyer',
            Primary_Party__c = true,
            Status__c = 'Active'
        );
        insert activeBuyer;

        Buyer__c jointActiveBuyer = new Buyer__c(
            Sales_Booking__c = sb.Id,
            Name = 'Joint Active Buyer',
            Primary_Party__c = false,
            Status__c = 'Active'
        );
        insert jointActiveBuyer;

        // Create Receipt with Sales Booking but no Customer Unit
        Receipt__c receipt = new Receipt__c(
            Sales_Booking__c = sb.Id,
            Receipt_Amount_Number__c = 10000,
            Currency__c = 'AED',
            Mode_of_Payment__c = 'Bank Transfer',
            Receipt_Category__c = 'DP',
            QR_Code_Image_URL__c = 'https://example.com/qr'
        );
        insert receipt;
        
        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(receipt);
        generateReceiptController controller = new generateReceiptController(sc);
        Test.stopTest();
        
    }
    @isTest
    static void testExceptionHandling() {
        // Create Receipt with invalid ID to trigger exception
        Receipt__c receipt = new Receipt__c(
            Receipt_Amount_Number__c = 1000,
            Currency__c = 'AED'
        );
        insert receipt;
        delete receipt;
        
        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(receipt);
        generateReceiptController controller = new generateReceiptController(sc);
        Test.stopTest();
        
        System.assertEquals(null, controller.country, 'Country should be null when exception occurs');
    }

    @isTest
    static void testBouncedReceipt() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Receipt__c receipt = new Receipt__c(
            Sales_Booking__c = sb.Id,
            Receipt_Amount_Number__c = 10000,
            Currency__c = 'AED',
            Mode_of_Payment__c = 'Cheque',
            Oracle_Receipt_Status__c = 'BOUNCED'
        );
        insert receipt;
        
        PDC__c pdc = new PDC__c(
            Receipt__c = receipt.Id,
            Inventory_cheque_status__c = 'Bounced'
        );
        insert pdc;
        
        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(receipt);
        generateReceiptController controller = new generateReceiptController(sc);
        Test.stopTest();
        
        System.assertEquals('true', controller.isBounced, 'Receipt should be marked as bounced');
        System.assertNotEquals(null, controller.Today, 'Today date should be accessible');
    }
}
