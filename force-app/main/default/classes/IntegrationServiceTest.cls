@isTest
public class IntegrationServiceTest {
    
    @testSetup
    static void setupTestData() {
        
        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-15);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+15);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;
        
        Project__c project = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates'
        );
        insert project;
        
        // Create a test Account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        
        // Create a Sales Booking linked to the Account
        Sales_Booking__c testSalesBooking = new Sales_Booking__c(Account__c = testAccount.Id);
        insert testSalesBooking;
        
        // Create a Customer Unit linked to the Sales Booking
        Customer_Unit__c testCustomerUnit = new Customer_Unit__c(Sales_Booking__c = testSalesBooking.Id);
        insert testCustomerUnit;
        
        // Create PDC records for testing
        List<PDC__c> pdcs = new List<PDC__c>();
        for (Integer i = 0; i < 10; i++) {
            pdcs.add(new PDC__c(
                Customer_Unit__c = testCustomerUnit.Id,
                Inventory_cheque_status__c = 'Clear',
                Cheque__c = 'CHK' + i,
                Cheque_Amount__c = 1000 + i * 100,
                Cheque_Date__c = System.today().addDays(-i),
                Synch_PDC_to_Oracle__c = false
            ));
        }
        insert pdcs;
        
        List<Inventory__c> Inventories = new List<Inventory__c>();
        for (Integer i = 0; i < 10; i++) {
            Inventories.add(new Inventory__c(
                Project__c = project.Id,
                Inventory_Status__c = 'Available',
                Unit_Price_Number__c = 100,
                Approval_Check__c = false,
                Approval_Status__c = 'Approved'
            )
                           );
        }
        insert Inventories;
        
        List<Invoice__c> invoices = new List<Invoice__c>();
        for (Integer i = 0; i < 10; i++) {
            invoices.add(
                new Invoice__c(
                    Sales_Booking__c = testSalesBooking.Id,
                    Customer_Unit__c = testCustomerUnit.id,
                    Validated__c=true,
                    Sync_Invoice_to_Oracle__c=false,
                    Invoice_Category__c='Actual'
                )
            );
        }
        insert invoices;
    }
    
    
    @isTest
    static void testMethodBatch(){
        List<Sobject> recordList = createSobjects(10);
        system.debug('recordList>>'+recordList.size());
        IntegrationService intSer = new IntegrationService();
        IntegrationService.handleIntegrations('Test', recordList);        
    }   
    
    @isTest
    static void testMethodQuable(){
        List<Sobject> recordList1 = createSobjects(1);
        system.debug('recordList>>'+recordList1);
        IntegrationService.handleIntegrations('Test', recordList1);
    }   
    
    @isTest
    static void IntegrationHandlerBatchIterable_Test(){
        List<Sobject> recordList = createSobjects(1);
        IntegrationHandlerBatchIterable btch;
        btch= new IntegrationHandlerBatchIterable('PDC_Inventory_Callout',recordList,1);
        btch.execute(null,recordList);
        btch= new IntegrationHandlerBatchIterable('PropertyMaster_Callout',recordList,1);
        btch.execute(null,recordList);
        btch= new IntegrationHandlerBatchIterable('Revenue_API',recordList,1);
        btch.execute(null,recordList);
        
        btch.start(null);
        btch.finish(null);
    }
    
    @isTest
    static void IntegrationHandlerQueueable_Test(){
        List<Sobject> recordList = createSobjects(1);
        IntegrationHandlerQueueable btch;
        btch= new IntegrationHandlerQueueable('PDC_Inventory_Callout',recordList);
        btch.execute(null);
        btch= new IntegrationHandlerQueueable('PropertyMaster_Callout',recordList);
        btch.execute(null);
        btch= new IntegrationHandlerQueueable('Revenue_API',recordList);
        btch.execute(null);
        
    }
    
    @isTest
    static void IntegrationHandlerIterator_Test(){
        List<Sobject> recordList = createSobjects(2);        
        Test.startTest();
        Database.executeBatch(new IntegrationHandlerBatchIterable('PropertyMaster_API', recordList, 2), 2);
        Test.stopTest();
    }
    
    @isTest
    static void PDCTestMethod(){
        Test.startTest();
        List<PDC__c> pdcs = [SELECT Id, Synch_PDC_to_Oracle__c FROM PDC__c ];
        system.debug('pdcs>>'+pdcs.size());
        pdcs[0].Synch_PDC_to_Oracle__c=true;
        update pdcs;
        Test.stopTest();
    } 
    @isTest
    static void InventoryTestMethod(){
        Test.startTest();
        List<Inventory__c> Inventories = [SELECT Id, DEWA_Number__c FROM Inventory__c ];
        system.debug('pdcs>>'+Inventories.size());
        for(Inventory__c inv: Inventories){
            inv.DEWA_Number__c='100';
        }
        update Inventories;
        Test.stopTest();
    }  
    
    @isTest
    static void InvoiceTestMethod(){
        
        List<Invoice__c> objs = [SELECT Id, Sync_Invoice_to_Oracle__c FROM Invoice__c ];
        system.debug('pdcs>>'+objs.size());       
        objs[0].Sync_Invoice_to_Oracle__c=true;
        update objs[0];
        objs[0].Sync_Invoice_to_Oracle__c=false;
        update objs[0];
    }
    @isTest
    static void InvoiceTestMethod2(){
        List<Invoice__c> objs = [SELECT Id, Sync_Invoice_to_Oracle__c FROM Invoice__c where Sync_Invoice_to_Oracle__c=false  ];
        for(Invoice__c obj: objs){
            obj.Sync_Invoice_to_Oracle__c=true;
        }
        Test.startTest();
        update objs;
        Test.stopTest();
    }
    
    static List<Sobject> createSobjects(Integer count){
        List<Sobject> sobLst = new List<Sobject>();
        system.debug('count>>'+count);
        for(Integer i=0;i<count; i++){
            sobLst.add(new Account());
            system.debug('recordList>>'+sobLst.size());
        }
        return sobLst;
    }
    
    
}