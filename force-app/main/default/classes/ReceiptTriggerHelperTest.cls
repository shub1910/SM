@isTest
public class ReceiptTriggerHelperTest {
    
    @testSetup
    static void setupTestData() {    
        LeadTriggerHandler.bypassTrigger = true;
        Currency_Conversion_Rate__c cur = new Currency_Conversion_Rate__c();
        cur.From_Currency__c ='USD';
        cur.Rate_Type__c= 'Samana_Corporate';
        cur.Rate__c =3.14;
        cur.Rate_Date__c = Date.Today();
        insert cur;

        Currency_Conversion_Rate__c corporateRate = new Currency_Conversion_Rate__c();
        corporateRate.From_Currency__c = 'USD';
        corporateRate.Rate_Type__c = 'Corporate';
        corporateRate.Rate__c = 3.67;
        corporateRate.Rate_Date__c = Date.today();
        insert corporateRate;
        
        List<Receipt__c> receipts = new List<Receipt__c>();
        for (Integer i = 0; i < 2; i++) {
            receipts.add(new Receipt__c(
                Cheque_Type__c = 'PDC',
                Oracle_Receipt_Status__c = 'CLEARED',
                Cheque__c = 'Cheque' + i,
                Cheque_Date__c = Date.today().addDays(10),
                Receipt_Amount_Number__c = 1000 + i,
                Sync_Receipt_to_Oracle__c = true,
                Unidentified__c = true
            ));
        }
        receipts.add(new Receipt__c(
            //Cheque_Type__c = 'CDC',
            Oracle_Receipt_Status__c = 'CLEARED',
            // Cheque__c = 'Cheque' + i,
            // Cheque_Date__c = Date.today().addDays(10),
            Receipt_Amount_Number__c = 1000 ,
            Sync_Receipt_to_Oracle__c = true,
            Unidentified__c = true
        ));
        insert receipts;
        Project__c proj = new Project__c(Name = 'Test Project'); //K1
        insert proj;  //K1
        Account acc = new Account(Name = 'Test Account', Email_Address__c = 'test@gmail.com');
        Insert acc;
        
        Sales_Booking__c sb = new Sales_Booking__c(Account__c = acc.Id);
        insert sb;
        
        Customer_Unit__c testCU = new Customer_Unit__c(
            Sales_Booking__c = sb.id,
            Account__c =acc.id,   //K1
            Project__c = proj.id           //K1
        );
        insert testCU;
        
        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        glPeriod.Module__c='GL';
        glPeriod.Oracle_Period_Id__c='testGL';
        glPeriod.PeriodEndDate__c = Date.today().addYears(10);
        glPeriod.PeriodStartDate__c= Date.today().addYears(-10);
        glPeriod.Status__c='Open';
        insert glPeriod;
        
        GL_Period_Master__c glPeriod1 = new GL_Period_Master__c();
        glPeriod1.Module__c='AP';
        glPeriod1.Oracle_Period_Id__c='testAP';
        glPeriod1.PeriodEndDate__c = Date.today().addYears(10);
        glPeriod1.PeriodStartDate__c= Date.today().addYears(-10);
        glPeriod1.Status__c='Open';
        insert glPeriod1;
        
        Transaction_Type__c Ttype= new Transaction_Type__c(); //K1
        Ttype.Transaction_Category__c='Debit Note';
        Ttype.Project__c =proj.id;
        insert Ttype;                 //K1
    }
    
    @isTest
    static void testServiceChargePercentInvCreation() {
        Sales_Booking__c sb = new Sales_Booking__c(
            Deal_Submission_Date__c = Date.today().addDays(-10)
        );
        insert sb;
        
        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'Test Unit',
            Selling_Price_Number__c = 100000,
            VAT_Amount__c = 0,
            Admin_Fee__c = 500,
            Registration_Fees_Number__c = 300,
            Realise_Collection__c = 0,
            Sales_Booking__c = sb.Id
        );
        insert cu;

        Operating_Units__c ou = new Operating_Units__c(Name = 'Test Project 2');
        insert ou;
        
        Receipt_Method__c rm = new Receipt_Method__c(Mode_Of_Payment__c = 'Cash', Business_Unit__c = ou.Id);
        insert rm;
        
        Receipt__c r1 = new Receipt__c(
            Mode_of_Payment__c = 'Credit Card',
            Customer_Unit__c = cu.Id,
            Receipt_Amount_Number__c = 30000,
            Exchange_Rate__c  = 1,
            Service_Charge_Percent__c = 2,
            Oracle_Receipt_Status__c = 'CLEARED',
            Charges_Born_By_Customer__c = 'Yes',
            Sales_Booking__c = sb.Id,
            Unidentified__c = false,
            Operating_Unit__c = ou.Id
        );

