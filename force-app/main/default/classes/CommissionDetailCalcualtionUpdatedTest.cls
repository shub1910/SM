@istest
public class CommissionDetailCalcualtionUpdatedTest {
    
    
    
    @TestSetup
    static void setupTestData() {
        // Get the running user's Id
        Id runningUserId = UserInfo.getUserId();

        // Query the permission set
        PermissionSet ps = [
            SELECT Id 
            FROM PermissionSet 
            WHERE Name = 'Bypass_Trigger_Flow_inventory_Permission' 
            LIMIT 1
        ];


        
        // Assign the permission set to the running user
        if(ps != null) {
            PermissionSetAssignment psa = new PermissionSetAssignment(
                AssigneeId = runningUserId,
                PermissionSetId = ps.Id
            );
            insert psa;
        }
    }
    
        @isTest
    static void testCustomPermissionAssigned() {
        User u = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        
        System.runAs(u) {
            Boolean hasPermission = FeatureManagement.checkPermission('BypassTrigger');
            System.assertEquals(true, hasPermission, 'User should have the BypassTrigger custom permission');
        }
    }
        @IsTest
    static void testsMetsahod() {
        User ue = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        
        System.runAs(ue) {
            
        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-15);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+15);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;
        
        Profile p = [SELECT Id FROM Profile WHERE Name = 'System Administrator'];
        User u = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'test@test.com',
            Username = 'test@test' + System.currentTimeMillis()+'.com',
            Alias = 'tuser',
            TimeZoneSidKey = 'GMT',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
            
        );
        insert u;
        List<Commission_Scheme__c> commssionSchemeList = new List<Commission_Scheme__c>();
        List<RecordType> schemeRT= [Select name,developerName from RecordType where SobjectType ='Commission_Scheme__c' and (developerName = 'Internal_Commission' OR developerName = 'Bonus_Commission')];
        Commission_Scheme__c commScheme =new Commission_Scheme__c(
            Status__c = 'Active', 
            Scheme_Type__c = 'Direct Sales',
            With_ROI__c = false,
            RecordTypeId = schemeRT[1].Id,
            Is_Default__c = true,
            Discounted_Plan__c  =false,
            is_100_Payment_Plan__c =false,
            Start_Date__c = Date.today().addDays(-5),
            End_Date__c =Date.today().addDays(5),
            X5_days__c =20 ,
            X8_14_days__c = 0,
            X15_27_days__c = 0,
            X28_days__c = -20,
            Property_Consultant__c = 5,
            Prop_Con_With_broker__c = 3,
            Sales_Director__c = 3,
            VP_of_Sales__c = 2,
            Individual_Broker__c=4,
            Corporate_Broker__c=6
        );
        commssionSchemeList.add(commScheme);
        Commission_Scheme__c commScheme1 =new Commission_Scheme__c(
            Status__c = 'Active', 
            Scheme_Type__c = 'Bonus Commission',
            With_ROI__c = false,
            RecordTypeId = schemeRT[0].Id,
            Is_Default__c = true,
            Discounted_Plan__c  =false,
            is_100_Payment_Plan__c =false,
            Start_Date__c = Date.today().addDays(-5),
            End_Date__c =Date.today().addDays(5),
            X5_days__c =20 ,
            X8_14_days__c = 0,
            X15_27_days__c = 0,
            X28_days__c = -20,
            Property_Consultant__c = 5,
            Prop_Con_With_broker__c = 3,
            Sales_Director__c = 3,
            VP_of_Sales__c = 2,
            Unit_Type__c = 'Studio'
            
        );
        commssionSchemeList.add(commScheme1);
        Commission_Scheme__c commScheme2 =new Commission_Scheme__c(
            Status__c = 'Active', 
            Scheme_Type__c = 'Bonus Commission',
            With_ROI__c = false,
            RecordTypeId = schemeRT[0].Id,
            Is_Default__c = true,
            Discounted_Plan__c  =false,
            is_100_Payment_Plan__c =false,
            Start_Date__c = Date.today().addDays(-5),
            End_Date__c =Date.today().addDays(5),
            X5_days__c =20 ,
            X8_14_days__c = 0,
            X15_27_days__c = 0,
            X28_days__c = -20,
            Property_Consultant__c = 5,
            Prop_Con_With_broker__c = 3,
            Sales_Director__c = 3,
            VP_of_Sales__c = 2,
            Unit_Type__c = 'Apartment'
            
        );
       commssionSchemeList.add(commScheme2);
        if(!commssionSchemeList.isEmpty()) {
            insert commssionSchemeList;
        }
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(2, true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(2, true);
        Lead lead = TestDataFactoryClass.getLead();    
        List<Building__c> builList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
        List<Transaction_Type__c> transactTypeToUpdate=new List<Transaction_Type__c>();
        transactTypeToUpdate.add(createTransactionType(false,projList[0],'Payment plan Invoices', 'Residential', 'Test Memo Line', 5.0, 'Invoice'));
        transactTypeToUpdate.add(createTransactionType(false,projList[0],'NOC for resale', 'Residential', 'Test Memo Line', 5.0, 'Invoice'));
        transactTypeToUpdate.add(createTransactionType(false,projList[0],'NOC for Title Deed Invoice', 'Residential', 'Test Memo Line', 5.0, 'Invoice'));
        transactTypeToUpdate.add(createTransactionType(false,projList[0],'Other Charges Invoice (If any)', 'Residential', 'Test Memo Line', 5.0, 'Invoice'));
        insert transactTypeToUpdate;
        Agency__c agency =new Agency__c(
            Commission__c = 2
        );
        insert agency;
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(lead.Id, accList[0].Id, projList[0].Id, 1, true);
        for(Sales_Booking__c sb:sbList){
            sb.Agency__c = agency.id;
            sb.Sales_Executive_1__c =u.Id;
            sb.Sales_Executive_2__c = u.Id;   
            sb.Sales_Executive_3__c = u.Id;   
            sb.Deal_Submission_Date__c = date.today().addDays(-5);
            sb.DP_Paid_Date__c =  date.today();
                   sb.Oqood_Status__c='Submitted to DLD';

            sb.DP_OK__c = true;
        }
        
        update sbList;
        List<Inventory__c> invenList =TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, builList[0].Id, false);
        for(Inventory__c inv : invenList){
            inv.Unit_Type__c  = 'Studio';
        }
        insert invenList;
        List<Customer_Unit__c> csuList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, builList[0].Id, invenList[0].Id, sbList[0].Id, 1, true);
        for(Customer_Unit__c cu :csuList){
            cu.Selling_Price_Number__c = 1000;
        }		
        update csuList;
        
        Payment_Plan__c paymentPlan = new Payment_Plan__c(Name = 'Test Payment Plan');
        insert paymentPlan;
        
        Selected_Payment_Plan__c selectedPaymentPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = csuList[0].Id,
            Payment_Plan__c = paymentPlan.Id,
            Is_Active__c=true,
            Sales_Booking__c=sbList[0].Id
        );
        insert selectedPaymentPlan;
        
        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = selectedPaymentPlan.Id,
            Installment__c = 'DP',
            Due_Type__c = 'Construction Based',
            Due_Amount_Number__c = 1000,
            Paid_Amount_Number__c =1000,
            VAT__c = 0.00,
            Percent__c =31
        );
        insert pli;
        
        Payment_Line_Item__c pli1 = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = selectedPaymentPlan.Id,
            Installment__c = 'DP',
            Due_Type__c = 'Construction Based',
            Due_Amount_Number__c = 1000,
            Paid_Amount_Number__c =1000,
            VAT__c = 0.00,
            Percent__c =6
        );
        insert pli1;
        
        Customer_Unit_Other_Charges__c cuc=new Customer_Unit_Other_Charges__c();
        cuc.Sales_Booking__c=sbList[0].Id;
        cuc.Customer_Unit__c=csuList[0].Id;
        cuc.Type__c='Amount';
        cuc.Rate__c=0;
        cuc.Charges_Name__c='Registration Fees';
        cuc.Amount__c=5000;
        cuc.VAT_Rate__c=0;
        insert cuc;
        
        List<Invoice__c> invoiceList = TestDataFactoryClass.createInvoices(csuList[0].Id, sbList[0].Id, 1, false);
        for(Invoice__c inv : invoiceList){
            inv.Validated__c=true;
            inv.Additional_Charges__c=cuc.id;
            inv.Payment_Term__c = pli.Id;
            inv.Sales_Booking__c = sbList[0].Id;
            
        }
        insert invoiceList;

		Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = invoiceList[0].Id,
			Due_Amount_Number__c = 100000000,
            Paid_Amount__c =100000000
        );
       insert invoiceItem;
        
 
        List<Invoice_Item__c> invItemList = TestDataFactoryClass.createInvoiceItem(invoiceList[0].Id, 1, true);
        List<Receipt__c> recList = TestDataFactoryClass.createReceipts(csuList[0].Id, sbList[0].Id, 1, true);
        List<Receipt__c> recList1 = TestDataFactoryClass.createReceipts(csuList[0].Id, sbList[0].Id, 1, false);
        recList1[0].Mode_of_Payment__c='Cash';
        insert recList1; 
  
    try {
        CommissionDetailCalcualtionUpdated.processCommissions(sbList);
    } catch (Exception e) {
        System.debug('Error while processing commissions: ' + e.getMessage());
    } 
       }
    }
    
    @IsTest
    static void testsssaMeethod() {
        User ue = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        
        System.runAs(ue) {
            
        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-15);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+15);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;
        
        Profile p = [SELECT Id FROM Profile WHERE Name = 'System Administrator'];
        User u = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'test@test.com',
            Username = 'test@test' + System.currentTimeMillis()+'.com',
            Alias = 'tuser',
            TimeZoneSidKey = 'GMT',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
            
        );
        insert u;
        List<Commission_Scheme__c> commssionSchemeList = new List<Commission_Scheme__c>();
        List<RecordType> schemeRT= [Select name,developerName from RecordType where SobjectType ='Commission_Scheme__c' and (developerName = 'Internal_Commission' OR developerName = 'Bonus_Commission')];
        Commission_Scheme__c commScheme =new Commission_Scheme__c(
            Status__c = 'Active', 
            Scheme_Type__c = 'Direct Sales',
            With_ROI__c = false,
            RecordTypeId = schemeRT[1].Id,
            Is_Default__c = true,
            Discounted_Plan__c  =false,
            is_100_Payment_Plan__c =false,
            Start_Date__c = Date.today().addDays(-5),
            End_Date__c =Date.today().addDays(5),
            X5_days__c =20 ,
            X8_14_days__c = 0,
            X15_27_days__c = 0,
            X28_days__c = -20,
            Property_Consultant__c = 5,
            Prop_Con_With_broker__c = 3,
            Sales_Director__c = 3,
            VP_of_Sales__c = 2,
            Individual_Broker__c=4,
            Corporate_Broker__c=6
        );
        commssionSchemeList.add(commScheme);
        Commission_Scheme__c commScheme1 =new Commission_Scheme__c(
            Status__c = 'Active', 
            Scheme_Type__c = 'Bonus Commission',
            With_ROI__c = false,
            RecordTypeId = schemeRT[0].Id,
            Is_Default__c = true,
            Discounted_Plan__c  =false,
            is_100_Payment_Plan__c =false,
            Start_Date__c = Date.today().addDays(-5),
            End_Date__c =Date.today().addDays(5),
            X5_days__c =20 ,
            X8_14_days__c = 0,
            X15_27_days__c = 0,
            X28_days__c = -20,
            Property_Consultant__c = 5,
            Prop_Con_With_broker__c = 3,
            Sales_Director__c = 3,
            VP_of_Sales__c = 2,
            Unit_Type__c = 'Studio'
            
        );
        commssionSchemeList.add(commScheme1);
        Commission_Scheme__c commScheme2 =new Commission_Scheme__c(
            Status__c = 'Active', 
            Scheme_Type__c = 'Bonus Commission',
            With_ROI__c = false,
            RecordTypeId = schemeRT[0].Id,
            Is_Default__c = true,
            Discounted_Plan__c  =false,
            is_100_Payment_Plan__c =false,
            Start_Date__c = Date.today().addDays(-5),
            End_Date__c =Date.today().addDays(5),
            X5_days__c =20 ,
            X8_14_days__c = 0,
            X15_27_days__c = 0,
            X28_days__c = -20,
            Property_Consultant__c = 5,
            Prop_Con_With_broker__c = 3,
            Sales_Director__c = 3,
            VP_of_Sales__c = 2,
            Unit_Type__c = 'Apartment'
            
        );
       commssionSchemeList.add(commScheme2);
        if(!commssionSchemeList.isEmpty()) {
            insert commssionSchemeList;
        }
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(2, true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(2, true);
        Lead lead = TestDataFactoryClass.getLead();    
        List<Building__c> builList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
        List<Transaction_Type__c> transactTypeToUpdate=new List<Transaction_Type__c>();
        transactTypeToUpdate.add(createTransactionType(false,projList[0],'Payment plan Invoices', 'Residential', 'Test Memo Line', 5.0, 'Invoice'));
        transactTypeToUpdate.add(createTransactionType(false,projList[0],'NOC for resale', 'Residential', 'Test Memo Line', 5.0, 'Invoice'));
        transactTypeToUpdate.add(createTransactionType(false,projList[0],'NOC for Title Deed Invoice', 'Residential', 'Test Memo Line', 5.0, 'Invoice'));
        transactTypeToUpdate.add(createTransactionType(false,projList[0],'Other Charges Invoice (If any)', 'Residential', 'Test Memo Line', 5.0, 'Invoice'));
        insert transactTypeToUpdate;
        Agency__c agency =new Agency__c(
            Commission__c = 2
        );
        insert agency;
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(lead.Id, accList[0].Id, projList[0].Id, 1, true);
        for(Sales_Booking__c sb:sbList){
            sb.Agency__c = agency.id;
            sb.Sales_Executive_1__c =u.Id;
            sb.Sales_Executive_2__c = u.Id;   
            sb.Sales_Executive_3__c = u.Id;   
            sb.Deal_Submission_Date__c = date.today().addDays(-5);
            sb.DP_Paid_Date__c =  date.today();
            sb.DP_OK__c = true;
        }
        
        update sbList;
        List<Inventory__c> invenList =TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, builList[0].Id, false);
        for(Inventory__c inv : invenList){
            inv.Unit_Type__c  = 'Studio';
        }
        insert invenList;
        List<Customer_Unit__c> csuList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, builList[0].Id, invenList[0].Id, sbList[0].Id, 1, true);
        for(Customer_Unit__c cu :csuList){
            cu.Selling_Price_Number__c = 1000;
        }		
        update csuList;
        
        Payment_Plan__c paymentPlan = new Payment_Plan__c(Name = 'Test Payment Plan');
        insert paymentPlan;
        
        Selected_Payment_Plan__c selectedPaymentPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = csuList[0].Id,
            Payment_Plan__c = paymentPlan.Id,
            Is_Active__c=true,
            Sales_Booking__c=sbList[0].Id
        );
        insert selectedPaymentPlan;
        
        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = selectedPaymentPlan.Id,
            Installment__c = 'DP',
            Due_Type__c = 'Construction Based',
            Due_Amount_Number__c = 1000,
            Paid_Amount_Number__c =1000,
            VAT__c = 0.00,
            Percent__c =31
        );
        insert pli;
        
        Payment_Line_Item__c pli1 = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = selectedPaymentPlan.Id,
            Installment__c = 'DP',
            Due_Type__c = 'Construction Based',
            Due_Amount_Number__c = 1000,
            Paid_Amount_Number__c =1000,
            VAT__c = 0.00,
            Percent__c =6
        );
        insert pli1;
        
        Customer_Unit_Other_Charges__c cuc=new Customer_Unit_Other_Charges__c();
        cuc.Sales_Booking__c=sbList[0].Id;
        cuc.Customer_Unit__c=csuList[0].Id;
        cuc.Type__c='Amount';
        cuc.Rate__c=0;
        cuc.Charges_Name__c='Registration Fees';
        cuc.Amount__c=5000;
        cuc.VAT_Rate__c=0;
        insert cuc;
        
        List<Invoice__c> invoiceList = TestDataFactoryClass.createInvoices(csuList[0].Id, sbList[0].Id, 1, false);
        for(Invoice__c inv : invoiceList){
            inv.Validated__c=true;
            inv.Additional_Charges__c=cuc.id;
            inv.Payment_Term__c = pli.Id;
            inv.Sales_Booking__c = sbList[0].Id;
            
        }
        insert invoiceList;

		Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = invoiceList[0].Id,
			Due_Amount_Number__c = 1000,
            Paid_Amount__c =1000
        );
       insert invoiceItem;
        
        PDC__c pdc = new PDC__c(Customer_Unit__c = csuList[0].Id, Inventory_cheque_status__c = 'Hold');
        insert pdc;
        List<Invoice_Item__c> invItemList = TestDataFactoryClass.createInvoiceItem(invoiceList[0].Id, 1, true);
        List<Receipt__c> recList = TestDataFactoryClass.createReceipts(csuList[0].Id, sbList[0].Id, 1, true);
        List<Receipt__c> recList1 = TestDataFactoryClass.createReceipts(csuList[0].Id, sbList[0].Id, 1, false);
        recList1[0].Mode_of_Payment__c='Cheque';
        recList1[0].Cheque_Type__c='PDC';
        insert recList1; 
  
       CommissionDetailCalcualtionUpdated.processCommissions(sbList);
    }
    }
    
        @IsTest
    static void testssaMeethod() {
        User ue = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        
        System.runAs(ue) {
            
        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-15);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+15);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;
        
        Profile p = [SELECT Id FROM Profile WHERE Name = 'System Administrator'];
        User u = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'test@test.com',
            Username = 'test@test' + System.currentTimeMillis()+'.com',
            Alias = 'tuser',
            TimeZoneSidKey = 'GMT',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
            
        );
        insert u;
        List<Commission_Scheme__c> commssionSchemeList = new List<Commission_Scheme__c>();
        List<RecordType> schemeRT= [Select name,developerName from RecordType where SobjectType ='Commission_Scheme__c' and (developerName = 'Internal_Commission' OR developerName = 'Bonus_Commission')];
        Commission_Scheme__c commScheme =new Commission_Scheme__c(
            Status__c = 'Active', 
            Scheme_Type__c = 'Direct Sales',
            With_ROI__c = false,
            RecordTypeId = schemeRT[1].Id,
            Is_Default__c = true,
            Discounted_Plan__c  =false,
            is_100_Payment_Plan__c =false,
            Start_Date__c = Date.today().addDays(-5),
            End_Date__c =Date.today().addDays(5),
            X5_days__c =20 ,
            X8_14_days__c = 0,
            X15_27_days__c = 0,
            X28_days__c = -20,
            Property_Consultant__c = 5,
            Prop_Con_With_broker__c = 3,
            Sales_Director__c = 3,
            VP_of_Sales__c = 2,
            Individual_Broker__c=4,
            Corporate_Broker__c=6
        );
        commssionSchemeList.add(commScheme);
        Commission_Scheme__c commScheme1 =new Commission_Scheme__c(
            Status__c = 'Active', 
            Scheme_Type__c = 'Bonus Commission',
            With_ROI__c = false,
            RecordTypeId = schemeRT[0].Id,
            Is_Default__c = true,
            Discounted_Plan__c  =false,
            is_100_Payment_Plan__c =false,
            Start_Date__c = Date.today().addDays(-5),
            End_Date__c =Date.today().addDays(5),
            X5_days__c =20 ,
            X8_14_days__c = 0,
            X15_27_days__c = 0,
            X28_days__c = -20,
            Property_Consultant__c = 5,
            Prop_Con_With_broker__c = 3,
            Sales_Director__c = 3,
            VP_of_Sales__c = 2,
            Unit_Type__c = 'Studio'
            
        );
        commssionSchemeList.add(commScheme1);
        Commission_Scheme__c commScheme2 =new Commission_Scheme__c(
            Status__c = 'Active', 
            Scheme_Type__c = 'Bonus Commission',
            With_ROI__c = false,
            RecordTypeId = schemeRT[0].Id,
            Is_Default__c = true,
            Discounted_Plan__c  =false,
            is_100_Payment_Plan__c =false,
            Start_Date__c = Date.today().addDays(-5),
            End_Date__c =Date.today().addDays(5),
            X5_days__c =20 ,
            X8_14_days__c = 0,
            X15_27_days__c = 0,
            X28_days__c = -20,
            Property_Consultant__c = 5,
            Prop_Con_With_broker__c = 3,
            Sales_Director__c = 3,
            VP_of_Sales__c = 2,
            Unit_Type__c = 'Apartment'
            
        );
       commssionSchemeList.add(commScheme2);
        if(!commssionSchemeList.isEmpty()) {
            insert commssionSchemeList;
        }
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(2, true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(2, true);
        Lead lead = TestDataFactoryClass.getLead();    
        List<Building__c> builList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
        List<Transaction_Type__c> transactTypeToUpdate=new List<Transaction_Type__c>();
        transactTypeToUpdate.add(createTransactionType(false,projList[0],'Payment plan Invoices', 'Residential', 'Test Memo Line', 5.0, 'Invoice'));
        transactTypeToUpdate.add(createTransactionType(false,projList[0],'NOC for resale', 'Residential', 'Test Memo Line', 5.0, 'Invoice'));
        transactTypeToUpdate.add(createTransactionType(false,projList[0],'NOC for Title Deed Invoice', 'Residential', 'Test Memo Line', 5.0, 'Invoice'));
        transactTypeToUpdate.add(createTransactionType(false,projList[0],'Other Charges Invoice (If any)', 'Residential', 'Test Memo Line', 5.0, 'Invoice'));
        insert transactTypeToUpdate;
        Agency__c agency =new Agency__c(
            Commission__c = 2
        );
        insert agency;
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(lead.Id, accList[0].Id, projList[0].Id, 1, true);
        for(Sales_Booking__c sb:sbList){
            sb.Agency__c = agency.id;
            sb.Sales_Executive_1__c =u.Id;
            sb.Sales_Executive_2__c = u.Id;   
            sb.Sales_Executive_3__c = u.Id;   
            sb.Deal_Submission_Date__c = date.today().addDays(-5);
            sb.DP_Paid_Date__c =  date.today();
            sb.DP_OK__c = true;
                               sb.Oqood_Status__c='Submitted to DLD';

        }
        
        update sbList;
        List<Inventory__c> invenList =TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, builList[0].Id, false);
        for(Inventory__c inv : invenList){
            inv.Unit_Type__c  = 'Studio';
        }
        insert invenList;
        List<Customer_Unit__c> csuList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, builList[0].Id, invenList[0].Id, sbList[0].Id, 1, true);
        for(Customer_Unit__c cu :csuList){
            cu.Selling_Price_Number__c = 1000;
        }		
        update csuList;
        
        Payment_Plan__c paymentPlan = new Payment_Plan__c(Name = 'Test Payment Plan');
        insert paymentPlan;
        
        Selected_Payment_Plan__c selectedPaymentPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = csuList[0].Id,
            Payment_Plan__c = paymentPlan.Id,
            Is_Active__c=true,
            Sales_Booking__c=sbList[0].Id
        );
        insert selectedPaymentPlan;
        
        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = selectedPaymentPlan.Id,
            Installment__c = 'DP',
            Due_Type__c = 'Construction Based',
            Due_Amount_Number__c = 1000,
            Paid_Amount_Number__c =1000,
            VAT__c = 0.00,
            Percent__c =31
        );
        insert pli;
        
        Payment_Line_Item__c pli1 = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = selectedPaymentPlan.Id,
            Installment__c = 'DP',
            Due_Type__c = 'Construction Based',
            Due_Amount_Number__c = 1000,
            Paid_Amount_Number__c =1000,
            VAT__c = 0.00,
            Percent__c =6
        );
        insert pli1;
            
        
        Customer_Unit_Other_Charges__c cuc=new Customer_Unit_Other_Charges__c();
        cuc.Sales_Booking__c=sbList[0].Id;
        cuc.Customer_Unit__c=csuList[0].Id;
        cuc.Type__c='Amount';
        cuc.Rate__c=0;
        cuc.Charges_Name__c='Registration Fees';
        cuc.Amount__c=5000;
        cuc.VAT_Rate__c=0;
        insert cuc;
        
      
        List<Invoice__c> invoiceList = TestDataFactoryClass.createInvoices(csuList[0].Id, sbList[0].Id, 1, false);
        for(Invoice__c inv : invoiceList){
            inv.Validated__c=true;
            inv.Additional_Charges__c=cuc.id;
            inv.Payment_Term__c = pli.Id;
            inv.Sales_Booking__c = sbList[0].Id;
            
        }
        insert invoiceList;

                    List<Invoice__c> invoiceList1 = TestDataFactoryClass.createInvoices(csuList[0].Id, sbList[0].Id, 1, false);
        for(Invoice__c inv : invoiceList1){
            inv.Validated__c=true;
            inv.Additional_Charges__c=cuc.id;
            inv.Payment_Term__c = pli1.Id;
            inv.Sales_Booking__c = sbList[0].Id;
            
        }
        insert invoiceList1;
            
		Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = invoiceList[0].Id,
			Due_Amount_Number__c = 100000000,
            Paid_Amount__c =100000000
        );
       insert invoiceItem;
            
        	Invoice_Item__c invoiceItem1 = new Invoice_Item__c(
            Invoice__c = invoiceList1[0].Id,
			Due_Amount_Number__c = 100000000,
            Paid_Amount__c =100000000
        );
       insert invoiceItem1;
        
        PDC__c pdc = new PDC__c(Customer_Unit__c = csuList[0].Id, Inventory_cheque_status__c = 'Hold');
        insert pdc;
        List<Invoice_Item__c> invItemList = TestDataFactoryClass.createInvoiceItem(invoiceList[0].Id, 1, true);
        List<Receipt__c> recList = TestDataFactoryClass.createReceipts(csuList[0].Id, sbList[0].Id, 1, true);
        List<Receipt__c> recList1 = TestDataFactoryClass.createReceipts(csuList[0].Id, sbList[0].Id, 1, false);
        recList1[0].Mode_of_Payment__c='Cheque';
        recList1[0].Cheque_Type__c='PDC';
        insert recList1; 
  
    try {
        CommissionDetailCalcualtionUpdated.processCommissions(sbList);
    } catch (Exception e) {
        System.debug('Error while processing commissions: ' + e.getMessage());
    }     }
    }
    
            @IsTest
    static void testsMethod() {
        User ue = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        
        System.runAs(ue) {
            
        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-15);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+15);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;
        
        Profile p = [SELECT Id FROM Profile WHERE Name = 'System Administrator'];
        User u = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'test@test.com',
            Username = 'test@test' + System.currentTimeMillis()+'.com',
            Alias = 'tuser',
            TimeZoneSidKey = 'GMT',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
            
        );
        insert u;
        List<Commission_Scheme__c> commssionSchemeList = new List<Commission_Scheme__c>();
        List<RecordType> schemeRT= [Select name,developerName from RecordType where SobjectType ='Commission_Scheme__c' and (developerName = 'Internal_Commission' OR developerName = 'Bonus_Commission')];
        Commission_Scheme__c commScheme =new Commission_Scheme__c(
            Status__c = 'Active', 
            Scheme_Type__c = 'Direct Sales',
            With_ROI__c = false,
            RecordTypeId = schemeRT[1].Id,
            Is_Default__c = true,
            Discounted_Plan__c  =false,
            is_100_Payment_Plan__c =false,
            Start_Date__c = Date.today().addDays(-5),
            End_Date__c =Date.today().addDays(5),
            X5_days__c =20 ,
            X8_14_days__c = 0,
            X15_27_days__c = 0,
            X28_days__c = -20,
            Property_Consultant__c = 5,
            Prop_Con_With_broker__c = 3,
            Sales_Director__c = 3,
            VP_of_Sales__c = 2,
            Individual_Broker__c=4,
            Corporate_Broker__c=6
        );
        commssionSchemeList.add(commScheme);
        Commission_Scheme__c commScheme1 =new Commission_Scheme__c(
            Status__c = 'Active', 
            Scheme_Type__c = 'Bonus Commission',
            With_ROI__c = false,
            RecordTypeId = schemeRT[0].Id,
            Is_Default__c = true,
            Discounted_Plan__c  =false,
            is_100_Payment_Plan__c =false,
            Start_Date__c = Date.today().addDays(-5),
            End_Date__c =Date.today().addDays(5),
            X5_days__c =20 ,
            X8_14_days__c = 0,
            X15_27_days__c = 0,
            X28_days__c = -20,
            Property_Consultant__c = 5,
            Prop_Con_With_broker__c = 3,
            Sales_Director__c = 3,
            VP_of_Sales__c = 2,
            Unit_Type__c = 'Studio'
            
        );
        commssionSchemeList.add(commScheme1);
        Commission_Scheme__c commScheme2 =new Commission_Scheme__c(
            Status__c = 'Active', 
            Scheme_Type__c = 'Bonus Commission',
            With_ROI__c = false,
            RecordTypeId = schemeRT[0].Id,
            Is_Default__c = true,
            Discounted_Plan__c  =false,
            is_100_Payment_Plan__c =false,
            Start_Date__c = Date.today().addDays(-5),
            End_Date__c =Date.today().addDays(5),
            X5_days__c =20 ,
            X8_14_days__c = 0,
            X15_27_days__c = 0,
            X28_days__c = -20,
            Property_Consultant__c = 5,
            Prop_Con_With_broker__c = 3,
            Sales_Director__c = 3,
            VP_of_Sales__c = 2,
            Unit_Type__c = 'Apartment'
            
        );
       commssionSchemeList.add(commScheme2);
        if(!commssionSchemeList.isEmpty()) {
            insert commssionSchemeList;
        }
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(2, true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(2, true);
        Lead lead = TestDataFactoryClass.getLead();    
        List<Building__c> builList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
        List<Transaction_Type__c> transactTypeToUpdate=new List<Transaction_Type__c>();
        transactTypeToUpdate.add(createTransactionType(false,projList[0],'Payment plan Invoices', 'Residential', 'Test Memo Line', 5.0, 'Invoice'));
        transactTypeToUpdate.add(createTransactionType(false,projList[0],'NOC for resale', 'Residential', 'Test Memo Line', 5.0, 'Invoice'));
        transactTypeToUpdate.add(createTransactionType(false,projList[0],'NOC for Title Deed Invoice', 'Residential', 'Test Memo Line', 5.0, 'Invoice'));
        transactTypeToUpdate.add(createTransactionType(false,projList[0],'Other Charges Invoice (If any)', 'Residential', 'Test Memo Line', 5.0, 'Invoice'));
        insert transactTypeToUpdate;
        Agency__c agency =new Agency__c(
            Commission__c = 2
        );
        insert agency;
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(lead.Id, accList[0].Id, projList[0].Id, 1, true);
        for(Sales_Booking__c sb:sbList){
            sb.Agency__c = agency.id;
            sb.Sales_Executive_1__c =u.Id;
            sb.Sales_Executive_2__c = u.Id;   
            sb.Sales_Executive_3__c = u.Id;   
            sb.Deal_Submission_Date__c = date.today().addDays(-5);
            sb.DP_Paid_Date__c =  date.today();
            sb.DP_OK__c = true;
                               sb.Oqood_Status__c='Submitted to DLD';

        }
        
        update sbList;
        List<Inventory__c> invenList =TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, builList[0].Id, false);
        for(Inventory__c inv : invenList){
            inv.Unit_Type__c  = 'Studio';
        }
        insert invenList;
        List<Customer_Unit__c> csuList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, builList[0].Id, invenList[0].Id, sbList[0].Id, 1, true);
        for(Customer_Unit__c cu :csuList){
            cu.Selling_Price_Number__c = 1000;
        }		
        update csuList;
        
        Payment_Plan__c paymentPlan = new Payment_Plan__c(Name = 'Test Payment Plan');
        insert paymentPlan;
        
        Selected_Payment_Plan__c selectedPaymentPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = csuList[0].Id,
            Payment_Plan__c = paymentPlan.Id,
            Is_Active__c=true,
            Sales_Booking__c=sbList[0].Id
        );
        insert selectedPaymentPlan;
        
        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = selectedPaymentPlan.Id,
            Installment__c = 'DP',
            Due_Type__c = 'Construction Based',
            Due_Amount_Number__c = 1000,
            Paid_Amount_Number__c =1000,
            VAT__c = 0.00,
            Percent__c =31
        );
        insert pli;
        
        Payment_Line_Item__c pli1 = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = selectedPaymentPlan.Id,
            Installment__c = 'DP',
            Due_Type__c = 'Construction Based',
            Due_Amount_Number__c = 1000,
            Paid_Amount_Number__c =1000,
            VAT__c = 0.00,
            Percent__c =6
        );
        insert pli1;
        
        Customer_Unit_Other_Charges__c cuc=new Customer_Unit_Other_Charges__c();
        cuc.Sales_Booking__c=sbList[0].Id;
        cuc.Customer_Unit__c=csuList[0].Id;
        cuc.Type__c='Amount';
        cuc.Rate__c=0;
        cuc.Charges_Name__c='Registration Fees';
        cuc.Amount__c=5000;
        cuc.VAT_Rate__c=0;
        insert cuc;
        
        List<Invoice__c> invoiceList = TestDataFactoryClass.createInvoices(csuList[0].Id, sbList[0].Id, 1, false);
        for(Invoice__c inv : invoiceList){
            inv.Validated__c=true;
            inv.Additional_Charges__c=cuc.id;
            inv.Payment_Term__c = pli.Id;
            inv.Sales_Booking__c = sbList[0].Id;
            
        }
        insert invoiceList;

                    List<Invoice__c> invoiceList1 = TestDataFactoryClass.createInvoices(csuList[0].Id, sbList[0].Id, 1, false);
        for(Invoice__c inv : invoiceList1){
            inv.Validated__c=true;
            inv.Additional_Charges__c=cuc.id;
            inv.Payment_Term__c = pli1.Id;
            inv.Sales_Booking__c = sbList[0].Id;
            
        }
        insert invoiceList1;
            
		Invoice_Item__c invoiceItem = new Invoice_Item__c(
            Invoice__c = invoiceList[0].Id,
			Due_Amount_Number__c = 1000,
            Paid_Amount__c =1000
        );
       insert invoiceItem;
            
        	Invoice_Item__c invoiceItem1 = new Invoice_Item__c(
            Invoice__c = invoiceList1[0].Id,
			Due_Amount_Number__c = 1000,
            Paid_Amount__c =1000
        );
       insert invoiceItem1;
        
 
        List<Invoice_Item__c> invItemList = TestDataFactoryClass.createInvoiceItem(invoiceList[0].Id, 1, true);
        List<Receipt__c> recList = TestDataFactoryClass.createReceipts(csuList[0].Id, sbList[0].Id, 1, true);
        List<Receipt__c> recList1 = TestDataFactoryClass.createReceipts(csuList[0].Id, sbList[0].Id, 1, false);
        recList1[0].Mode_of_Payment__c='Cash';
        insert recList1; 
  
    try {
        CommissionDetailCalcualtionUpdated.processCommissions(sbList);
    } catch (Exception e) {
        System.debug('Error while processing commissions: ' + e.getMessage());
    }     }
    }
    public static Transaction_Type__c createTransactionType(Boolean IsInsert, Project__c project,String SFTransactionTypeName, String usageType, String memoLineName, Decimal vatRate,String transCategory) {
        Transaction_Type__c transactionType = new Transaction_Type__c(
            Project__c = project.Id,
            SF_Transaction_Type_Name__c = SFTransactionTypeName,
            Usage_Type__c = usageType,
            Memo_Line_Name__c = memoLineName,
            VAT_Rate__c = vatRate,
            Transaction_Category__c=transCategory
        );
        if(IsInsert){
            insert transactionType;
        }
        return transactionType;
    }




   /* @IsTest
    static void testAfterUpdateEvent1() {
        List<Sales_Booking__c> SBList=[select id,Registration_Fees__c,Deal_Status__c,Oqood_Status__c from Sales_Booking__c];
        List<Customer_Unit__c> CUList=[Select Id from Customer_Unit__c];
        List<Receipt__c> reList=[select id from Receipt__c where Sales_Booking__c =: SBList[0].Id ];
        delete reList;
        
        List<Receipt__c> recList = TestDataFactoryClass.createReceipts(CUList[0].Id, SBList[0].Id, 1, true);
        List<Receipt__c> recList1 = TestDataFactoryClass.createReceipts(CUList[0].Id, SBList[0].Id, 1, false);
        recList1[0].Mode_of_Payment__c='Cash';
        recList1[0].Cheque_Type__c='CDC';
        insert recList1;
        
        List<Invoice_Item__c> invList=new List<Invoice_Item__c>();
        for( Invoice_Item__c inv: [select Paid_Amount__c,BalanceToPay__c,Status__c,Due_Amount_Number__c,VAT_Amount__c,VAT__c,Discount_Number__c,Adjust_Amount__c  from Invoice_Item__c]){
            inv.Paid_Amount__c =1000;
            inv.Due_Amount_Number__c =1000;
            inv.VAT__c =0;
            invList.add(inv);
        }
        update invList;
        SBList[0].Deal_Status__c='Sold';
        SBList[0].Oqood_Status__c='Submitted to DLD';
        update SBList[0];
       
        Test.startTest();
        CommissionDetailCalcualtionUpdated.processCommissions(SBList);
        Test.stopTest();
    }

    @IsTest
    static void testAfterUpdateEvent2() {
        List<Sales_Booking__c> SBList=[select id,Registration_Fees__c,Deal_Status__c,Oqood_Status__c from Sales_Booking__c];
        List<Customer_Unit__c> CUList=[Select Id,Unit_Type__c from Customer_Unit__c];
        List<Inventory__c> invoiceList=[select id,Unit_Type__c  from Inventory__c];
        for(Inventory__c inv: invoiceList){
            inv.Unit_Type__c='Villa';
        }
        update invoiceList;
        
        update CUList;
        List<Receipt__c> reList=[select id from Receipt__c where Sales_Booking__c =: SBList[0].Id ];
        delete reList;
        
        List<Receipt__c> recList = TestDataFactoryClass.createReceipts(CUList[0].Id, SBList[0].Id, 1, true);
        List<Receipt__c> recList1 = TestDataFactoryClass.createReceipts(CUList[0].Id, SBList[0].Id, 1, false);
        recList1[0].Mode_of_Payment__c='Cash';
        recList1[0].Cheque_Type__c='CDC';
        insert recList1;
        
        List<Invoice_Item__c> invList=new List<Invoice_Item__c>();
        for( Invoice_Item__c inv: [select Paid_Amount__c,BalanceToPay__c,Status__c,Due_Amount_Number__c,VAT_Amount__c,VAT__c,Discount_Number__c,Adjust_Amount__c  from Invoice_Item__c]){
            inv.Paid_Amount__c =1000;
            inv.Due_Amount_Number__c =1000;
            
            inv.VAT__c =0;
            invList.add(inv);
        }
        update invList;
        
        SBList[0].Deal_Status__c='Sold';
        SBList[0].Oqood_Status__c='Submitted to DLD';
        update SBList[0];
        // List<Sales_Booking__c> sb=[select id,Registration_Fees__c,Deal_Status__c,OQOOD__c from Sales_Booking__c];
        Test.startTest();
            CommissionDetailCalcualtionUpdated.processCommissions(SBList);
        Test.stopTest();
    }*/
}