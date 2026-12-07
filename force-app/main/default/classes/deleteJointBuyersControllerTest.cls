@isTest
public class deleteJointBuyersControllerTest {
	@testSetup
    static void setupTestData() {
        List<CRM_Mandatory_Document__mdt> metadataRecords =[SELECT Id, Document_Type__c, Is_Required__c, Buyer_Type__c FROM CRM_Mandatory_Document__mdt WHERE Support_Process__c =  'Deletion of Joint Buyer' LIMIT 1];
      
        Sales_Booking__c salesBooking = new Sales_Booking__c();
        insert salesBooking;

        Customer_Unit__c unit = new Customer_Unit__c(Sales_Booking__c = salesBooking.Id);
        insert unit;

        List<Buyer__c> buyers = new List<Buyer__c>();
        for (Integer i = 0; i < 3; i++) {
            buyers.add(new Buyer__c(
                Sales_Booking__c = salesBooking.Id,
                Name = 'Buyer ' + i,
                Email__c = 'buyer' + i + '@example.com',
                Ownership_Percentage__c = 50,
                UAE_Residence__c = true,
                Primary_Party__c = i == 0
            ));
        }
        insert buyers;

        Case caseObj = new Case(Subject = 'Test Case');
        insert caseObj;

        List<Joint_Buyer__c> jointBuyers = new List<Joint_Buyer__c>();
        for (Buyer__c buyer : buyers) {
            jointBuyers.add(new Joint_Buyer__c(
                Buyer__c = buyer.Id,
                Case__c = caseObj.Id,
                Action_Type__c = 'Retained',
                Ownership_Percentage__c = buyer.Ownership_Percentage__c
            ));
        }
        insert jointBuyers;
    }
    @isTest
    static void testGetJointBuyerForUnit() {
        // Fetch test unit
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];

        Test.startTest();
        deleteJointBuyersController.InitValue result = deleteJointBuyersController.getJointBuyerForUnit(unit.Id);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(unit.Id, result.unitId, 'Unit IDs should match');
        System.assertNotEquals(0, result.buyers.size(), 'Buyers list should not be empty');
       
    }
    @isTest
    static void testInsertJointBuyer() {
        // Prepare input
        Buyer__c buyer = [SELECT Id FROM Buyer__c LIMIT 1];
        Case caseObj = [SELECT Id FROM Case LIMIT 1];
        List<deleteJointBuyersController.BuyerWrapper> buyerWrappers = new List<deleteJointBuyersController.BuyerWrapper>();
        deleteJointBuyersController.BuyerWrapper wrapper = new deleteJointBuyersController.BuyerWrapper();
        wrapper.buyerId = buyer.Id;
        wrapper.ownershipPercent = 50;
        wrapper.isAdded = true;
        buyerWrappers.add(wrapper);

        String buyerInfoStr = JSON.serialize(buyerWrappers);

        Test.startTest();
        Map<String, Object> result = deleteJointBuyersController.insertJointBuyer(buyerInfoStr, caseObj.Id);
        Test.stopTest();

        System.assertEquals('success', result.get('status'), 'Status should be success');
        System.assertNotEquals(null, result.get('payload'), 'Payload should not be null');
    }
    @isTest
    static void testAddOrDeleteJointBuyers() {
        // Fetch test case
        Case caseObj = [SELECT Id FROM Case LIMIT 1];
        List<Id> caseIds = new List<Id>{ caseObj.Id };

        Test.startTest();
        deleteJointBuyersController.addOrdeleteJointBuyers(caseIds);
        Test.stopTest();

        List<Buyer__c> buyers = [SELECT Id FROM Buyer__c];
        System.assertNotEquals(0, buyers.size(), 'Buyers should exist');
    }
	@isTest
    static void testSaveCaseNDocument() {
        // Fetch test case
        Case caseObj = [SELECT Id FROM Case LIMIT 1];
        Document__c document = new Document__c();
        insert document;

        List<String> documentIds = new List<String>{ document.Id };

        Test.startTest();
        Map<String, Object> result = deleteJointBuyersController.saveCaseNDocument(documentIds, caseObj.Id);
        Test.stopTest();

        System.assertEquals('success', result.get('status'), 'Status should be success');
    }
}