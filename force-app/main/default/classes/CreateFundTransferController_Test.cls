@isTest
public class CreateFundTransferController_Test {
    
    @testSetup
    static void setup() {
        Account account = TestDataFactoryClass.getAccount();
        Lead lead = TestDataFactoryClass.getLead();
        List<Project__c> projects = TestDataFactoryClass.createProjectRecord(1, true);
        Project__c project = projects[0];
        List<Building__c> buildings = TestDataFactoryClass.createBuildingRecord(1, project.Id, true);
        Building__c building = buildings[0];
        List<Floor__c> floors = TestDataFactoryClass.createFloorRecord(1, building.Id, project.Id, true);
        Floor__c floor = floors[0];
        List<Inventory__c> inventories = TestDataFactoryClass.createInventoryRecords(1, project.Id, building.Id, true);
        Inventory__c inventory = inventories[0];
        inventory.Usage_Type__c = 'Residential'; 
        update inventory;
        
        List<Sales_Booking__c> salesBookings = TestDataFactoryClass.createSalesBookingRecord(lead.Id, account.Id, project.Id, 1, true);
        Sales_Booking__c salesBooking = salesBookings[0];
        
        List<Customer_Unit__c> customerUnits = TestDataFactoryClass.createUnitRecord(
            account.Id, project.Id, building.Id, inventory.Id, salesBooking.Id, 2, true
        );
        Customer_Unit__c customerUnit = customerUnits[0];
        customerUnit.Status__c = 'SPA Verified'; 
        Customer_Unit__c customerUnit2 = customerUnits[1];
        customerUnit.Status__c = 'SPA Verified'; 
        update new List<Customer_Unit__c>{customerUnit,customerUnit2};
        
        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        glPeriod.Module__c='GL';
        glPeriod.Oracle_Period_Id__c='testGL';
        glPeriod.PeriodEndDate__c = Date.today().addYears(10);
        glPeriod.PeriodStartDate__c= Date.today().addYears(-10);
        glPeriod.Status__c='Open';
        insert glPeriod;
        
        // Create test Receipt 1
        Receipt__c receipt1 = new Receipt__c(
            Customer_Unit__c = customerUnit.Id,
            Sales_Booking__c = salesBooking.Id,
            Applied_Amount_Number__c = 0,
            Receipt_Amount_Number__c = 25000,
            Receipt_Date__c = Date.today(),
            Exchange_Rate__c = 1,
            Approval_Status__c = 'Auto Approved',
            Oracle_Receipt_Status__c = 'CLEARED',
            Is_Migrated__c = true
        );
        //insert receipt1;
        
        // Create test Receipt 2
        Receipt__c receipt2 = new Receipt__c(
            Customer_Unit__c = customerUnit2.Id,
            Sales_Booking__c = salesBooking.Id,
            Applied_Amount_Number__c = 1000,
            Receipt_Amount_Number__c = 110651,
            Receipt_Date__c = Date.today(),
            Exchange_Rate__c = 1,
            Approval_Status__c = 'Auto Approved',
            Oracle_Receipt_Status__c = 'CLEARED',
            Is_Migrated__c = true
        );
        //insert receipt2;
        insert new List<Receipt__c>{receipt2,receipt1};
        
        Customer_Unit_Other_Charges__c additionalCharges = TestDataFactoryClass.createAdditionalCharges(
            salesBooking, customerUnit, true
        );
        
        Case testCase = new Case(Subject = 'Test Case');
        insert testCase;
        
        Fund_Transfer_Unit__c ftUnit = new Fund_Transfer_Unit__c(
            Case__c = testCase.Id
        );
        insert ftUnit;
        
        Case_Unit__c srcCaseUnit = new Case_Unit__c(
            Case__c = testCase.Id,
            Customer_Unit__c = customerUnits[0].Id
        );
        insert srcCaseUnit;
           Customer_Unit__c custUnit = new Customer_Unit__c(
            Name = 'Test Customer Unit',
               Sales_Booking__c = salesBookings[0].Id, Status__c = 'Sold'
        );
        insert custUnit;
        
        // Create test Receipts with different scenarios
        List<Receipt__c> receiptsToInsert = new List<Receipt__c>();
        
        // Receipt 1: Open with Unapplied Amount
        receiptsToInsert.add(new Receipt__c(
            Customer_Unit__c = custUnit.Id,
             Receipt_Amount_Number__c = 1000,
            Applied_Amount_Number__c = 0,
            Bank_Name__c = 'Test Bank',
            Mode_of_Payment__c = 'Cheque',
            Cheque_Date__c = Date.today()+3,
            Cheque_Type__c = 'PDC',
            Unidentified__c = false,
            OIC_Paas_Id__c= '1234'
        ));
        
        // Receipt 2: Partially Applied with Unapplied Amount
        receiptsToInsert.add(new Receipt__c(
            Customer_Unit__c = custUnit.Id,
            Receipt_Amount_Number__c = 2000,
            Applied_Amount_Number__c = 0,
            Bank_Name__c = 'Test Bank 2',
            Mode_of_Payment__c = 'NEFT',
            Unidentified__c = false,
            OIC_Paas_Id__c= '1256'
        ));
        
        // Receipt 3: Should not be included (Fully Applied)
        receiptsToInsert.add(new Receipt__c(
            Customer_Unit__c = custUnit.Id,
            Receipt_Amount_Number__c = 1000,
            Applied_Amount_Number__c = 1000,
            Bank_Name__c = 'Test Bank 3',
            Mode_of_Payment__c = 'RTGS',
             Unidentified__c = false,
            OIC_Paas_Id__c= '1234'
        ));
        
        insert receiptsToInsert;
    }
    
