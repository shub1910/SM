@isTest
public class CommissionDetailController_Test {


    @TestSetup
    static void makeData(){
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
        insert commScheme;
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
            Prop_Con_With_broker__c = 6,
            Sales_Director__c = 3,
            VP_of_Sales__c = 2,
              Unit_Type__c = 'Studio'
              
        );
        insert commScheme1;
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
            Prop_Con_With_broker__c = 6,
            Sales_Director__c = 3,
            VP_of_Sales__c = 2,
              Unit_Type__c = 'Apartment'
              
        );
        insert commScheme2;
        
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(2, true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(2, true);
        
         Lead lead = TestDataFactoryClass.getLead();    
        List<Building__c> builList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
       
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
        List<Invoice__c> invoiceList = TestDataFactoryClass.createInvoices(csuList[0].Id, sbList[0].Id, 1, false);
        for(Invoice__c inv : invoiceList){
            inv.Validated__c=true;
            inv.Payment_Term__c = pli.Id;
        }
        insert invoiceList;
        List<Invoice_Item__c> invItemList = TestDataFactoryClass.createInvoiceItem(invoiceList[0].Id, 1, false);
        invItemList[0].Paid_Amount__c = 1000;
        insert invItemList;
        
       
    }


    @isTest
    static void testGetCommissionDetailsAllParams() {
        List<Commission_Detail__c> results = CommissionDetailController.getCommissionDetails(
            'CD-001',
            'Test Broker',
            'Approved',
            [SELECT Id FROM Customer_Unit__c LIMIT 1].Id,
            [SELECT Id FROM Agency__c LIMIT 1].Id,
            [SELECT Id FROM Sales_Booking__c LIMIT 1].Id,
            String.valueOf(Date.today())
        );
    }

    @isTest
    static void testGetCommissionDetailsSomeParamsBlank() {
        List<Commission_Detail__c> results = CommissionDetailController.getCommissionDetails(
            '', '', '', '', '', '', ''
        );
    }

    @isTest
    static void testGetCustomerUnits() {
        List<Customer_Unit__c> units = CommissionDetailController.getCustomerUnits('Test');
    }

    @isTest
    static void testGetAgencies() {
        List<Agency__c> agencies = CommissionDetailController.getAgencies('Test');
    }

    @isTest
    static void testGetSalesBookings() {
        List<Sales_Booking__c> bookings = CommissionDetailController.getSalesBookings('SB');
    }

}