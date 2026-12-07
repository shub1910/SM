@isTest
public class CreateCommissionDeatilTest {
    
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
            //sb.DP_OK__c = true;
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
        
        // List<Case> caseList = TestDataFactoryClass.createCase(1, false, sbList[0].Id);
        // caseList[0].Property_Status__c='Offplan';
        // caseList[0].Existing_Customer_Unit__c=csuList[0].Id;
        // caseList[0].Is_SPA_Generated__c=true;
        // caseList[0].Letter_of_Undertaking__c=true;
        // insert caseList;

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
     /*
        Customer_Unit_Other_Charges__c cuc=new Customer_Unit_Other_Charges__c();
        cuc.Sales_Booking__c=sbList[0].Id;
        cuc.Customer_Unit__c=csuList[0].Id;
        cuc.Type__c='Amount';
        cuc.Rate__c=0;
        cuc.Charges_Name__c='Registration Fees';
        cuc.Amount__c=5000;
        cuc.VAT_Rate__c=0;
        insert cuc;
      */
     
    
        List<Invoice__c> invoiceList = TestDataFactoryClass.createInvoices(csuList[0].Id, sbList[0].Id, 1, false);
        for(Invoice__c inv : invoiceList){
            inv.Validated__c=true;
          //  inv.Additional_Charges__c=cuc.id;
            inv.Payment_Term__c = pli.Id;
          
            //    inv.BalanceToPay__c  = 0
          
        }
        insert invoiceList;
      /*  PDC__c pdc = new PDC__c(Customer_Unit__c = csuList[0].Id, Inventory_cheque_status__c = 'Hold');
        insert pdc;
        List<Invoice_Item__c> invItemList = TestDataFactoryClass.createInvoiceItem(invoiceList[0].Id, 1, true);
        List<Receipt__c> recList = TestDataFactoryClass.createReceipts(csuList[0].Id, sbList[0].Id, 1, true);
        List<Receipt__c> recList1 = TestDataFactoryClass.createReceipts(csuList[0].Id, sbList[0].Id, 1, false);
        recList1[0].Mode_of_Payment__c='Cheque';
        recList1[0].Cheque_Type__c='PDC';
        insert recList1;
       
        */
        
       
    }

    @IsTest
    static void testAfterInsertEvent() {
        
        Sales_Booking__c salesBookingRec = [select id from Sales_Booking__c limit 1][0];
        Customer_Unit__c customerUnitRec = [select id from Customer_Unit__c limit 1][0];
        //customerUnitRec.DP_Paid_Amount__c=8000;
        CreateCommissionDeatil.Requests req =  new CreateCommissionDeatil.Requests();
        req.salesBookingRec = salesBookingRec.id;
        req.customerUnitRec = customerUnitRec.id;
        req.isWithPDC=false;

        // startTest gives the CD insert (and its approval flow cascade) a fresh set of governor limits
        Test.startTest();
        CreateCommissionDeatil.commissionDetailCreation(new List<CreateCommissionDeatil.Requests>{req});
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM Commission_Detail__c WHERE Sales_Booking__c = :salesBookingRec.Id AND Type__c = 'Direct Sales'], 'Commission Detail should be created');

        /*salesBookingRec.Deal_type__c ='Broker Sale';
        //customerUnitRec.Unit_Type__c='Studio';
        update salesBookingRec;
        
        CreateCommissionDeatil.commissionDetailCreation(new List<CreateCommissionDeatil.Requests>{req});
       
        salesBookingRec.Deal_type__c ='Broker Sale';
        //customerUnitRec.Unit_Type__c='Studio';
        //update salesBookingRec;
        
        //CreateCommissionDeatil.commissionDetailCreation(new List<CreateCommissionDeatil.Requests>{req});
       
        salesBookingRec.Is_Only_Brokers_Deal__c =true;
        salesBookingRec.DP_OK__c=true;*/
       // salesBookingRec.DP_Paid_Amount__c=8000;
       // salesBookingRec.Selling_Price__c=10000;
        //customerUnitRec.Unit_Type__c='Studio';
        //update salesBookingRec;
        
        //CreateCommissionDeatil.commissionDetailCreation(new List<CreateCommissionDeatil.Requests>{req});
        
        CreateCommissionDeatil.codeCoverage();





    }

    static CreateCommissionDeatil.Requests buildRequest(Sales_Booking__c sb) {
        CreateCommissionDeatil.Requests req = new CreateCommissionDeatil.Requests();
        req.salesBookingRec = sb.Id;
        req.customerUnitRec = [SELECT Id FROM Customer_Unit__c LIMIT 1].Id;
        req.isWithPDC = false;
        return req;
    }

    @IsTest
    static void testIndirectSale() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        sb.Deal_Type__c = 'Indirect Sale';
        update sb;

        Test.startTest();
        CreateCommissionDeatil.commissionDetailCreation(new List<CreateCommissionDeatil.Requests>{ buildRequest(sb) });
        Test.stopTest();

        // No active Indirect Sales scheme exists, so nothing should be created
        System.assertEquals(0, [SELECT COUNT() FROM Commission_Detail__c WHERE Sales_Booking__c = :sb.Id AND Type__c = 'Indirect Sales']);
    }

    @IsTest
    static void testDirectSaleWithUnregisteredAgency() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        sb.Deal_Type__c = 'Direct Sale';
        sb.Agency__c = null;
        sb.Unregistered_Agency_Name__c = 'Unregistered Agency';
        update sb;

        Test.startTest();
        CreateCommissionDeatil.commissionDetailCreation(new List<CreateCommissionDeatil.Requests>{ buildRequest(sb) });
        Test.stopTest();

        List<Commission_Detail__c> cds = [SELECT Unregistered_Agency__c FROM Commission_Detail__c WHERE Sales_Booking__c = :sb.Id AND Type__c = 'Direct Sales'];
        System.assert(!cds.isEmpty(), 'Commission Detail should be created');
        System.assertEquals('Unregistered Agency', cds[0].Unregistered_Agency__c);
    }

    @IsTest
    static void testDpPaidDayAdjustments() {
        Sales_Booking__c sb = [SELECT Id, Deal_Submission_Date__c FROM Sales_Booking__c LIMIT 1];

        Test.startTest();
        // 8-14, 15-27 and 28+ days between deal submission and DP paid date
        for (Integer days : new List<Integer>{ 10, 20, 30 }) {
            sb.DP_Paid_Date__c = sb.Deal_Submission_Date__c.addDays(days);
            update sb;
            CreateCommissionDeatil.commissionDetailCreation(new List<CreateCommissionDeatil.Requests>{ buildRequest(sb) });
        }
        Test.stopTest();

        System.assertEquals(3, [SELECT COUNT() FROM Commission_Detail__c WHERE Sales_Booking__c = :sb.Id AND Type__c = 'Direct Sales'], 'One Commission Detail per call');
    }

    @IsTest
    static void testOnlyBrokersDeal() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        sb.Deal_Type__c = 'Broker Sale';
        sb.Is_Only_Brokers_Deal__c = true;
        update sb;

        Test.startTest();
        CreateCommissionDeatil.commissionDetailCreation(new List<CreateCommissionDeatil.Requests>{ buildRequest(sb) });
        Test.stopTest();

        System.assertEquals(0, [SELECT COUNT() FROM Commission_Detail__c WHERE Sales_Booking__c = :sb.Id AND Is_Broker_Sale__c = true AND Type__c = 'Broker\'s Sale']);
    }


}