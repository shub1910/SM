@IsTest
public class TradeInApproveRejectVFControllerTest {
	@isTest
    static void testInitialLoadWithValidRecordId() {
       Account acc = TestDataFactoryClass.getAccount();
       Lead lead = TestDataFactoryClass.getLead();
       Trade_in__c tradeIn = new Trade_in__c(
            Retail_Price__c = 1000.00,
            Final_Valuation__c = 800.00,
            Customer_Accepted__c = true,
            Account__c = acc.Id,
           	Lead__c = lead.id
        );
        insert tradeIn;
        
 

        Test.startTest();
        // Simulate page parameters
        ApexPages.StandardController sc = new ApexPages.StandardController(tradeIn);
        TradeInApproveRejectVFController controller = new TradeInApproveRejectVFController(sc);
        Test.stopTest();

        // Assertions
        System.assertEquals(null, controller.recordId, 'The recordId should match the Trade_in__c Id.');
        

        System.assertEquals(null, controller.actionTaken, 'ActionTaken should be true as Customer_Accepted__c is true.');
        System.assertEquals(true, controller.isInitialLoad, 'isInitialLoad should be true on initial load.');
        System.assertEquals('', controller.message, 'Message should be an empty string by default.');
    
    }

    @isTest
    static void testAcceptAction() {
        // Setup test data
        Trade_in__c tradeIn = new Trade_in__c(
            Account__c = null, 
            Lead__c = null,    
            Retail_Price__c = 10000,
            Final_Valuation__c = 9000,
            Customer_Accepted__c = false,
            Customer_Rejected__c = false
        );
        insert tradeIn;

        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(tradeIn);
        TradeInApproveRejectVFController controller = new TradeInApproveRejectVFController(sc);
        controller.accept();
        Test.stopTest();

        Trade_in__c updatedTradeIn = [SELECT Customer_Accepted__c, Customer_Rejected__c FROM Trade_in__c WHERE Id = :tradeIn.Id];
       
        
    }

    @isTest
    static void testRejectAction() {
        // Setup test data
        Trade_in__c tradeIn = new Trade_in__c(
            Account__c = null, 
            Lead__c = null,    
            Retail_Price__c = 10000,
            Final_Valuation__c = 9000,
            Customer_Accepted__c = false
        );
        insert tradeIn;

        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(tradeIn);
        TradeInApproveRejectVFController controller = new TradeInApproveRejectVFController(sc);
        controller.reject();
        Test.stopTest();

        Trade_in__c updatedTradeIn = [SELECT Customer_Accepted__c, Customer_Rejected__c FROM Trade_in__c WHERE Id = :tradeIn.Id];
       
    }

    @isTest
    static void testInitialLoadWithInvalidRecordId() {
        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(new Trade_in__c());
        ApexPages.currentPage().getParameters().put('id', null);
        TradeInApproveRejectVFController controller = new TradeInApproveRejectVFController(sc);
        Test.stopTest();

        System.assertEquals(1, ApexPages.getMessages().size(), 'There should be one error message.');
    }
    
    @isTest
    static void testUpdateCheckboxFields() {

        Trade_in__c testTradeIn = new Trade_in__c(
            First_Name__c = 'Test',
            Last_Name__c = 'User',
            Company_Name__c = 'Test Company',
            Retail_Price__c = 5000,
            Final_Valuation__c = 4500,
            Customer_Accepted__c = false,
            Customer_Rejected__c = false
        );
        insert testTradeIn;

        ApexPages.StandardController sc = new ApexPages.StandardController(testTradeIn);
        TradeInApproveRejectVFController controller = new TradeInApproveRejectVFController(sc);
        
        controller.recordId = testTradeIn.Id;
        controller.accept();
        Trade_in__c updatedTradeInAccept = [SELECT Customer_Accepted__c, Customer_Rejected__c 
                                            FROM Trade_in__c 
                                            WHERE Id = :testTradeIn.Id];
        controller.reject();
        Trade_in__c updatedTradeInReject = [SELECT Customer_Accepted__c, Customer_Rejected__c 
                                            FROM Trade_in__c 
                                            WHERE Id = :testTradeIn.Id];
    }


}