        Receipt__c r2 = new Receipt__c(
            Mode_of_Payment__c = 'Credit Card',
            Customer_Unit__c = cu.Id,
            Receipt_Amount_Number__c = 25000,
            Exchange_Rate__c  = 1,
            Service_Charge_Percent__c = 2,
            Oracle_Receipt_Status__c = 'CLEARED',
            Charges_Born_By_Customer__c = 'Yes',
            Sales_Booking__c = sb.Id,
            Unidentified__c = false
        );

        insert new List<Receipt__c>{r1, r2};

        List<Receipt__c> newRecs = [
            SELECT Id, Mode_of_Payment__c, Customer_Unit__c, Receipt_Amount_Project_Currency__c,
                   Service_Charge_Percent__c, Oracle_Receipt_Status__c,
                   Charges_Born_By_Customer__c, Sales_Booking__c, Unidentified__c,
                   Sales_Booking__r.Deal_Submission_Date__c
            FROM Receipt__c
            WHERE Id IN :new List<Id>{r1.Id, r2.Id}
        ];

        Map<Id, Receipt__c> oldMap = new Map<Id, Receipt__c>();
        for(Receipt__c rec : newRecs) {
            Receipt__c oldRec = rec.clone(false, true, false, false);
            oldRec.Oracle_Receipt_Status__c = 'PENDING';
            oldMap.put(rec.Id, oldRec);
         }

        Test.startTest();
        //ReceiptTriggerHelper.serviceChargePercentInvCreation(newRecs, oldMap);
        Test.stopTest();

