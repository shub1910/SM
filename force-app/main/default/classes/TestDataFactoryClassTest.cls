@isTest
public class TestDataFactoryClassTest {
     @testSetup
    static void setup() {
        
        Exception__c ex =new Exception__c(
        Output__c = 'ABCD');
        insert ex;
    }
    
    @isTest
    public static void testAllmethods(){
        Exception__c ex =[Select id from Exception__c];
        Account acc = TestDataFactoryClass.getAccount();
        Lead lead = TestDataFactoryClass.getLead();
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(1, true);
        List<Contact> conList = TestDataFactoryClass.createContact(1, true, accList[0].Id);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, true);
        List<Building__c> builList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
        List<Floor__c> FloorList = TestDataFactoryClass.createFloorRecord(1,builList[0].Id, projList[0].Id, true);
        List<Inventory__c> invenList =TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, builList[0].Id, false);
        Test.setMock(HttpCalloutMock.class, new RestMock());
        Test.startTest();
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(lead.Id, accList[0].Id, projList[0].Id, 1, true);
        List<Customer_Unit__c> csuList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, builList[0].Id, invenList[0].Id, sbList[0].Id, 1, true);
        List<Invoice__c> invoiceList = TestDataFactoryClass.createInvoices(csuList[0].Id, sbList[0].Id, 1, true);
        List<Invoice_Item__c> invItemList = TestDataFactoryClass.createInvoiceItem(invoiceList[0].Id, 1, true);
        List<Receipt__c> recList = TestDataFactoryClass.createReceipts(csuList[0].Id, sbList[0].Id, 1, true);
       	List<Transaction__c> transList = TestDataFactoryClass.createTransactions(recList[0].Id, invItemList[0].Id, 1, true);
        List<Operating_Units__c> opUnitList = TestDataFactoryClass.createOperatingUnits(1, true);
        List<Agency__c> agencyList = TestDataFactoryClass.createAgencies(1, true);
        List<EOI__c> eoiList = TestDataFactoryClass.createEOIs(1,true,projList[0].Id,agencyList[0].Id);
        List<Receipt_Method__c> recMethList = TestDataFactoryClass.createReceiptMethod(1, true);
		List<Advance__c> advanceList = TestDataFactoryClass.createAdvances(csuList[0].Id, sbList[0].Id, 1, true);
       	List<Credit_Memo__c>  creditList = TestDataFactoryClass.createCreditMemo(csuList[0].Id, 1, true);
        List<Case> caseList = TestDataFactoryClass.createCase(1, true, sbList[0].Id);
        List<Buyer__c> BuyerList = TestDataFactoryClass.createBuyer(1, true, sbList[0].Id);
        Lead newLead = TestDataFactoryClass.createLead('Test Lead','New','test1@gmail.com','85247136');
        Campaign__c campaign = TestDataFactoryClass.createCampaign('Test Campaign','Test', Date.today(),Date.today());
        Agency_Onboarding__c AgencyOnboardingList = TestDataFactoryClass.createAgencyOnboardingRecord('Under Approval', 'test@gmail.com', 'signatory2@example.com');
        
        //
        Customer_Unit_Other_Charges__c additionalCharges = TestDataFactoryClass.createAdditionalCharges(sbList[0], csuList[0], true);
        Additional_Charge_Line_Item__c chargeLineItem = TestDataFactoryClass.createAdditionalChargeLineItem(additionalCharges, 100.0, Date.today().addDays(30));
        Transaction_Type__c transactionType = TestDataFactoryClass.createTransactionType(true,projList[0], 'Residential', 'Test Memo Line', 5.0);
        List<Other_Charges__c> otherChargesList = TestDataFactoryClass.createOtherCharges(2, projList[0].Id, true);
        List<Payment_Milestones__c> paymentMilestonesList = TestDataFactoryClass.createPaymentMilestones(2, true);
        Test.stopTest();
    }
    
    class RestMock implements HttpCalloutMock {

        public HTTPResponse respond(HTTPRequest req) {
            String fullJson = '{"access_token":"64fr37423"}';
            HTTPResponse res = new HTTPResponse();
            res.setBody(fullJson);
            res.setStatusCode(400);
            return res;
        }
    }

}