@isTest
public class convertInvoiceToActualBatchUpdatedTest {
    @TestSetup
    public static void testData(){
        Oracle__c OracleCred = new Oracle__c();
        OracleCred.Name = 'Oracle Cred';
        OracleCred.Username__c = 'Salesforce';
        OracleCred.Password__c = 'Sales$*2024';
        insert OracleCred;
         List<String> projectCodeList = new List<String>();
        Payment_Call_Filter__mdt paymentMdtDetails = [SELECT Id, Label, Project_Codes__c, DueDate__c, oracleSynch__c FROM Payment_Call_Filter__mdt WHERE Label = 'Actual Invoice Generation' LIMIT 1];
        Date nextDate = paymentMdtDetails.DueDate__c;
        String projCode = paymentMdtDetails.Project_Codes__c;
        if (String.isNotBlank(projCode)) {
            projectCodeList = projCode.split(',');
        }
        Lead testLead = TestDataFactoryClass.getLead();
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(1,true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, false);
        //projList[0].Country__c = 'United Arab Emirates';
        projList[0].Project_Currency__c = 'OMR';
        projList[0].Project_Code__c = projectCodeList.size() > 0 ? projectCodeList[0] : 'AIDA';
        insert projList;
        List<Building__c> buildList = TestDataFactoryClass.createBuildingRecord(1,projList[0].Id,false);
        buildList[0].Completion_Date__c = System.today().addMonths(10);
        buildList[0].Handover_Date__c = System.today().addMonths(10);
        buildList[0].Estimated_Completion_Date__c = System.today().addMonths(9);
        buildList[0].Estimated_Handover_Date__c = System.today().addMonths(8);
        insert buildList;
        List<Inventory__c> InvList = TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, buildList[0].Id,false);
        InvList[0].Usage_Type__c = 'Residential';
        insert InvList;
        Test.setMock(HttpCalloutMock.class, new RestMock());
        Test.startTest();
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(testLead.Id, accList[0].Id, projList[0].Id, 1, true);
        List<Customer_Unit__c> CusUnitList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, buildList[0].Id,InvList[0].Id,sbList[0].Id,1,true);
        Payment_Plan__c payp = new Payment_Plan__c(Name = 'Test Payment', Active__c = true, Building__c = buildList[0].Id, Project__c = projList[0].Id);
        insert payp;
        
        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(Customer_Unit__c = CusUnitList[0].Id, Discount__c = 10, Payment_Plan__c = payp.Id, Sales_Booking__c = sbList[0].Id, Is_Active__c=true);
        insert spp;
        Payment_Milestones__c testPaymentMilestone2 = new Payment_Milestones__c(
            Milestone_Event__c = '9 MONTHS FROM COMPLETION DATE',
            Milestone_Event_Arabic__c = '2تيستت',
            Active__c = true,
            Type__c = 'Date Based',
            Event_Type__c = 'Months',
            Months__c = 9
        );
        insert testPaymentMilestone2;
        Payment_Line_Item__c pli1 = new Payment_Line_Item__c();
        pli1.Selected_Payment_Plan__c = spp.id;
        pli1.Installment__c = 'I0002';
        pli1.Milestone__c = testPaymentMilestone2.Id;
        pli1.Payment_Date__c = (nextDate != null) ? nextDate :System.today();
        pli1.Percent__c = 5;
        insert pli1;
        Payment_Line_Item__c pli2 = new Payment_Line_Item__c();
        pli2.Selected_Payment_Plan__c = spp.id;
        pli2.Installment__c = 'I0002';
        pli2.Milestone__c = testPaymentMilestone2.Id;
        pli2.Payment_Date__c = (nextDate != null) ? nextDate :System.today();
        pli2.isProformaInvoiceGenerated__c = true;
        pli2.Percent__c = 5;
        insert pli2;
        Transaction_Type__c txnType = new Transaction_Type__c(
            Project__c = projList[0].Id,
            AR_Transaction_Type_Name__c = 'CN-TEST',
            Transaction_Category__c = 'Credit Note',
            Oracle_Transaction_Type_Name__c='Transfer from Other Unit CN',
            Transaction_Type_Description__c = projList[0].Name + '-CN-TEST'
        );
        insert txnType;
        List<Invoice__c> invoiceList = TestDataFactoryClass.createInvoices(CusUnitList[0].Id, sbList[0].Id, 1, false);
        invoiceList[0].Invoice_Category__c = 'Proforma';
        invoiceList[0].Auto_created_by_Batch__c = true;
        invoiceList[0].Payment_Term__c = pli2.Id;
        invoiceList[0].Invoice_Due_Date__c = System.Today();
        invoiceList[0].Transaction_Type__c = txnType.iD;
        insert invoiceList;
        
        List<Invoice_Item__c> invLinList = TestDataFactoryClass.createInvoiceItem(invoiceList[0].Id, 1, true);
        Test.stopTest();
    }
    
    @isTest
    public static void testconvertToActual(){
        List<Payment_Line_Item__c> pli1 = [Select Id, Name from Payment_Line_Item__c];
        Invoice__c invoice1 = [Select Id, Name from Invoice__c Limit 1];
        Test.setMock(HttpCalloutMock.class, new RestOracleMock('uit',invoice1.Id));
        Test.startTest();
        Database.executeBatch(new convertInvoiceToActualBatchUpdated(),25);

        convertInvoiceToActualBatchUpdated batchJob = new convertInvoiceToActualBatchUpdated();
        Database.executeBatch(batchJob);
        
        Test.stopTest();
    }
    
    @isTest
    public static void testcreateAndConvert(){
        Invoice__c invoice1 = [Select Id, Name from Invoice__c Limit 1];
        Test.setMock(HttpCalloutMock.class, new RestOracleMock('uit',invoice1.Id));
        Test.startTest();
        Database.executeBatch(new convertInvoiceToActualBatchUpdated(),25);
        Test.stopTest();
    }
    
    @isTest
    public static void testSchedule(){
        String CRON_EXP = '0 0 0 3 9 ? 2042';
        Invoice__c invoice1 = [Select Id, Name from Invoice__c Limit 1];
        Test.setMock(HttpCalloutMock.class, new RestOracleMock('uit',invoice1.Id));
        Test.startTest();
        String jobId = System.schedule('testBasicScheduledApex',CRON_EXP, new convertInvoiceToActualBatchUpdated());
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
    
    class RestOracleMock implements HttpCalloutMock {
        public String type;
        public string recId;
        public RestOracleMock(String type, String recId){
            this.type = type;
            this.recId = recId;
        }
        public HTTPResponse respond(HTTPRequest req) {
            //String fullJson = '{"access_token":"64fr37423"}';
            Integer i=0;
            if(type == 'type'){
                i++;
                type = ' ';
                HTTPResponse res = new HTTPResponse();
                //res.setBody(fullJson);
                res.setBody('{"token":"64fkl37423' +i+'"}');
                res.setStatusCode(200);
                return res;
            }
            else{
                
                HTTPResponse res = new HTTPResponse();
                //res.setBody(fullJson);
                res.setBody('[{"invoiceId": "'+recId+'","invoiceNumber":"23456","oracleInvoiceNumber":"23456","oracleInvoiceId":"678","retStatus":"S","retMessage":"Invoice created Successfully"}]');
                res.setStatusCode(200);
                return res;
                //type = 'type';
            }
            
        }
    }
}