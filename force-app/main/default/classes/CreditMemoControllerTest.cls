@IsTest
public class CreditMemoControllerTest {
    
    @TestSetup
    static void setupTestData() {
      
        
        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-5);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+5);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;
        
        
        Account acc = new Account(Name = 'Test Account');
        insert acc;
       
        Project__c project = new Project__c(
            Name = 'Test Project',
            Project_Code__c = 'XYZ123',
            Country__c = 'United Arab Emirates'
            
        );
        insert project;

        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Last_Name__c = 'Test Booking',
            Account__c = acc.Id,
            Project__c = project.Id
        );
        insert salesBooking;

        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Account__c = acc.Id,
            Project__c = project.Id,
            Sales_Booking__c = salesBooking.Id
        );
        insert customerUnit;

        Credit_Memo__c creditMemo = new Credit_Memo__c(
            Customer_Unit__c = customerUnit.Id,
            Credit_Amount_Number__c = 500,
            VAT__c = 5,
            VAT_Code__c = 'VAT123',
            GL_Date__c = Date.today()
        );
        insert creditMemo;

        Transaction_Type__c transactionType = new Transaction_Type__c(
            //Name = 'TN-0108',
            Project__c = project.Id,
            VAT_Code__c = 'VAT123',
            Transaction_Category__c = 'Credit Note',
            VAT_Rate__c = 5,
            Oracle_Transaction_Type_Name__c = 'Payment plan Invoices'
        );
        insert transactionType;
    }
    
    @IsTest
    static void testGetCreditMemos() {
        Test.startTest();
        List<Credit_Memo__c> creditMemos = CreditMemoController.getCreditMemos();
        Test.stopTest();
//System.Debug('RN creditMemos'+creditMemos);
//System.assertEquals(1, creditMemos.size());
     //   System.assertEquals('VAT123', creditMemos[0].VAT_Code__c);
    }
    
    @IsTest
    static void testGetTransactionTypes() {
       
        Customer_Unit__c customerUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        List<Transaction_Type__c> transactionTypes = CreditMemoController.getTransactionTypes(customerUnit.Id);
        Test.stopTest();
        
      //  System.assertEquals(1, transactionTypes.size());
       // System.assertEquals(5, transactionTypes[0].VAT_Rate__c);
    }

    @IsTest
    static void testGetCustomerUnitsData() {
       
        Customer_Unit__c customerUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        Customer_Unit__c custUnit = CreditMemoController.getCustomerUnitsData(customerUnit.Id);
        Test.stopTest();
        
        System.assertEquals(customerUnit.Id, custUnit.Id);
    }
    
    @IsTest
    static void testGetTransactionTypeDetails() {
       
        Transaction_Type__c transactionType = [SELECT Id FROM Transaction_Type__c LIMIT 1];
        
        Test.startTest();
        Transaction_Type__c transactionTypeDetails = CreditMemoController.getTransactionTypeDetails(transactionType.Id);
        Test.stopTest();
        
        System.assertEquals('VAT123', transactionTypeDetails.VAT_Code__c);
    }
    
    /*@IsTest
    static void testGetCustomerUnits() {
        Test.startTest();
        List<Map<String, String>> customerUnits = CreditMemoController.getCustomerUnits();
        Test.stopTest();
        
        System.assertEquals(1, customerUnits.size());
        System.assertEquals('Test Unit', customerUnits[0].get('Name'));
    }*/
    
    @IsTest
    static void testCreateCreditMemo() {
        // Create a new Credit Memo JSON string
        String creditMemoStr = '{"Credit_Amount_Number__c":500,"VAT__c":5,"VAT_Code__c":"VAT123","Customer_Unit__c":"' + [SELECT Id FROM Customer_Unit__c LIMIT 1].Id + '"}';
        
        Test.startTest();
        String newCreditMemoId = CreditMemoController.createCreditMemo(creditMemoStr);
        Test.stopTest();
        
        Credit_Memo__c newCreditMemo = [SELECT Id, VAT_Code__c FROM Credit_Memo__c WHERE Id = :newCreditMemoId];
        //System.assertNotNull(newCreditMemo);
        System.assertEquals('VAT123', newCreditMemo.VAT_Code__c);
    }
    /* @isTest
    static void testGetUnitInfo() {
        // Retrieve the Customer Unit record created in @testSetup
        Customer_Unit__c customerUnit = [SELECT Id, Name, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];

        Test.startTest();
        List<Map<String, String>> result = CreditMemoController.getUnitInfo(customerUnit.Id);
        Test.stopTest();

        System.assertNotEquals(0, result.size(), 'The result should not be empty');
        Map<String, String> unitInfo = result[0];

        System.assertEquals(customerUnit.Id, unitInfo.get('Id'), 'The unit ID should match');
        System.assertEquals(customerUnit.Sales_Booking__c, unitInfo.get('SalesBookingId'), 'The Sales Booking ID should match');
        
        Sales_Booking__c salesBooking = [SELECT Name FROM Sales_Booking__c WHERE Id = :customerUnit.Sales_Booking__c LIMIT 1];
        System.assertEquals(salesBooking.Name, unitInfo.get('SalesBookingName'), 'The Sales Booking Name should match');
        
    }*/
}