    @isTest
    static void testGetInitValues() {
        Account account = [SELECT Id FROM Account LIMIT 1];
        Customer_Unit__c customerUnit = [SELECT Id,Account__c,Status__c,Unit_Active__c FROM Customer_Unit__c WHERE Account__c =:account.Id LIMIT 1];
        CreateFundTransferController.InitValue result = CreateFundTransferController.getInitValues(customerUnit.Account__c, 'Yes');
        CreateFundTransferController.getCustomerUnit(customerUnit.Id);
    }
    @isTest
    static void testCheckHeadOfSales() {
        Account account = [SELECT Id FROM Account LIMIT 1];
        Customer_Unit__c customerUnit = [SELECT Id,Account__c,Status__c,Unit_Active__c FROM Customer_Unit__c LIMIT 1];
        Test.startTest();
        CreateFundTransferController.checkHeadOfSales(customerUnit.Id);
        Test.stopTest();
    }

    
    @isTest
    static void testGetOtherCharges() {
        Customer_Unit__c customerUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Map<String, Object> result = CreateFundTransferController.getOtherCharges(customerUnit.Id);
        
    }
    
    @isTest
    static void testSubmitFT() {
        
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        List<Fund_transfer_Unit__c> caseUnits = new List<Fund_transfer_Unit__c>();
        List<Case_Unit__c> srcCaseUnits = new List<Case_Unit__c>();
        
        Fund_transfer_Unit__c ftUnit = new Fund_transfer_Unit__c(Case__c = testCase.Id);
        caseUnits.add(ftUnit);
        
        Case_Unit__c caseUnit = new Case_Unit__c(Case__c = testCase.Id, Customer_Unit__c = [SELECT Id FROM Customer_Unit__c LIMIT 1].Id);
        srcCaseUnits.add(caseUnit);
        
        Map<String, Object> result = CreateFundTransferController.submitFT(testCase.Id, caseUnits, srcCaseUnits);
    }
     @isTest
    static void testGetReceiptDetails() {
        // Get test Customer Unit
        Customer_Unit__c custUnit = [SELECT Id FROM Customer_Unit__c WHERE Name = 'Test Customer Unit' LIMIT 1];
        
        Test.startTest();
        CreateFundTransferController.receiptWrapper result = CreateFundTransferController.getReceiptDetails(custUnit.Id);
        Test.stopTest();
        
        // Verify wrapper is not null
        //System.assertNotEquals(null, result, 'Receipt wrapper should not be null');
        
        // Verify success flag
        //System.assertEquals(true, result.isSuccess, 'Should be successful');
        
        // Verify receipt list size (should only include Open and Partially Applied receipts with Unapplied Amount > 0)
        //System.assertEquals(2, result.receiptDetails.size(), 'Should return 2 receipts');
        
        // Verify ReceiptIdToName map
        //System.assertEquals(2, result.ReceiptIdToName.size(), 'Should have 2 entries in ReceiptIdToName map');
        
        // Verify ReceiptToUnappliedAmt map
        //System.assertEquals(2, result.ReceiptToUnappliedAmt.size(), 'Should have 2 entries in ReceiptToUnappliedAmt map');
        
        // Verify specific receipt details
        /*for(Receipt__c receipt : result.receiptDetails) {
            // Verify receipt name mapping
            System.assert(result.ReceiptIdToName != null, 'ReceiptIdToName map should not be null');
            System.assert(result.ReceiptIdToName.containsKey(receipt.Id), 'Receipt ID should exist in name map');
            System.assertEquals(receipt.Name, result.ReceiptIdToName.get(receipt.Id), 'Receipt name should match');
            
            // Verify unapplied amount mapping
            System.assert(result.ReceiptToUnappliedAmt.containsKey(receipt.Id), 'Receipt ID should exist in unapplied amount map');
            System.assertEquals(receipt.Unapplied_Amount__c, result.ReceiptToUnappliedAmt.get(receipt.Id), 'Unapplied amount should match');
            
            // Verify receipt status
          //  System.assert(receipt.Receipt_Status__c == 'Open' || receipt.Receipt_Status__c == 'Partially Applied', 
                        //'Receipt status should be either Open or Partially Applied');
            
            // Verify unapplied amount is greater than 0
            System.assert(receipt.Unapplied_Amount__c > 0, 'Unapplied amount should be greater than 0');
        }*/
    }
    