        List<Receipt__c> receiptsAfter = [
            SELECT Id FROM Receipt__c WHERE Customer_Unit__c = :cu.Id
        ];
        System.assert(receiptsAfter.size() > 0);
    }
    
    @isTest
    static void testSyncToOracle() {
        assertPositiveReceiptSync(false);
    }

    @isTest
    static void testSyncToOracleMixedAmounts() {
        assertPositiveReceiptSync(true);
    }

    private static void assertPositiveReceiptSync(Boolean unidentified) {
        Constants.isOracleSyncOn = false;
        Customer_Unit__c customerUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Operating_Units__c operatingUnit = new Operating_Units__c(Name = 'Receipt Sync Test');
        insert operatingUnit;
        Receipt_Method__c receiptMethod = new Receipt_Method__c(
            Mode_Of_Payment__c = 'Cash', Business_Unit__c = operatingUnit.Id
        );
        insert receiptMethod;
        Receipt__c positive = [SELECT Id FROM Receipt__c WHERE Cheque_Type__c = 'PDC' LIMIT 1];
        positive.Receipt_Amount_Number__c = 100;
        positive.Currency__c = 'AED';
        positive.Exchange_Rate__c = 1;
        positive.Receipt_Date__c = Date.today();
        positive.GL_Date__c = Date.today();
        positive.GL_Date_Unidentified__c = Date.today();
        positive.Customer_Unit__c = customerUnit.Id;
        positive.Receipt_Method__c = receiptMethod.Id;
        update positive;

        positive = [SELECT Id, Receipt_Amount_Project_Currency__c FROM Receipt__c WHERE Id = :positive.Id];
        System.assertEquals(100, positive.Receipt_Amount_Project_Currency__c, 'Use a calculated positive amount');
        positive.Cheque_Type__c = 'CDC';
        positive.Is_Migrated__c = false;
        positive.Sync_Receipt_to_Oracle__c = true;
        positive.Sync_Unidentified_Receipt_to_Oracle__c = false;
        positive.Unidentified__c = unidentified;
        positive.Customer_KYC_Due__c = false;
        positive.OIC_Paas_Id__c = null;
        positive.UnIdentifed_OIC_Paas_Id__c = null;

        Map<Id, Receipt__c> newMap = new Map<Id, Receipt__c>{positive.Id => positive};
        if (unidentified) {
            List<Receipt__c> otherReceipts = [SELECT Id FROM Receipt__c WHERE Id != :positive.Id LIMIT 2];
            newMap.put(otherReceipts[0].Id, receiptWithSyncAmount(otherReceipts[0].Id, 0, true));
            newMap.put(otherReceipts[1].Id, receiptWithSyncAmount(otherReceipts[1].Id, -1, true));
        }

        Constants.isOracleSyncOn = true;
        ReceiptAmountCalloutMock mock = new ReceiptAmountCalloutMock();
        Test.setMock(HttpCalloutMock.class, mock);
        Test.startTest();
        ReceiptTriggerHelper.syncToOracle(newMap, null);
        Test.stopTest();

        System.assertEquals(new Set<Id>{positive.Id}, mock.receiptIds,
            'Only the positive receipt should reach the Oracle payload');
    }

    @isTest
    static void testSyncToOracleSkipsInvalidAmounts() {
        Id receiptId = [SELECT Id FROM Receipt__c LIMIT 1].Id;
        Constants.isOracleSyncOn = true;
        Test.startTest();
        Integer queriesBefore = Limits.getQueries();
        Integer dmlBefore = Limits.getDmlStatements();
        for (Decimal amount : new List<Decimal>{null, 0, -1}) {
            for (Boolean unidentified : new List<Boolean>{false, true}) {
                Receipt__c receipt = receiptWithSyncAmount(receiptId, amount, unidentified);
                Map<Id, Receipt__c> newMap = new Map<Id, Receipt__c>{receiptId => receipt};
                ReceiptTriggerHelper.syncToOracle(newMap, null);

                Receipt__c oldReceipt = receipt.clone(true, false, false, false);
                oldReceipt.Sync_Receipt_to_Oracle__c = false;
                oldReceipt.Sync_Receipt_Reversal_to_Oracle__c = false;
                receipt.OIC_Paas_Id__c = '12345';
                receipt.Is_Receipt_Reversed__c = true;
                receipt.Sync_Receipt_Reversal_to_Oracle__c = true;
                ReceiptTriggerHelper.syncToOracle(newMap,
                    new Map<Id, Receipt__c>{receiptId => oldReceipt});
            }
        }
        System.assertEquals(queriesBefore, Limits.getQueries(), 'Invalid amounts must not enter integration queries');
        System.assertEquals(dmlBefore, Limits.getDmlStatements(), 'Invalid amounts must not create integration logs');
        System.assertEquals(0, Limits.getCallouts(), 'Invalid amounts must not call Oracle');
        System.assertEquals(0, Limits.getQueueableJobs(), 'Invalid amounts must not enqueue integration jobs');
        Test.stopTest();
    }

    private static Receipt__c receiptWithSyncAmount(Id receiptId, Decimal amount, Boolean unidentified) {
        // Deserialize to exercise null/negative formula values without receipt DML validations.
        return (Receipt__c)JSON.deserialize(JSON.serialize(new Map<String, Object>{
            'Id' => receiptId, 'Receipt_Amount_Project_Currency__c' => amount,
            'Cheque_Type__c' => 'CDC', 'Is_Migrated__c' => false,
            'Sync_Receipt_to_Oracle__c' => true, 'Sync_Unidentified_Receipt_to_Oracle__c' => false,
            'Unidentified__c' => unidentified, 'Customer_KYC_Due__c' => false
        }), Receipt__c.class);
    }

    private class ReceiptAmountCalloutMock implements HttpCalloutMock {
        Set<Id> receiptIds = new Set<Id>();

        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setHeader('Content-Type', 'application/json');
            if (request.getBody().startsWith('[')) {
                List<Object> payload = (List<Object>)JSON.deserializeUntyped(request.getBody());
                for (Object item : payload) {
                    Map<String, Object> journal = (Map<String, Object>)item;
                    receiptIds.add((Id)(String)journal.get('RecordId'));
                }
                response.setBody('{"P_JSON_RESPONSE":[]}');
            } else {
                response.setBody('{"access_token":"test-token"}');
            }
            return response;
        }
    }
    @isTest
    static void testCreatePDC() {
        Receipt__c receipt = new Receipt__c(
            Cheque_Type__c = 'CDC',
            Cheque__c = 'ROUTE-HELPER-CHK',
            Cheque_Date__c = Date.today().addDays(10),
            Receipt_Amount_Number__c = 1200,
            Routing_Number__c = 'RTN-HELPER'
        );
        insert receipt;

        receipt.Cheque_Type__c = 'PDC';
        
        ReceiptTriggerHelper.createPDC(
            new Map<Id, Receipt__c>{ receipt.Id => receipt },
            null
        );
        
        List<PDC__c> pdcs = [SELECT Id, Cheque__c, Cheque_Amount__c, Cheque_Date__c, Inventory_cheque_status__c, Receipt__c, Routing_Number__c
                             FROM PDC__c
                             WHERE Receipt__c = :receipt.Id];
        System.assertEquals(1, pdcs.size(), 'One PDC record should have been created.');
        System.assertEquals('RTN-HELPER', pdcs[0].Routing_Number__c, 'Routing number should be copied from Receipt to PDC');
    }

    @isTest
    static void testSubmitForApproval() {
        // Fetch test receipt record
        Receipt__c testReceipt = [SELECT Id, Oracle_Receipt_Status__c, BTs_Receipt__c, Cheque_Type__c FROM Receipt__c LIMIT 1];
        testReceipt.Oracle_Receipt_Status__c = 'REMITTED';
        testReceipt.Cheque_Type__c = 'CDC';
        update testReceipt;
        
        // Create new and old maps
        Map<Id, Receipt__c> newMap = new Map<Id, Receipt__c>{ testReceipt.Id => testReceipt };
            Map<Id, Receipt__c> oldMap = null;
        
        Test.startTest();
        
        // Call the method
        ReceiptTriggerHelper.submitForApproval(newMap, oldMap);
        
        Test.stopTest();
        
    }
    @isTest
    static void testUpdateExchangeRateAndDate() {
        // Fetch test receipt records
        List<Receipt__c> receipts = [SELECT Id, Bank_Transaction__c, GL_Date__c, GL_Date_Unidentified__c, Receipt_Date__c, Currency__c, Exchange_Rate_Type__c FROM Receipt__c];
        
        Test.startTest();
        receipts[0].Currency__c = 'USD';
        receipts[0].Exchange_Rate_Type__c = 'Corporate';
        // Call the method
        ReceiptTriggerHelper.updateExchangeRateAndDate(receipts);
        
        Test.stopTest();
        
        // Verify that exchange rates and dates are updated correctly
        receipts = [SELECT Exchange_Rate__c, Currency__c, Exchange_Rate_Date__c FROM Receipt__c];
        
        for (Receipt__c receipt : receipts) {
            if (receipt.Currency__c == 'USD') {
                System.assertEquals(3.67, receipt.Exchange_Rate__c, 'Exchange rate should be updated correctly for USD');
                System.assertEquals(System.today(), receipt.Exchange_Rate_Date__c, 'Exchange rate date should be today');
            } else if (receipt.Currency__c == 'AED') {
                //   System.assertEquals(1, receipt.Exchange_Rate__c, 'Exchange rate should be 1 for AED');
                //  System.assertEquals(System.today(), receipt.Exchange_Rate_Date__c, 'Exchange rate date should be today');
            }
        }
    }

    @isTest
    static void testUpdateExchangeRateAndDateCreditCardBankTransaction() {
        Bank_Transaction__c bankTransaction = new Bank_Transaction__c(
            Transaction_Type__c = 'Credit Card Merchant Statement',
            Bank_Transaction_Date__c = Date.today(),
            Transaction_Time__c = Time.newInstance(1, 0, 0, 0),
            Reference_Id__c = 'CC-RECEIPT-TEST',
            Terminal_ID__c = 'TERM-001',
            Mode__c = 'E-portal',
            Card_Type__c = 'Visa',
            TRX_TYPE__c = 'Purchase',
            Status__c = 'Completed',
            Currency__c = 'AED',
            Amount__c = 1000,
            Net_Amount__c = 970,
            Payout_ID__c = 'PAYOUT-001',
            Merchant_Name__c = 'Test Merchant',
            EXCHANGE_RATE__c = 1,
            Original_Amount__c = 1000,
            Commission_Amount__c = 25,
            VAT_Amount__c = 5,
            Approval_Code__c = 'APPROVED',
            Card_Number__c = '411111******1111',
            International_Flag__c = 'Domestic'
        );
        insert bankTransaction;

        Date existingExchangeRateDate = Date.today().addDays(-3);
        Receipt__c receipt = new Receipt__c(
            Receipt_Amount_Number__c = 1000,
            Bank_Transaction__c = bankTransaction.Id,
            Exchange_Rate_Type__c = 'Corporate',
            Exchange_Rate_Date__c = existingExchangeRateDate
        );

        Test.startTest();
        ReceiptTriggerHelper.updateExchangeRateAndDate(new List<Receipt__c>{receipt});
        Test.stopTest();

        System.assertEquals('AED', receipt.Currency__c, 'Blank currency should default to AED');
        System.assertEquals(1, receipt.Exchange_Rate__c, 'AED exchange rate should be 1');
        System.assertEquals(existingExchangeRateDate, receipt.Exchange_Rate_Date__c, 'Credit card bank transaction receipts should keep the existing exchange rate date');
    }
    @isTest
    static void testHandleBounceCheck() {
        LeadTriggerHandler.bypassTrigger = true;
        Customer_Unit__c testCU = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        BatchCounterSettings__c  batchSetting = new BatchCounterSettings__c();    //K1
        batchSetting.Name ='PDC';
        batchSetting.Batch_Number__c =1;
        insert batchSetting;   //K1
        // Fetch test data
        Receipt__c testReceipt = new Receipt__c(
            Cheque_Type__c = 'PDC',
            Cheque__c = 'Cheque',
            Cheque_Date__c = Date.today(),        //K1
            Receipt_Amount_Number__c = 1000,
            Sync_Receipt_to_Oracle__c = true,
            Unidentified__c = true,
            GL_Date__c = Date.today(),
            Oracle_Receipt_Status__c = 'REMITTED',
            Customer_Unit__c = testCU.id
        );
        Insert testReceipt;
        
        Group collectionQueue = [SELECT Id FROM Group WHERE DeveloperName = 'Collection_Queue' LIMIT 1];
        
        
        // Old map (before update)
        Map<Id, Receipt__c> oldMap = new Map<Id, Receipt__c>();
        oldMap.put(testReceipt.Id, testReceipt.clone(false, true, false, false)); // Clone as old record
        
        Test.startTest(); 
        testReceipt.Oracle_Receipt_Status__c= 'BOUNCED';
        update testReceipt;
        // Call method
        ReceiptTriggerHelper.handleBounceCheck(new List<Receipt__c>{testReceipt}, oldMap);
        
        testReceipt.Is_Receipt_Reversed__c =true;
        testReceipt.OIC_Paas_Id__c='111';
        testReceipt.Sync_Receipt_Reversal_to_Oracle__c=true;
        update testReceipt;
        
        Test.stopTest();
        
        // Verify Case creation
        List<Case> cases = [SELECT Id, Receipt__c, Status, Priority, AccountId FROM Case WHERE Receipt__c = :testReceipt.Id];
        
        // Verify Task creation
        List<Task> tasks = [SELECT Id, Subject, Status, WhatId FROM Task WHERE WhatId = :cases[0].Id];
        // System.assertEquals(1, tasks.size(), 'A task should be created for the bounce case');
        //System.assertEquals('Open', tasks[0].Status);
        
        // Verify EmailMessage record
        List<EmailMessage> emails = [SELECT Id, Subject, ToAddress FROM EmailMessage WHERE RelatedToId = :testCU.Id];
        
    }
    
    @isTest 
    static void testReceiptReversal() {   //K1
        Receipt__c receipt = [SELECT Id  FROM Receipt__c LIMIT 1];
        receipt.Oracle_Receipt_Status__c =Constants.REVERSED;
        receipt.Customer_Unit__c =[SELECT id from Customer_Unit__c LIMIT 1].id;
        receipt.Unidentified__c=false;
        update receipt;
        
        ReceiptTriggerHelper ReceiptTriggerConst = new ReceiptTriggerHelper();
        
        EOI__c eoi = new EOI__c (Project__c = [SELECT Id  FROM Project__c LIMIT 1].id,  First_Name__c = 'Test',
                                 Last_Name__c = 'User', Email_Address__c = 'test@test.com', Mobile__c = '1234567890',
                                 Country_Code__c = 'United Arab Emirates: 971', Buyer_Type__c = 'Individual', Country__c = 'United Arab Emirates',
                                 Country_of_Residence__c = 'United Arab Emirates', //K1
                                 Cities__c = 'Dubai', First_Applicant_Address__c = 'Test Address', Passport_No__c = 'TEST123',
                                 Status__c = 'Pending Verification', Unit_Preferences__c = 'Retail', Deposit_Amount__c = 30000,
                                 Mode_of_Payment__c = 'Cash'
                                );
        insert eoi;
        receipt.Oracle_Receipt_Status__c ='REMITTED';
        update receipt;
        receipt.Oracle_Receipt_Status__c =Constants.REVERSED;
        receipt.EOI__c =eoi.id;
        update receipt; 
    }   //K1
    
    @isTest
    static void testUpdateUnitRealizedCollection() {
        Customer_Unit__c testCU = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        ReceiptTriggerHelper.UpdateUnitRealizedCollection(new List<String> { testCU.Id });
    }
    
    private class OracleCalloutMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HTTPResponse res = new HTTPResponse();
            res.setStatusCode(200);
            res.setBody('{"success": true}');
            return res;
        }
    }
    @isTest
    static void testHandleAMLCaseCreation() {
        Customer_Unit__c testCU = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        String thirdPartyMode = AppSetting__mdt.getInstance('Third_Party_MOP').Long_Text_Area_Value__c.split(',')[0].trim();
        
        // Create receipt with explicit Customer Unit
        Receipt__c receipt = new Receipt__c(
            Mode_Of_Payment__c = thirdPartyMode,
            Bank_Name__c = 'HSBC',
            Cheque_Date__c = System.today(),
            Cheque__c = '12345',
            Receipt_Amount_Number__c = 10000.0,
            Currency__c = 'AED',
            Customer_Unit__c = testCU.Id,
            Third_Party_Customer_Name__c = 'Direct Third Party',
            Third_Party_Validation_Requested__c = false
        );
        insert receipt;
        
        Test.startTest();
        receipt.Third_Party_Validation_Requested__c = true;
        update receipt;
        Test.stopTest();
        
        Map<Id, Case> caseByReceiptId = new Map<Id, Case>();
        for (Case createdCase : [
            SELECT Id, Receipt__c, Customer_Representative_Name__c
            FROM Case
            WHERE RecordType.Name = 'Receipt Allocation'
            AND Receipt__c = :receipt.Id
        ]) {
            caseByReceiptId.put(createdCase.Receipt__c, createdCase);
        }

        System.assertEquals(1, caseByReceiptId.size(), 'Third-party receipt should create a Receipt Allocation case');
        System.assertEquals(
            'Direct Third Party',
            caseByReceiptId.get(receipt.Id).Customer_Representative_Name__c,
            'Third party name should copy to the receipt allocation case when Customer Unit is present'
        );
    }

    @isTest
    static void testUpdateReceiptMethodName() {
        Project__c proj = [SELECT Id, Operating_Unit__c FROM Project__c LIMIT 1];
        Operating_Units__c ou = new Operating_Units__c(Name = 'Test OU');
        insert ou;
        proj.Operating_Unit__c = ou.Id;
        update proj;

        Receipt_Method__c rm = new Receipt_Method__c(
            Name = 'Test RM',
            Receipt_Method_ID__c = 'RM-123',
            Mode_Of_Payment__c = 'Cheque',
            Project__c = proj.Id
        );
        insert rm;

        Customer_Unit__c testCU = [SELECT Id, Project__c FROM Customer_Unit__c LIMIT 1];

        Receipt__c rec = new Receipt__c(
            Customer_Unit__c = testCU.Id,
            Mode_Of_Payment__c = 'Cheque',
            Receipt_Amount_Number__c = 500,
            Receipt_Method_ID__c = null,
            Bank_Transaction__c = null,
            Cheque_Type__c = 'CDC',
            Project__c = proj.Id
        );
        insert rec;

        Test.startTest();
        ReceiptTriggerHelper.UpdateReceiptMethodName(new List<Receipt__c>{rec});
        Test.stopTest();

        Receipt__c updatedRec = [SELECT Receipt_Method_ID__c FROM Receipt__c WHERE Id = :rec.Id];
    }
    @isTest
    static void testSetGLDates() {
        Customer_Unit__c testCU = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Receipt__c rec = new Receipt__c(
            Customer_Unit__c = testCU.Id,
            Mode_Of_Payment__c = 'Cheque',
            Receipt_Amount_Number__c = 500,
            Oracle_Receipt_Status__c = 'CLEARED',
            Unidentified__c = false,
            GL_Date__c = null
        );
        insert rec;

        Map<Id, Receipt__c> oldMap = new Map<Id, Receipt__c>();
        Receipt__c oldRec = rec.clone(true, true, false, false);
        oldRec.Oracle_Receipt_Status__c = 'PENDING';
        oldMap.put(rec.Id, oldRec);

        Test.startTest();
        ReceiptTriggerHelper.setGLDates(new List<Receipt__c>{rec}, oldMap, false);
        Test.stopTest();
    }

    @isTest
    static void testCreateAMLCaseForReceipt() {
        Customer_Unit__c testCU = [SELECT Id, Account__c, Sales_Booking__c, Project__c FROM Customer_Unit__c LIMIT 1];
        Receipt__c testReceipt = [SELECT Id FROM Receipt__c LIMIT 1];
        Receipt__c convertReceipt = new Receipt__c(
            Receipt_Amount_Number__c = 1500,
            Unidentified__c = true
        );
        Receipt__c triggerReceipt = new Receipt__c(
            Receipt_Amount_Number__c = 1600,
            Unidentified__c = true
        );
        Receipt__c terminationReceipt = new Receipt__c(
            Receipt_Amount_Number__c = 1700,
            Unidentified__c = true
        );
        insert new List<Receipt__c>{ convertReceipt, triggerReceipt, terminationReceipt };

        Map<String, String> missingCuResult = ReceiptTriggerHelper.createAMLCaseForReceipts(
            new List<ReceiptTriggerHelper.AMLCaseWrapper>{
                new ReceiptTriggerHelper.AMLCaseWrapper(testReceipt.Id, UserInfo.getUserId(), true)
            }
        );
        System.assertEquals('Customer Unit not found', missingCuResult.get(testReceipt.Id), 'Missing Customer Unit should be reported without DML');

        Calling_List__c callingList = new Calling_List__c(
            RecordTypeId = Schema.SObjectType.Calling_List__c.getRecordTypeInfosByDeveloperName().get('Collection_List').getRecordTypeId(),
            Account__c = testCU.Account__c,
            Customer_Unit__c = testCU.Id,
            Sales_Booking__c = testCU.Sales_Booking__c,
            Project__c = testCU.Project__c,
            OwnerId = UserInfo.getUserId()
        );
        insert callingList;
        
        Test.startTest();
        String resultConvert = ReceiptTriggerHelper.createAMLCaseForReceipt(testReceipt.Id, testCU.Id, true);
        String secondConvertResult = ReceiptTriggerHelper.createAMLCaseForReceipt(
            convertReceipt.Id,
            testCU.Id,
            true,
            null
        );
        Map<String, String> triggerResult = ReceiptTriggerHelper.createAMLCaseForReceipts(
            new List<ReceiptTriggerHelper.AMLCaseWrapper>{
                new ReceiptTriggerHelper.AMLCaseWrapper(
                    triggerReceipt.Id,
                    testCU.Id,
                    false,
                    null
                )
            }
        );
        String thirdPartyConvertResult = ReceiptTriggerHelper.createAMLCaseForReceipt(
            terminationReceipt.Id,
            testCU.Id,
            true,
            'Termination Third Party'
        );
        Test.stopTest();
        
        System.assertEquals('success', resultConvert, 'Method should return success');
        System.assertEquals('success', thirdPartyConvertResult, 'Third-party convert receipt should return success');
        System.assertEquals('success', secondConvertResult, 'Second convert receipt should return success');
        System.assertEquals('success', triggerResult.get(triggerReceipt.Id), 'Trigger receipt should return success');
        
        List<Case> cases = [SELECT Id, Status FROM Case WHERE Receipt__c = :testReceipt.Id];
        System.assert(cases.size() > 0, 'Cases should be created');
        System.assertEquals('Pending with Collection', cases[0].Status, 'Non-crossed convert receipt should keep existing collection status');

        Set<Id> receiptIds = new Set<Id>{ convertReceipt.Id, triggerReceipt.Id, terminationReceipt.Id };
        Map<Id, Case> caseByReceiptId = new Map<Id, Case>();
        for (Case receiptCase : [
            SELECT Id, Status, Receipt__c, Customer_Representative_Name__c
            FROM Case
            WHERE Receipt__c IN :receiptIds
        ]) {
            caseByReceiptId.put(receiptCase.Receipt__c, receiptCase);
        }
        System.assertEquals(
            'Pending with Collection',
            caseByReceiptId.get(terminationReceipt.Id).Status,
            'Third-party convert receipt should route to Collection'
        );
        System.assertEquals(
            'Termination Third Party',
            caseByReceiptId.get(terminationReceipt.Id).Customer_Representative_Name__c,
            'Third party name should copy for direct helper-created receipt allocation case'
        );
        System.assertEquals(
            'Pending with Collection',
            caseByReceiptId.get(convertReceipt.Id).Status,
            'Convert receipt should route to Collection'
        );
        System.assertEquals(
            'Pending with Finance',
            caseByReceiptId.get(triggerReceipt.Id).Status,
            'Trigger receipt should route to Finance'
        );
    }

    @isTest
    static void testHandleReversalTypeActionsPartialCreatesClone() {
        Customer_Unit__c testCU = [SELECT Id, Sales_Booking__c, Project__c FROM Customer_Unit__c LIMIT 1];
        Receipt__c originalReceipt = new Receipt__c(
            Customer_Unit__c = testCU.Id,
            Sales_Booking__c = testCU.Sales_Booking__c,
            Project__c = testCU.Project__c,
            Receipt_Amount_Number__c = 1800,
            Receipt_Date__c = Date.today(),
            Reversal_Date__c = Date.today(),
            GL_Date__c = Date.today(),
            Unidentified__c = false,
            Is_Converted_To_Identified__c = true
        );
        insert originalReceipt;

        Receipt__c newReceipt = [
            SELECT Id, Is_Receipt_Reversed__c, Reversal_Type__c, Bank_Transaction__c
            FROM Receipt__c
            WHERE Id = :originalReceipt.Id
        ];
        newReceipt.Reversal_Type__c = 'Partial - Receipt';

        Test.startTest();
        ReceiptTriggerHelper.handleReversalTypeActions(
            new List<Receipt__c>{ newReceipt }
        );
        Test.stopTest();

        List<Receipt__c> clonedReceipts = [
            SELECT Id, Parent_Receipt__c, Unidentified__c, Is_Converted_To_Identified__c,
                   Customer_Unit__c, Sales_Booking__c, Project__c, Sync_Unidentified_Receipt_to_Oracle__c,
                   Reversal_Date__c
            FROM Receipt__c
            WHERE Parent_Receipt__c = :originalReceipt.Id
        ];
        System.assertEquals(1, clonedReceipts.size(), 'Partial reversal should create one cloned receipt');
        System.assertEquals(null, clonedReceipts[0].Reversal_Date__c, 'Partial reversal clone should not retain the reversal date');
        Receipt__c savedOriginal = [SELECT Reversal_Date__c FROM Receipt__c WHERE Id = :originalReceipt.Id];
        System.assertEquals(Date.today(), savedOriginal.Reversal_Date__c, 'Original receipt should retain its reversal date');
        System.assertEquals(true, clonedReceipts[0].Unidentified__c, 'Cloned receipt should be unidentified');
        System.assertEquals(false, clonedReceipts[0].Is_Converted_To_Identified__c, 'Cloned receipt should not remain converted');
        System.assertEquals(null, clonedReceipts[0].Customer_Unit__c, 'Cloned receipt should clear Customer Unit');
        System.assertEquals(null, clonedReceipts[0].Sales_Booking__c, 'Cloned receipt should clear Sales Booking');
        System.assertEquals(null, clonedReceipts[0].Project__c, 'Cloned receipt should clear Project');
        System.assertEquals(true, clonedReceipts[0].Sync_Unidentified_Receipt_to_Oracle__c, 'Cloned receipt should sync as unidentified');
    }

    @isTest
    static void testHandleReversalTypeActionsFullReversesMerchantSettlement() {
        Constants.isOracleSyncOn = false;

        Bank_Transaction__c bankTransaction = new Bank_Transaction__c(
            Reference_ID__c = 'BT-FULL-REV-001',
            Bank_Transaction_Date__c = Date.today(),
            Amount__c = 1000,
            CURRENCY_CODE__c = 'AED'
        );
        insert bankTransaction;

        Receipt__c receipt = new Receipt__c(
            Bank_Transaction__c = bankTransaction.Id,
            Receipt_Amount_Number__c = 1000,
            Receipt_Date__c = Date.today(),
            GL_Date__c = Date.today()
        );
        insert receipt;

        Merchant_Settlement__c settlement = new Merchant_Settlement__c(
            Receipt__c = receipt.Id,
            Bank_Transaction__c = bankTransaction.Id,
            Currency__c = 'AED',
            Gross_Amount__c = 1000,
            Net_Amount__c = 950,
            Commission_Amount__c = 40,
            VAT_Amount__c = 10,
            Transaction_Date__c = Date.today(),
            Is_Reversed__c = false,
            Sync_Settlement_Reversal_To_Oracle__c = false
        );
        insert settlement;

        Receipt__c newReceipt = [
            SELECT Id, Is_Receipt_Reversed__c, Reversal_Type__c, Bank_Transaction__c
            FROM Receipt__c
            WHERE Id = :receipt.Id
        ];
        newReceipt.Reversal_Type__c = 'Full - Receipt & Merchant Settlement';

        Test.startTest();
        ReceiptTriggerHelper.handleReversalTypeActions(
            new List<Receipt__c>{ newReceipt }
        );
        Test.stopTest();

        Merchant_Settlement__c updatedSettlement = [
            SELECT Id, Is_Reversed__c, Sync_Settlement_Reversal_To_Oracle__c
            FROM Merchant_Settlement__c
            WHERE Id = :settlement.Id
        ];
        System.assertEquals(true, updatedSettlement.Is_Reversed__c, 'Full reversal should mark merchant settlement reversed');
        System.assertEquals(true, updatedSettlement.Sync_Settlement_Reversal_To_Oracle__c, 'Full reversal should request Oracle reversal sync');
    }

}