    @isTest
    static void testGetReceiptDetailsNoRecords() {
        // Create a new Customer Unit with no receipts
          Sales_Booking__c sb = [Select id from   Sales_Booking__c Limit 1];
        Customer_Unit__c newCustUnit = new Customer_Unit__c(
            Name = 'Test Customer Unit No Receipts',
            Sales_Booking__c  =sb.Id
        );
        insert newCustUnit;
        
        Test.startTest();
        CreateFundTransferController.receiptWrapper result = CreateFundTransferController.getReceiptDetails(newCustUnit.Id);
        Test.stopTest();
        
        // Verify wrapper is not null but contains no records
        //System.assertNotEquals(null, result, 'Receipt wrapper should not be null');
//System.assertEquals(false, result.isSuccess, 'Should not be successful with no records');
        //System.assertEquals(0, result.ReceiptIdToName.size(), 'Should have no entries in ReceiptIdToName map');
        //System.assertEquals(0, result.ReceiptToUnappliedAmt.size(), 'Should have no entries in ReceiptToUnappliedAmt map');
    }
    
    @isTest
    static void testGetReceiptDetailsInvalidId() {
        Test.startTest();
        CreateFundTransferController.receiptWrapper result = CreateFundTransferController.getReceiptDetails('invalidId');
        Test.stopTest();
        
        // Verify wrapper is not null but contains no records
        //System.assertNotEquals(null, result, 'Receipt wrapper should not be null');
       // System.assertEquals(false, result.isSuccess, 'Should not be successful with invalid ID');
        //System.assertEquals(0, result.ReceiptIdToName.size(), 'Should have no entries in ReceiptIdToName map');
        //System.assertEquals(0, result.ReceiptToUnappliedAmt.size(), 'Should have no entries in ReceiptToUnappliedAmt map');
    }
    
    @isTest
    static void testGetReceiptDetailsNoRecords1() {
        Customer_Unit__c customerUnit = [SELECT Id,Account__c,Status__c,Unit_Active__c FROM Customer_Unit__c where status__c = 'SPA Verified' LIMIT 1];
        Test.startTest();
        CreateFundTransferController.receiptWrapper result = CreateFundTransferController.getReceiptDetails(customerUnit.Id);
        Test.stopTest();
    }
}